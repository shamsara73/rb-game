# Chrono • Storm Riders

**Windows — [Download Play-Chrono.cmd](https://raw.githubusercontent.com/shamsara73/rb-game/main/Play-Chrono.cmd) and double-click it.** Requires Roblox Studio installed, signed in and associated with .rbxlx files. Keep the Chrono window focused during startup. If Studio opens in edit mode, press F5.

The launcher includes the entire place. It writes a uniquely named copy to `%LOCALAPPDATA%\ChronoPlay`, opens it and attempts F5 once after the matching Studio window has focus. It does not install software. Delete unused copies when Studio is closed. For manual play or Mac, open [Chrono.rbxlx](Chrono.rbxlx) and press Play.

## Henshin • Driver ignition

![Offline camera studies of the three Henshin sequences](previews/henshin.jpg)

Offline geometry preview using the scripted camera tracks. Studio provides the final lighting, typography, sound and transitions.

Equip a belt, stand still in the lobby and press **T**. The 4.65-second sequence uses a private 3D stage. It follows the belt, assembles the plates, lights the visor and cuts to the Rider pose. Voltus channels lightning, Cyclone turns through four wind ribbons, and Deluge rises through rain.

Skip with Space, B on a gamepad, the on-screen Skip control or movement. The lobby **Henshin / Full** switch toggles Quick for the session. Missions and duels always use the short in-world effect. Nearby players see the pulse and pose. The cinematic never grants extra immunity or pauses cooldowns.

Before releasing, check camera framing, sound availability and overlay resolution in Studio on desktop and a phone. Confirm that travelling or dying during a shot removes the overlay, that the HUD returns after Skip and that no cutaway appears in PvP.

## Meridian Observatory

![Voltus, Cyclone and Deluge](previews/riders.jpg)

![Observatory with reactor, mission gate, challenger gate, fitting and market](previews/hub.jpg)

These are offline Blender studies of the scripted geometry. Studio adds signage, particles and UI. Lighting, rig proportions and materials differ from these previews.

The armory uses an orbiting preview camera. Drag the preview to rotate a suit, then select a belt to compare stats. In battle, press F or tap Lock on to keep the nearest target in view. A gold outline marks the target. Watch for the enemy's white eye and raised talons before dodging.

See [asset credits](CREDITS.md) for the seven CC0 icons. The armored forms, architecture and machines are native scripted geometry. The launcher does not fetch models or plugins.

## Your first belt

You spawn beside the gold shop with 500 points. Select a belt to preview it, confirm the purchase, then press **T**. The shop automatically equips your choice. Visit Fitting to change accent colors or swap owned belts.

| Belt | Price | HP | Speed | Strike |
| --- | ---: | ---: | ---: | ---: |
| Voltus • lightning | 500 | 155 | 24 | 20 |
| Cyclone • hurricane | 500 | 135 | 29 | 17 |
| Deluge • flood | 500 | 205 | 19 | 16 |

The starter grant applies once per saved profile. Older profiles keep progress and receive a minimum balance of 500 on migration. Legacy gear is retired. Local Studio tests start fresh each time. Points use the existing Chrono Coin balance. PvP equalizes armor stats.

## Missions and testing

1. Walk to Missions, then approach a zone terminal. Its floating card shows difficulty, recommended level and rewards. Enter City Ruins first. Your equipped belt activates automatically in missions. T now reverts you to civilian form if already armored. Approach a drone, use F to face it and hold J or left mouse. Watch for damage and remaining HP on the HUD. Clear the drone waves and Warden. Defeat costs 5% of coins rounded down, capped at 20.
2. For PvP run Studio's Server & Clients test with three clients. Send two players to Challenger and stand on opposite pads. The third stays in the lobby and clicks Watch. Step off during the five second countdown to cancel. At 180 seconds highest remaining HP wins. Equal HP draws. Leaving forfeits.
3. Studio uses memory only. Publish a separate private test experience and join it through Roblox to test persistent data. Rejoin after a purchase and a clear. Verify XP, coins, history and cosmetics. Keep production and test universes separate. Save every 60 seconds, on exit and on shutdown. A lease expires after 180 seconds if a server crashes.
4. For source development edit the Lua files and run `python3 build.py` from the root, then reopen the generated place. Alternatively use Rojo 7 CLI and its Studio plugin with `rojo serve default.project.json` in a blank place without a baseplate. The explicit mappings strip the .module suffix. Keep streaming off for same-server spectating.

## Fighting

[Watch the 60 FPS combo study](previews/combo.mp4). This offline render samples FightMotion and the Voltus armor on a simplified R15 skeleton. It omits gameplay travel, camera tracking, trails and hit effects. Studio playback depends on rig scale, the active Animator, network timing and device frame rate.

A moving guard blends into the jab, cross, rising hook and kick. RiderData.Beats holds contact and recovery in seconds for both Melee and FightMotion. The motion tests sample each curve at 30, 60 and 144 FPS. Test on R6 and R15 with target lock on and off in Studio before release.

| Input | Move |
| --- | --- |
| T | Toggle armor, preserving HP percentage. 15 s cooldown |
| F | Toggle lock-on within 55 studs. Strafe with A/D |
| Left mouse or J | Tap or hold for jab, cross and knockback finisher |
| Q or right mouse | Armored kick with 0.31 s windup, 10 s cooldown |
| Shift + direction | Dodge 10 studs, 0.32 s invulnerability, 2 s cooldown |
| Wave | Lobby emote |

Read the white flash on an enemy's visor. Evade just before contact. A strike avoided within the first 0.14 seconds of a dodge primes a 1.5× counter for 1.35 seconds. Dodge out of light recovery after contact. The finisher and kick commit you for longer. Attack reach is measured at impact after the lunge. All forms use identical duel stats. Each 100 XP adds 5% PvE damage up to +100%.

## Explorer and ownership

| Location | Objects |
| --- | --- |
| ReplicatedStorage/Shared | RiderData, Zones, EnemyStats, Armor, Henshin, FightMotion, StormIcons ModuleScripts |
| ReplicatedStorage | Chrono RemoteEvent created by Session |
| ServerScriptService | GameManager, WaveManager, PvPHandler Scripts and Session, Profiles, World, Observatory, BattleArt, Melee, Belts, Impulse modules |
| StarterPlayer/StarterPlayerScripts | CustomizationGUI, CombatInput, Transformation, Reactor and Motion LocalScripts |
| StarterPlayer/StarterCharacterScripts | Health disables passive regeneration |
| StarterGui | Empty by design. CustomizationGUI mounts a persistent ChronoHUD in PlayerGui |
| Workspace | Hub, mission hall, challenger court and temporary arena models |

GameManager owns lifecycle, area transitions, prompt proximity, inventory and input throttling. Clients supply action names and optional dodge direction or item keys. The server computes cooldowns, ownership, costs, rewards, match membership, hit cones and obstruction. World recycles physically separated arena slots. Opponents are scoped to a match. These are logical instances on one server. The top four leaderboard and spectator feed are server-local. Spectate follows the first available duel.

## UI and art direction

Keep the upper left for health, level, XP and coins. Reserve the right for objectives and timer, the bottom strip for action buttons and cooldowns. Cyan marks travel and fitting, gold marks purchases and rewards, red marks challenges. Use the central overlay for the live ViewportFrame and inventory. The map is a wall of world-space BillboardGuis and proximity prompts. Preserve the clear center during combat.

The default avatar supplies idle and locomotion. Motion layers procedural joint poses over it. Replace these with owned R15 clips in RiderData.Animations using rbxassetid:// URIs for Strike1, Strike2, Strike3, Kick, Dodge, Wave and T. Match contact frames to RiderData.Beats. Check bundled sound paths and glyphs in Studio and replace unavailable sounds with experience-authorized audio. The showroom uses a static joint layout with a rotating camera. Test accessories and avatar scaling before launch.

## Verification and release gates

Run `texlua tests/motion.lua`, `texlua tests/mission.lua`, `texlua tests/rules.lua`, `texlua tests/world.lua`, `texlua tests/armor.lua`, `texlua tests/interface.lua`, `texlua tests/henshin.lua` and `python3 build.py`. The tests use fake services. The builder verifies every embedded script against its source. Neither runs Roblox physics.

Before public release, verify these in Studio and a private published server.

- Confirm clean Output, correct spawn, camera recovery, preview rig and usable buttons at phone and desktop sizes. Verify the touch lock button and camera behavior on a physical phone.
- Check 30/60/120 FPS and simulated latency for strike contact, dodge distance, movement near corners, camera clipping and stun recovery. Tune Impulse and Melee against recorded playtests.
- Run two simultaneous zones and two duels. Test death, reset, ties, disconnect during countdown and combat, spectator exit, slot reuse and stale delayed impacts.
- Test save throttling, failed loads, rapid rejoin, shutdown and duplicate purchase requests. Monitor failed writes. Budget for up to one autosave interval of lost progress on abrupt shutdown.
- Profile server frame time, path requests and replication at target player count. Add movement anomaly detection before ranked play. Player characters use Roblox network ownership and arena containment alone cannot prevent speed exploits. Streaming is disabled and arena contents replicate to the whole server.
