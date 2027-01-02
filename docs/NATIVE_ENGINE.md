# Cinderforge Native Engine

## Last Drop: playable battle-royale gameplay slice

The default project scene is `res://games/last_drop/main.tscn`. Open the repository with Godot 4.8 and press **F5**. The game is a Fortnite-inspired local single-player arena prototype, not an online 100-player battle royale.

- Third-person CharacterBody3D movement, mouse look, sprint and jump.
- Hitscan rifle with ammo, reserve ammunition, reload and rival eliminations.
- Eight local rival bots that pursue and damage the player.
- Health and shield pickups.
- Quick-build defensive wall on Q.
- Closing storm boundary that damages players outside the safe zone.
- Runtime-generated island geometry, cover, skyline and HUD.
- Victory/elimination states and replay via F5.

Controls: WASD move, mouse aim, left-click fire, Space jump, Shift sprint, R reload, Q build cover, Esc release mouse.

The game is intentionally a first playable slice. It does not yet implement online replication, matchmaking, a 100-player server, anti-cheat, persistent inventory, a full construction editing system, or a finished commercial content set.

## Native engine baseline

Cinderforge is a native game-production workspace built on Godot Engine **4.8-stable**, pinned to commit `6b1d9928daae3867beddb1110a99468b4b09cf34`. Godot is MIT-licensed; native build artifacts carry the upstream license and AUTHORS notice. Godot 4.8 includes its Jolt physics module.

The NOVA-owned editor dock also provides:
- **Create playable game project** — generates a third-person CharacterBody3D starter with follow camera, spring arm, collision-backed ground, lighting/environment, and damageable target.
- **Import World / Blender package** — imports a self-contained GLB and its required, schema- and filename-validated `.cforge.json` sidecar into `res://assets/imported`.
- **Build Linux Game** — exports the current project and smoke-tests the standalone executable.

## Browser World Studio → native engine

1. Build a scene in [NOVA Cinderforge World Studio](https://fleet.novacode.win/cinderforge/studio/).
2. Choose **Export for Native Cinderforge** to download a self-contained `.cforge.zip`.
3. Open Cinderforge and choose **Import World / Blender package**.
4. The importer validates the package, GLB and manifest, then runs the Godot import scan.

The browser studio is a scene-authoring surface; native game logic, physics, scripting and executable exports run in Godot.

## Blender asset pipeline

Cinderforge uses Blender as a separate authoring application and glTF 2.0 as the interchange contract. Install `tools/blender/cinderforge_glb_exporter.py` in Blender 3.6+ and export selected objects or the full scene as Cinderforge GLB. Meshes, glTF-compatible PBR materials, embedded textures and animation tracks are supported. Blender-only modifiers, shader graphs, geometry nodes and simulations must be baked or converted before export.

## Build and test

Run `bash tools/build-game.sh` with Godot 4.8 and the Linux export template installed. The CI workflow:
- Verifies the pinned upstream commit and license files.
- Runs static contracts for Last Drop, the native editor and Blender exporter.
- Runs a headless Blender export test and imports the generated GLB through Godot's `GLTFDocument`.
- Builds the pinned Godot 4.8 Linux release template.
- Opens the project headlessly, exports the default Last Drop game, and runs it headlessly.
- Publishes the Linux editor, standalone game, logs and upstream notices as an artifact.

The automated distributable target is Linux x86_64. Windows/macOS/mobile/web export templates, signing, installers and release channels are future build-farm work.

## Licensing

Cinderforge-owned integration files are MIT-licensed. Godot's MIT license and AUTHORS notice remain included with native builds. Blender remains a separate GPL-licensed authoring application; only the standard glTF/GLB interchange format is used.
