// IG ARENA online rooms: position + voice relay, har room mein 8 khiladi
const http = require('http');
const crypto = require('crypto');
const { WebSocketServer } = require('ws');
const rooms = new Map();
let nextId = 1;
// Gmail login: GOOGLE_CLIENT_ID aur GOOGLE_CLIENT_SECRET env mein daalo
const { GOOGLE_CLIENT_ID: CID, GOOGLE_CLIENT_SECRET: CSEC, FB_APP_ID: FBID, FB_APP_SECRET: FBSEC } = process.env;
const BASE = process.env.BASE_URL || process.env.RENDER_EXTERNAL_URL;
const logins = new Map();
const DAMAGE = [34, 34, 20, 100, 100], REACH = [3, 27, 37, 13, 47], WAIT = [500, 350, 110, 800, 1100];
// ---------- Online Battle Royale ----------
const MAX_HP = 200, MAX_EP = 200;
const BR_MAX = 50, CENTER = 1200, HALF = 960;
// [ruko, chhota hone ka samay, naya radius, damage/second] (br.gd ke ZONES jaisa)
const ZONES = [[170, 120, 680, 1], [110, 100, 370, 3], [80, 75, 180, 5], [55, 50, 70, 8], [35, 40, 0, 14]];
const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
function zonePlan() {
  let x = CENTER, z = 0, r = 1370;
  return ZONES.map(([wait, shrink, next, dps]) => {
    const room = r === 1370 ? 240 : (r - next) * 0.6, a = Math.random() * Math.PI * 2, d = Math.sqrt(Math.random()) * room;
    const step = { wait, shrink, dps, from: [x, z, r], to: [clamp(x + Math.cos(a) * d, CENTER - HALF + 25, CENTER + HALF - 25), clamp(z + Math.sin(a) * d, -HALF + 25, HALF - 25), next] };
    [x, z, r] = step.to;
    return step;
  });
}
function zoneAt(plan, t) {
  for (let i = 0; i < plan.length; i++) {
    const s = plan[i];
    if (t < s.wait) return { step: i, left: s.wait - t, shrinking: false, x: s.from[0], z: s.from[1], r: s.from[2], dps: s.dps };
    t -= s.wait;
    if (t < s.shrink) {
      const k = t / s.shrink, mix = j => s.from[j] + (s.to[j] - s.from[j]) * k;
      return { step: i, left: s.shrink - t, shrinking: true, x: mix(0), z: mix(1), r: mix(2), dps: s.dps };
    }
    t -= s.shrink;
  }
  const last = plan[plan.length - 1];
  return { step: plan.length, left: 0, shrinking: false, x: last.to[0], z: last.to[1], r: 0, dps: last.dps };
}
const sideOf = s => s.team || s;
const living = room => [...room].filter(s => s.alive_br);
function sendAll(room, m) { for (const s of room) send(s, m); }
function eliminate(room, v, by) {
  if (!v.alive_br) return;
  v.alive_br = false;
  const killer = [...room].find(s => s.playerId === by && s !== v);
  if (killer && killer.alive_br) {
    killer.ep = Math.min(MAX_EP, killer.ep + 40);
    send(killer, { t: 'hp', id: by, by: 0, hp: killer.hp, ep: killer.ep, dead: false });
  }
  v.hp = 0;
  sendAll(room, { t: 'hp', id: v.playerId, by, hp: 0, dead: true, alive: living(room).length });
  checkWinner(room);
}
function checkWinner(room) {
  const left = living(room);
  if (!room.match || new Set(left.map(sideOf)).size > 1) return;
  clearInterval(room.match.timer);
  room.match = null;
  room.over = true;
  const champ = left[0] && left[0].team;
  if (champ) for (const s of room) if (s.team === champ && !left.includes(s)) send(s, { t: 'teamwin' });
  for (const s of left) { s.alive_br = false; send(s, { t: 'win' }); }
}
function startMatch(room) {
  const plan = zonePlan(), born = Date.now();
  room.match = { taken: new Set(), born };
  for (const s of room) Object.assign(s, { alive_br: true, hp: MAX_HP, ep: MAX_EP, helmet: 0, vest: 0, pos: null, medkits: 0, nades: 0, healAt: 0, safe: born + 30000 });
  sendAll(room, { t: 'start', seed: 1 + Math.floor(Math.random() * 1e9), z: Math.random() * 900 - 450, n: room.size });
  room.match.timer = setInterval(() => {
    const now = zoneAt(plan, (Date.now() - born) / 1000);
    sendAll(room, { t: 'zone', ...now });
    for (const s of living(room)) {
      const gain = Math.min(2.5, s.ep, MAX_HP - s.hp); // 5 HP/second
      if (gain > 0) {
        s.hp += gain;
        s.ep -= gain;
        send(s, { t: 'hp', id: s.playerId, by: 0, hp: s.hp, ep: s.ep, dead: false });
      }
      // plane/parachute mein (y > 60) zone damage nahi
      if (!s.pos || s.pos.y > 60 || Date.now() < s.safe || Math.hypot(s.pos.x - now.x, s.pos.z - now.z) <= now.r) continue;
      s.hp -= now.dps * 0.5;
      if (s.hp <= 0) eliminate(room, s, 0);
      else sendAll(room, { t: 'hp', id: s.playerId, by: 0, hp: s.hp, dead: false });
    }
  }, 500);
}
// speed hack rokne ke liye: 70 m/s se tez chaal nahi maante
function fairMove(ws, m) {
  const t = Date.now();
  if (ws.pos && Math.hypot(m.x - ws.pos.x, m.z - ws.pos.z) > 70 * Math.min((t - ws.posAt) / 1000, 2) + 8) return false;
  ws.posAt = t;
  return true;
}
const web = http.createServer(async (q, r) => {
  const u = new URL(q.url, 'http://x');
  const page = (code, html) => { r.writeHead(code, { 'content-type': 'text/html; charset=utf-8' }); r.end(html); };
  for (const [k, v] of logins) if (Date.now() - v.at > 300000) logins.delete(k);
  try {
    if (u.pathname === '/auth/poll' && q.method === 'POST') {
      let body = '';
      for await (const c of q) if ((body += c).length > 200) return page(413, '');
      const sid = crypto.createHash('sha256').update(body).digest('hex');
      const p = logins.get(sid);
      if (!p) return page(204, '');
      logins.delete(sid);
      return page(200, JSON.stringify(p.profile));
    }
    if (!u.pathname.startsWith('/auth/')) return page(200, 'IG ARENA server chal raha hai');
    const fb = u.searchParams.get('p') === 'fb' || u.pathname === '/auth/fb';
    if (!BASE || (fb ? !FBID || !FBSEC : !CID || !CSEC)) return page(503, 'Login set nahi hai');
    const sid = u.searchParams.get('sid') || u.searchParams.get('state') || '';
    if (!/^[0-9a-f]{64}$/.test(sid)) return page(400, 'Galat link');
    const redirect = BASE + (fb ? '/auth/fb' : '/auth/callback');
    if (u.pathname === '/auth/start') {
      const g = fb ? 'https://www.facebook.com/dialog/oauth?' + new URLSearchParams({ client_id: FBID, redirect_uri: redirect, scope: 'public_profile,email', state: sid }) : 'https://accounts.google.com/o/oauth2/v2/auth?' + new URLSearchParams({ client_id: CID, redirect_uri: redirect, response_type: 'code', scope: 'openid email profile', state: sid });
      return page(200, `<meta name="viewport" content="width=device-width"><h2>Code: ${sid.slice(0, 4).toUpperCase()}</h2><p>Game mein yahi code ho tabhi aage badho.</p><a href="${g.replace(/&/g, '&amp;')}">${fb ? 'Facebook' : 'Google'} se login</a>`);
    }
    if (fb) {
      const k = await (await fetch('https://graph.facebook.com/oauth/access_token?' + new URLSearchParams({ client_id: FBID, client_secret: FBSEC, redirect_uri: redirect, code: u.searchParams.get('code') || '' }))).json();
      const me = await (await fetch('https://graph.facebook.com/me?' + new URLSearchParams({ fields: 'name,email', access_token: k.access_token || '' }))).json();
      if (!me.id) return page(400, 'Login nahi hua, dobara try karo');
      logins.set(sid, { at: Date.now(), profile: { id: 'fb:' + me.id, name: me.name || '', email: me.email || (me.name || me.id) + ' (Facebook)' } });
      return page(200, 'Login ho gaya. Ab game mein wapas jao.');
    }
    const t = await (await fetch('https://oauth2.googleapis.com/token', { method: 'POST', body: new URLSearchParams({ code: u.searchParams.get('code') || '', client_id: CID, client_secret: CSEC, redirect_uri: redirect, grant_type: 'authorization_code' }) })).json();
    const d = JSON.parse(Buffer.from(t.id_token.split('.')[1], 'base64url'));
    logins.set(sid, { at: Date.now(), profile: { id: 'g:' + d.sub, name: d.name || '', email: d.email } });
    page(200, 'Login ho gaya. Ab game mein wapas jao.');
  } catch { page(400, 'Login nahi hua, dobara try karo'); }
});
const wss = new WebSocketServer({ server: web, maxPayload: 16384 });
const send = (s, m) => s.readyState === 1 && s.send(JSON.stringify(m));
wss.on('connection', ws => {
  let room = null, key = '';
  const id = nextId++;
  const others = () => [...room].filter(s => s !== ws);
  ws.alive = true;
  ws.on('pong', () => ws.alive = true);
  ws.on('error', () => {});
  ws.on('message', (data, binary) => {
    if (binary) { // awaaz: aage bolne wale ka number (4 byte)
      if (!room) return;
      const head = Buffer.alloc(4);
      head.writeUInt32LE(id);
      const out = Buffer.concat([head, data]);
      for (const s of others()) if (s.readyState === 1 && s.bufferedAmount < 64000) s.send(out);
      return;
    }
    let m;
    try { m = JSON.parse(data); } catch { return; }
    if (!m) return;
    if (m.t === 'join' && !room) {
      key = String(m.room || '').trim().toUpperCase().slice(0, 24);
      const team = (key.match(/-([A-H])$/) || [])[1]; // 1234-A aur 1234-B: ek room, do team
      if (team) key = key.slice(0, -2);
      if (key === 'BR-PUBLIC') { // random match: pehla khula room
        let n = 1, o;
        while ((o = rooms.get(key + n)) && (o.match || o.over || o.size >= BR_MAX)) n++;
        key += n;
      }
      const r = rooms.get(key) || new Set();
      const br = key.includes('BR-');
      if (br && (r.match || r.over)) return send(ws, { t: 'started' });
      if (r.size >= (br ? BR_MAX : 8)) return send(ws, { t: 'full' });
      r.br = br;
      rooms.set(key, r);
      room = r;
      ws.team = team;
      ws.playerName = String(m.name || 'Khiladi').slice(0, 20) + (team ? ' [' + team + ']' : '');
      send(ws, { t: 'welcome', id, voice: true });
      for (const s of r) {
        send(ws, { t: 'join', id: s.playerId, name: s.playerName });
        send(s, { t: 'join', id, name: ws.playerName });
      }
      ws.playerId = id;
      ws.hp = MAX_HP;
      ws.ep = MAX_EP;
      r.add(ws);
      if (br) sendAll(r, { t: 'lobby', n: r.size });
    } else if (m.t === 's' && room && [m.x, m.y, m.z, m.r].every(Number.isFinite)) {
      // parachute se utarte waqt aur match shuru hone par position badalti hai
      if (!fairMove(ws, m) && m.y < 60) return;
      ws.pos = m;
      for (const s of others()) send(s, { t: 's', id, x: m.x, y: m.y, z: m.z, r: m.r });
    } else if (m.t === 'hit' && room && DAMAGE[m.g] && Date.now() >= (ws.next || 0)) {
      const v = others().find(s => s.playerId === m.id);
      if (!v || !ws.pos || !v.pos || Math.hypot(v.pos.x - ws.pos.x, v.pos.z - ws.pos.z) > REACH[m.g]) return;
      if (Date.now() < (v.safe || 0)) return;
      if (ws.team && v.team === ws.team) return; // apni team par goli nahi
      if (room.br) {
        if (!room.match || !ws.alive_br || !v.alive_br || ws.pos.y > 60) return;
        ws.next = Date.now() + WAIT[m.g] * 0.7;
        let dmg = DAMAGE[m.g] * (m.head === true && m.g ? 2 : 1);
        const cut = (v.vest > 0 ? 0.35 : 0) + (v.helmet > 0 ? 0.2 : 0);
        v.vest = Math.max(0, v.vest - dmg * 0.9);
        v.helmet = Math.max(0, v.helmet - dmg * 0.6);
        v.hp -= dmg * (1 - cut);
        if (v.hp <= 0) eliminate(room, v, id);
        else sendAll(room, { t: 'hp', id: v.playerId, by: id, hp: v.hp, dead: false });
        return;
      }
      ws.next = Date.now() + WAIT[m.g];
      v.hp -= DAMAGE[m.g];
      const dead = v.hp <= 0;
      if (dead) { v.hp = MAX_HP; v.safe = Date.now() + 3000; v.pos = null; } // respawn: nayi jagah
      for (const s of room) send(s, { t: 'hp', id: v.playerId, by: id, hp: v.hp, dead });
      if (dead && ws.team) { // team score: pehle 20 kill
        const sc = room.score || (room.score = {});
        sc[ws.team] = (sc[ws.team] || 0) + 1;
        const win = sc[ws.team] >= 20 ? ws.team : '';
        sendAll(room, { t: 'score', a: sc.A || 0, b: sc.B || 0, win });
        if (win) room.score = {};
      }
    } else if (m.t === 'start' && room && room.br && !room.match && !room.over && room.size >= 2) {
      if (new Set([...room].map(sideOf)).size < 2) return send(ws, { t: 'oneside' });
      startMatch(room);
    } else if (m.t === 'loot' && room && room.match && ws.alive_br && Number.isInteger(m.i) && m.i >= 0 && m.i < 2000) {
      if (room.match.taken.has(m.i)) return;
      room.match.taken.add(m.i);
      if (m.k === 'helmet') ws.helmet = 100;
      if (m.k === 'vest') ws.vest = 100;
      if (m.k === 'medkit') ws.medkits++;
      if (m.k === 'grenade') ws.nades++;
      sendAll(room, { t: 'taken', i: m.i, id });
    } else if (m.t === 'nade' && room && room.match && ws.alive_br && ws.nades > 0 && ws.pos && [m.x, m.y, m.z].every(Number.isFinite)) {
      if (Math.hypot(m.x - ws.pos.x, m.z - ws.pos.z) > 40) return;
      ws.nades--;
      for (const s of others()) send(s, { t: 'boom', x: m.x, y: m.y, z: m.z });
      for (const v of living(room)) {
        if (!room.match) break;
        if (!v.pos || v.pos.y > 60 || Date.now() < v.safe || (v !== ws && ws.team && v.team === ws.team)) continue;
        const d = Math.hypot(v.pos.x - m.x, v.pos.y - m.y, v.pos.z - m.z);
        if (d >= 8) continue;
        v.hp -= 140 * (1 - d / 9);
        if (v.hp <= 0) eliminate(room, v, id);
        else sendAll(room, { t: 'hp', id: v.playerId, by: id, hp: v.hp, dead: false });
      }
    } else if (m.t === 'heal' && room && room.match && ws.alive_br && ws.medkits > 0 && Date.now() >= ws.healAt) {
      ws.medkits--;
      ws.healAt = Date.now() + 2500;
      ws.hp = Math.min(MAX_HP, ws.hp + 120);
      sendAll(room, { t: 'hp', id, by: 0, hp: ws.hp, dead: false });
    } else if (m.t === 'report' && room && Date.now() >= (ws.reportAt || 0)) {
      const v = others().find(s => s.playerId === m.id);
      if (!v) return;
      ws.reportAt = Date.now() + 10000;
      console.log('REPORT', JSON.stringify({ at: new Date().toISOString(), room: key, by: ws.playerName, against: v.playerName }));
    }
  });
  ws.on('close', () => {
    if (!room) return;
    room.delete(ws);
    for (const s of room) send(s, { t: 'left', id, alive: living(room).length });
    if (room.br) {
      if (room.match) checkWinner(room);
      else sendAll(room, { t: 'lobby', n: room.size });
    }
    if (!room.size) {
      if (room.match) clearInterval(room.match.timer);
      rooms.delete(key);
    }
  });
});
setInterval(() => wss.clients.forEach(s => {
  if (!s.alive) return s.terminate();
  s.alive = false;
  s.ping();
}), 30000);
web.listen(process.env.PORT || 8080);
