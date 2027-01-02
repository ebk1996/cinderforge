# Cinderforge™ — NOVA Native Game Creation Engine

Cinderforge is NOVA's native game-production workspace. It is built on a pinned Godot 4.8-stable upstream engine, with NOVA-owned editor workflows and a Blender-to-GLB asset pipeline.

## Build a playable game

Open this repository with the Cinderforge/Godot 4.8 editor. The project starts in a playable third-person sample: spring-arm follow camera, responsive WASD movement, Space jump, physics-backed ground, and a forward melee attack with cooldown against a damageable target.

The browser World Studio can now hand scenes into the native engine: use **Export for Native Cinderforge** to download a single `.cforge.zip` package containing the `.glb` and `.cforge.json` sidecar, then import the package through the native dock. The handoff is file-based and explicit; it does not pretend the browser is running Godot.

The **Cinderforge** dock provides:
- **Create playable game project** — generate a named game folder with its own scene and player/gameplay scripts.
- **Import Blender asset** — bring a single-file GLB into the current level, including glTF-compatible geometry, PBR materials, textures and animation tracks.
- **Create / open starter world** — retain the original scene-authoring workflow.

Run `bash tools/build-game.sh` to export and smoke-test a standalone Linux game (Godot 4.8 and the Linux export template must be installed). Set `GODOT_BIN=/path/to/Godot` if the editor executable is not on `PATH`.

See [Native Engine build and roadmap](docs/NATIVE_ENGINE.md) for the full workflow.

## Blender pipeline

Install `tools/blender/cinderforge_glb_exporter.py` in Blender 3.6+ as an add-on. Export selected objects or the full scene through **File → Export → Cinderforge GLB (.glb)**. The exporter writes a self-contained GLB and a Cinderforge metadata sidecar. Import the GLB through the Cinderforge dock or drag it from Godot's FileSystem panel into a level.

Blender remains a separate GPL-licensed authoring application. Cinderforge integrates through the glTF/GLB interchange format; it does not embed Blender code or bundle Blender binaries.

## Native engine and build

The native engine baseline is Godot Engine **4.8-stable**, pinned to commit `6b1d9928daae3867beddb1110a99468b4b09cf34`. Godot's integrated Jolt physics module is used. The native editor binary is the official Godot 4.8 Linux release verified by SHA-256; the Linux release export template is built from the exact pinned upstream source commit in GitHub Actions. Upstream licenses and author notices are retained.

The CI workflow validates the project, opens the editor headlessly, exports the playable sample as a standalone Linux x86_64 executable, runs the exported game headlessly and publishes the editor/game artifact with logs.

## Honest platform status

The verified automated target is Linux x86_64. Windows/macOS/mobile/web export templates, signing, installers, multiplayer services, collaboration and a complete AAA authoring suite are not claimed as shipped. The earlier Cinderforge v7 portal/gateway/Python/C++ bundle remains a scaffold and is not the native engine runtime.

## Licensing

Cinderforge-owned integration files are MIT-licensed under [LICENSE](LICENSE). Godot's MIT license and AUTHORS notice are retained in build artifacts. Blender remains separately licensed; only the standard glTF/GLB interchange contract is used.
