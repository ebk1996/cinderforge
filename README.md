# Cinderforge™ — Turnkey v7 source bundle

Cinderforge is a modular source starter containing a static portal, an Express gateway, a Python compiler module, a C++ kernel project, a React studio component, a shared JSON contract, a MongoDB model, and a small Python test suite.

> **Release status:** v7 is a source bundle, not a one-command installer or a verified production engine. The ZIP contains no root orchestration manifest, Docker Compose file, or complete deployment configuration. Run the preflight, tests, and native build separately. Do not expose the gateway or connect production data until the security and deployment work described in [INSTALL.md](docs/INSTALL.md) is complete.

## Quick start

1. Download the ZIP from this repository and extract it.
2. Enter the extracted `cinderforge-turnkey-v7` directory.
3. Review [the installation and use guide](docs/INSTALL.md).
4. Run the Python preflight and unit tests.
5. Build the C++ kernel with CMake.
6. Start the Express gateway and static portal separately, following the guide.

Linux/macOS:

```bash
curl -fL https://raw.githubusercontent.com/ebk1996/cinderforge/main/cinderforge-turnkey-v7.zip -o cinderforge-turnkey-v7.zip
unzip -q cinderforge-turnkey-v7.zip
cd cinderforge-turnkey-v7
python3 scripts/preflight.py
python3 -m unittest discover -s tests -v
cmake -S cpp-kernel -B build/cpp-kernel
cmake --build build/cpp-kernel --config Release
```

The above validates/builds individual components; it does **not** imply that the gateway, compiler, kernel, database, and React component are already wired into one end-to-end service.

## Included components

- `portal/index.html` — static browser portal.
- `express-gateway/` — Express service entry point and package manifest.
- `python-core/compiler.py` — Python compiler module.
- `cpp-kernel/` — CMake-based C++ kernel source.
- `react-studio/src/App.jsx` — React studio component source.
- `mongo-vault/model.js` — MongoDB model source.
- `shared/contract.schema.json` — shared JSON contract schema.
- `scripts/preflight.py` — environment/preflight checks.
- `tests/test_compiler.py` — Python compiler tests.

## Current limitations

- No root-level installer or single command that launches every component.
- No Dockerfile or Compose deployment.
- The React Studio directory contains a component source file, not a complete independently bootstrapped React application.
- The Mongo model is source code; a running MongoDB instance, connection configuration, authentication, migrations/indexes, and tenant access controls still need to be supplied and verified.
- Do not assume that the C++ kernel is called by the Python compiler or Express gateway until the integration is implemented and tested.
- Do not run untrusted generated code on a production host. A production runner needs process/container isolation, resource limits, filesystem/network restrictions, authentication, authorization, audit logs, and rate limits.

## License

See [LICENSE](LICENSE). Preserve the upstream MIT license and copyright notice when redistributing.
