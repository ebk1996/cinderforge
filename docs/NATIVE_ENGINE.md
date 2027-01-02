# Cinderforge Native Engine

## What is working in this production slice

Cinderforge is a native game-production workspace built on Godot Engine **4.8-stable**, pinned to commit `6b1d9928daae3867beddb1110a99468b4b09cf34`. Godot is MIT-licensed; native build artifacts carry the upstream license and AUTHORS notice. The upstream is not represented as original NOVA code.

Godot 4.8 includes its Jolt physics module. Cinderforge uses that integrated module rather than bundling the separate Godot Jolt extension, which is in maintenance mode.

The NOVA-owned editor dock now provides:
- **Create playable game project** — generates a self-contained game folder with a third-person CharacterBody3D controller, camera, collision-backed ground, lighting/environment, and a damageable training target. It sets the new scene as the project run scene.
- **Import Blender asset** — copies a single-file GLB into `res://assets/imported`, triggers Godot's import scan, and adds the imported scene to the open level when import completes.
- **Create / open starter world** — retains the original scene-authoring workflow.

The default project opens into a playable sample game. WASD moves, Space jumps, and left-click performs a forward raycast attack against damageable objects. This is a real native Godot project with physics and scene resources, not a Three.js mock-up. It is a starter foundation, not a finished commercial game.

## Blender asset pipeline

Cinderforge uses Blender as a separate authoring application and glTF 2.0 as the interchange contract. This keeps Blender's GPL licensing separate from the MIT-licensed Cinderforge editor integration.

1. Install Blender 3.6 or newer.
2. In Blender, open **Edit → Preferences → Add-ons → Install from Disk** and select `tools/blender/cinderforge_glb_exporter.py`; enable **Cinderforge GLB Exporter**.
3. Prepare your meshes, UVs, PBR materials, textures, rigs and actions. Apply object transforms and check scale/origin before export.
4. Select the objects to export, then choose **File → Export → Cinderforge GLB (.glb)**. Choose **Selected objects** or **Entire scene**.
5. Keep **Write Cinderforge manifest** enabled. The exporter writes one self-contained `.glb` plus a `.cforge.json` provenance/metadata sidecar. GLB is preferred over loose glTF because geometry, materials and textures travel together.
6. In the Cinderforge dock, choose **Import Blender asset (GLB / glTF)** and select the GLB. The imported scene is inserted into the currently open level when Godot finishes importing it. You can also drag the imported scene from Godot's FileSystem dock into any level.

The exporter preserves glTF-compatible mesh data, PBR materials, embedded textures and animation tracks. Blender-only modifiers, shader nodes, geometry-node setups, simulations and procedural systems must be baked or converted to exportable mesh/material/animation data before export; glTF does not preserve Blender's full authoring graph.

## Create and run a game

1. Open this repository with the Cinderforge/Godot 4.8 editor.
2. In the Cinderforge dock, enter a game name and click **Create playable game project**.
3. Open the generated `res://games/<game-name>/main.tscn`. The player controller and target scripts are copied into that game folder so the generated project does not depend on the add-on's starter script paths.
4. Import GLB assets from Blender, build scenes in the Godot editor, add collision shapes, lights, cameras, gameplay scripts, animation trees and UI.
5. Press **F6** to run the current scene or **F5** to run the configured project main scene.
6. Use **Project → Export → Linux/X11** to export a standalone Linux game. The export preset embeds the PCK in the executable.

## Build verification and artifact

GitHub Actions workflow **Cinderforge native engine build**:
- Verifies the pinned upstream commit and license files.
- Runs static contract tests for the native project, starter game and Blender exporter.
- Builds the unmodified Godot 4.8 Linux editor and release export template.
- Opens the Cinderforge project headlessly to smoke-test editor/plugin loading.
- Exports the playable sample into a standalone Linux executable and runs that executable headlessly.
- Publishes the editor, game executable, build logs and upstream notices as a workflow artifact.

The current automated distributable target is **Linux x86_64**. Windows and macOS export templates, mobile targets, web runtime, signing/notarization, installer packaging and release channels remain future build-farm work. Do not describe those targets as shipped until their export templates and runtime smoke tests are in CI.

## Current boundaries

The native editor gives the project a real scene graph, imported assets, physics, scripting, and a reproducible executable export path. It does not yet provide a proprietary renderer, custom physics engine, visual scripting graph, animation authoring suite, terrain sculpting tools, multiplayer backend, collaborative editing, asset marketplace, or a finished AAA game. Those capabilities should be added as tested editor/runtime modules on top of the native engine rather than simulated in the browser editor.

## Licensing

Blender remains a separate GPL-licensed authoring application. Cinderforge integrates through the glTF/GLB interchange format and does not embed Blender code or bundle Blender binaries. Godot's MIT license and third-party notices remain included with native builds.
