# Cinderforge™ — NOVA Native Game Creation Engine

Cinderforge is NOVA's native game-creation product. The repository now contains two distinct tracks:

- **Native engine foundation:** a Godot 4.8-stable source build pinned to an immutable upstream commit, with a NOVA-owned editor dock and starter-world workflow.
- **Cinderforge v7 service scaffold:** the earlier portal, gateway, Python compiler, C++ kernel, React component, and shared contract starter. It remains a scaffold and is not yet wired into one production service.

The native engine is built from upstream source in GitHub Actions. Cinderforge does not misrepresent third-party engine code as NOVA-original code; upstream notices are retained in the build artifact. NOVA-owned editor extensions, project workflows, APIs, services, templates, and future enhancements are maintained separately.

## Native editor

Install Godot 4.8-stable and open this repository as a project:

```bash
godot --editor --path .
```

The **Cinderforge** dock provides a **Create / open starter world** action. It creates a scene with a world environment, key light, ground mesh, and collision body.

See [Native Engine build and roadmap](docs/NATIVE_ENGINE.md) and the exact upstream pin at [engine/native/godot.lock.json](engine/native/godot.lock.json).

## Build verification

GitHub Actions workflow **Cinderforge native engine build**:
- Verifies the pinned upstream commit.
- Builds the unmodified Godot Linux editor from source.
- Opens the Cinderforge project in headless editor mode to smoke-test plugin loading.
- Publishes the editor binary with Godot's license and author notices.

## Existing v7 scaffold

The v7 bundle is not a one-command installer or a complete production engine. Its component limitations and setup steps are documented in [docs/INSTALL.md](docs/INSTALL.md). The native editor foundation does not silently claim those services are already integrated.

## License

The Cinderforge-owned files in this repository are MIT-licensed under [LICENSE](LICENSE). The Godot source and build remain separately licensed under MIT; see the upstream license included in each build artifact.
