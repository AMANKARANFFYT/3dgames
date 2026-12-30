# Premium City — Godot Project

Godot 4.4+ project. Open `project.godot` in Godot to run the current development build.

## Current foundation
The project includes a generated 3D city, avatar, vehicles, lobby, combat, HUD, radar/map, mobile touch controls, offline bot foundation and an optional WebSocket room client. The in-game metallic icon renderer is in `scripts/icon.gd` and is used by the lobby/HUD.

## Premium visual references
- `assets/premium/premium_icon_atlas.png` — premium 3D-style UI icon direction sheet (reference artwork; not yet sliced into individual runtime sprites).
- `assets/premium/city_key_art.png` — cinematic city key art (reference artwork; not a 3D scene).

See `PREMIUM_VISUAL_PASS.md` and `PREMIUM_ROADMAP.md` for accurate scope and remaining work. This is a development project, not a verified Android APK or a completed production online Battle Royale game.

## Online server
server/ folder ko Node host (jaise Render) par chalao: build `npm install`, start `npm start`. Mila https link game ke server box mein daalo.

## v5.39 (Godot mein abhi test nahi hua)
- BR squad: aap girte ho to saathi utha sakta hai (30 s).
- ONLINE BR (naya mode): 2 se 16 asli khiladi, solo. Loot aur zone sabke liye ek. Gaadi, grenade, airdrop, deewar online BR mein band.
- Tairna, lobby music, tutorial, player report, normal room mein auto-reconnect, online guild.
- Server update zaroori: server/ dobara deploy karo. firebase_rules.json Firebase console mein dobara publish karo.
