# Premium City — Development Status & Next Build Plan

This document describes what is actually present in this Godot project and what still needs implementation. Concept artwork is not a substitute for runtime assets or gameplay code.

## Present in the supplied project
- Godot 4 project with Android export preset.
- 3D city generation and environment/lighting setup (`scripts/city.gd`).
- Avatar, vehicle, combat, lobby, HUD, radar and map systems.
- Existing touch joystick and mobile action controls.
- Offline NPC/bot foundation.
- Optional WebSocket room connection and player position synchronization. The client reports a room-full limit of 8; this is not a production 48-player battle-royale service.
- Metallic layered in-game icon renderer (`scripts/icon.gd`), used by lobby/HUD code.

## Added in this pass
- `assets/premium/premium_icon_atlas.png`: premium 3D-style icon art direction sheet for the next UI asset pass.
- `assets/premium/city_key_art.png`: cinematic city art direction reference.
- This status and QA plan.

The two PNGs are visual references. They are not yet sliced into individual transparent UI sprites, and the key art is not a 3D world texture.

## Still required for a real release
1. Integrate individual icon sprites into every relevant screen and verify scaling on phone aspect ratios.
2. Finish and test third-person character animation states (idle, walk, run, jump, land, crouch, reload, vehicle enter/exit).
3. Finish vehicle handling, camera follow, collisions, traffic and damage feedback.
4. Implement a complete Battle Royale round state machine: warm-up, plane route, jump, parachute, loot, safe-zone phases, elimination, spectating and results.
5. Build authoritative multiplayer server logic, matchmaking, reconnect handling, anti-cheat validation and load testing. The current WebSocket client alone does not provide these services.
6. Profile on target Android devices; fix frame pacing, memory use, thermal behavior, touch layout and audio.
7. Export and install APK/AAB, then run a complete QA checklist.

## QA checklist
- [ ] Open in Godot 4.4+ with no parse/import errors.
- [ ] Run desktop playtest and check city spawn, camera, movement and collisions.
- [ ] Test all touch controls at 16:9, 20:9 and tablet aspect ratios.
- [ ] Test driving, entering/exiting vehicles and collisions.
- [ ] Test bot combat, health, ammo, reload and revive.
- [ ] Test WebSocket room join/leave and network-loss recovery against a real server.
- [ ] Test low/medium/high graphics on real Android devices.
- [ ] Export, install and cold-start the Android build.

## Validation note
No Godot executable is available in this build environment, so this update has been checked at archive/file level only. It is not represented as a tested APK or completed production game.
