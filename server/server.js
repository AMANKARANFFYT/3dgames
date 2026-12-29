// IG ARENA online rooms: position + voice relay, har room mein 8 khiladi
const http = require('http');
const crypto = require('crypto');
const { WebSocketServer } = require('ws');
const rooms = new Map();
let nextId = 1;
// Gmail login: GOOGLE_CLIENT_ID aur GOOGLE_CLIENT_SECRET env mein daalo
const { GOOGLE_CLIENT_ID: CID, GOOGLE_CLIENT_SECRET: CSEC } = process.env;
const BASE = process.env.BASE_URL || process.env.RENDER_EXTERNAL_URL;
const logins = new Map();
const DAMAGE = [34, 34, 20, 100, 90], REACH = [3, 27, 37, 13, 47], WAIT = [500, 350, 110, 800, 1100];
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
    if (!CID || !CSEC || !BASE) return page(503, 'Google login set nahi hai');
    const sid = u.searchParams.get('sid') || u.searchParams.get('state') || '';
    if (!/^[0-9a-f]{64}$/.test(sid)) return page(400, 'Galat link');
    const redirect = BASE + '/auth/callback';
    if (u.pathname === '/auth/start') {
      const g = 'https://accounts.google.com/o/oauth2/v2/auth?' + new URLSearchParams({ client_id: CID, redirect_uri: redirect, response_type: 'code', scope: 'openid email profile', state: sid });
      return page(200, `<meta name="viewport" content="width=device-width"><h2>Code: ${sid.slice(0, 4).toUpperCase()}</h2><p>Game mein yahi code ho tabhi aage badho.</p><a href="${g.replace(/&/g, '&amp;')}">Google se login</a>`);
    }
    const t = await (await fetch('https://oauth2.googleapis.com/token', { method: 'POST', body: new URLSearchParams({ code: u.searchParams.get('code') || '', client_id: CID, client_secret: CSEC, redirect_uri: redirect, grant_type: 'authorization_code' }) })).json();
    const d = JSON.parse(Buffer.from(t.id_token.split('.')[1], 'base64url'));
    logins.set(sid, { at: Date.now(), profile: { name: d.name || '', email: d.email } });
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
      const team = (key.match(/-([AB])$/) || [])[1]; // 1234-A aur 1234-B: ek room, do team
      if (team) key = key.slice(0, -2);
      const r = rooms.get(key) || new Set();
      if (r.size >= 8) return send(ws, { t: 'full' });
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
      ws.hp = 100;
      r.add(ws);
    } else if (m.t === 's' && room && [m.x, m.y, m.z, m.r].every(Number.isFinite)) {
      ws.pos = m;
      for (const s of others()) send(s, { t: 's', id, x: m.x, y: m.y, z: m.z, r: m.r });
    } else if (m.t === 'hit' && room && DAMAGE[m.g] && Date.now() >= (ws.next || 0)) {
      const v = others().find(s => s.playerId === m.id);
      if (!v || !ws.pos || !v.pos || Math.hypot(v.pos.x - ws.pos.x, v.pos.z - ws.pos.z) > REACH[m.g]) return;
      if (Date.now() < (v.safe || 0)) return;
      if (ws.team && v.team === ws.team) return; // apni team par goli nahi
      ws.next = Date.now() + WAIT[m.g];
      v.hp -= DAMAGE[m.g];
      const dead = v.hp <= 0;
      if (dead) { v.hp = 100; v.safe = Date.now() + 3000; }
      for (const s of room) send(s, { t: 'hp', id: v.playerId, by: id, hp: v.hp, dead });
    }
  });
  ws.on('close', () => {
    if (!room) return;
    room.delete(ws);
    for (const s of room) send(s, { t: 'left', id });
    if (!room.size) rooms.delete(key);
  });
});
setInterval(() => wss.clients.forEach(s => {
  if (!s.alive) return s.terminate();
  s.alive = false;
  s.ping();
}), 30000);
web.listen(process.env.PORT || 8080);
