# Cinderforge Native Engine

## Baseline

Cinderforge's first native editor build is based on Godot Engine **4.8-stable**, pinned to commit `6b1d9928daae3867beddb1110a99468b4b09cf34`. Godot is MIT-licensed; the build artifact carries the upstream license and AUTHORS notice. The upstream is not represented as original NOVA code.

Godot 4.8 includes its Jolt physics module. Cinderforge uses that integrated module rather than bundling the separate Godot Jolt extension, which is in maintenance mode.

## NOVA-owned integration in this repository

- A Cinderforge Godot project and version lock.
- A native editor plugin that adds a Cinderforge dock.
- A working starter-world creation flow that creates and opens a scene with environment, lighting, ground mesh, and collision.
- A reproducible Linux editor build workflow, pinned to the exact upstream commit.
- A downloadable CI artifact that includes Godot's license and authors notices.

## Run locally

Install the Godot 4.8 editor, then open this repository as a project:

```bash
godot --editor --path .
```

The Cinderforge dock appears in the editor. Use **Create / open starter world** to generate and open a starter scene.

## Build upstream in CI

Open the Actions tab and run **Cinderforge native engine build**, or open a PR changing the native engine integration. The workflow checks the exact source revision, compiles the upstream Linux editor, opens this project headlessly, and publishes a 14-day build artifact.

## Roadmap gates

1. Reproducible native editor build and plugin smoke test.
2. Native Cinderforge project templates and asset import/export tests.
3. Renderer, physics, animation, scripting, and profiling extensions.
4. Runtime packaging for Linux, Windows, and macOS.
5. Build farm, multiplayer services, collaboration, signing, and release channels.

This is the native foundation and first NOVA-owned editor extension, not yet a complete replacement engine or cross-platform production release. Each gate needs automated tests and build artifacts before it is marked complete.
