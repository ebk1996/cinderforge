# Cinderforge v7 — installation and use guide

This guide describes the source bundle as it exists today. It deliberately separates component-level setup from a complete production deployment: v7 does not include a root installer, Docker Compose stack, or verified end-to-end runner.

## 1. Prerequisites

Install the tools needed for the components you intend to inspect or build:

- Python 3
- Node.js and npm
- CMake
- A C++ compiler supported by your CMake toolchain
- Git (optional, for cloning the repository)
- MongoDB only if you are separately configuring the Mongo model

Check your tools:

```bash
python3 --version
node --version
npm --version
cmake --version
c++ --version
```

On Windows, use PowerShell and the Visual Studio C++ Build Tools (or another supported CMake toolchain). On Linux, install your distribution's Python, Node.js/npm, CMake, and build-essential/compiler packages.

## 2. Download and inspect

Linux/macOS:

```bash
curl -fL https://raw.githubusercontent.com/ebk1996/cinderforge/main/cinderforge-turnkey-v7.zip -o cinderforge-turnkey-v7.zip
unzip -l cinderforge-turnkey-v7.zip
mkdir -p cinderforge-review
unzip -q cinderforge-turnkey-v7.zip -d cinderforge-review
cd cinderforge-review/cinderforge-turnkey-v7
```

Windows PowerShell:

```powershell
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/ebk1996/cinderforge/main/cinderforge-turnkey-v7.zip" -OutFile "cinderforge-turnkey-v7.zip"
Expand-Archive -LiteralPath ".\cinderforge-turnkey-v7.zip" -DestinationPath ".\cinderforge-review" -Force
Set-Location ".\cinderforge-review\cinderforge-turnkey-v7"
```

Inspect the source and license before running it. Do not put secrets in the archive or commit them to Git.

## 3. Run the Python preflight and tests

From the extracted `cinderforge-turnkey-v7` directory:

```bash
python3 scripts/preflight.py
python3 -m unittest discover -s tests -v
```

The preflight script checks the environment described by the package. The unit-test command runs the included Python compiler tests. A passing Python test suite does not prove that the C++ kernel, Express gateway, browser portal, and database work together.

If the test command fails, keep the full traceback and resolve missing dependencies or failing assertions before proceeding.

## 4. Build the C++ kernel

From the bundle root:

```bash
cmake -S cpp-kernel -B build/cpp-kernel
cmake --build build/cpp-kernel --config Release
```

CMake writes generated build files under `build/cpp-kernel`. Review the compiler output. This proves only that the native target builds with your local toolchain; it does not prove that another component invokes it.

## 5. Install and start the Express gateway

```bash
cd express-gateway
npm install
npm run
```

The `npm run` command lists scripts declared by the package manifest. Start the service using the script declared there; if no start script is declared, inspect `server.js` and use the documented Node entry point. Keep it bound to localhost during development. Do not expose it publicly until authentication, request validation, rate limiting, CORS/CSRF policy, secrets handling, and safe execution boundaries have been reviewed.

Use the actual startup message/port printed by the service. Do not assume a health route or port that is not declared by the source.

## 6. Open the static portal

In a separate terminal, from the bundle root:

```bash
python3 -m http.server 8080 --directory portal
```

Open `http://127.0.0.1:8080` in your browser. This serves the static portal files only. It does not automatically connect the portal to the Express gateway, compiler, kernel, or database.

## 7. React Studio and MongoDB model

- `react-studio/src/App.jsx` is a React component source file. The v7 ZIP does not include a React package manifest or complete build scaffold in that directory, so it is not independently startable as a React app without additional project setup.
- `mongo-vault/model.js` is a model source file. It is not a running database. Configure MongoDB, connection lifecycle, schema/index behavior, migrations, authentication, tenant ownership, and backup/restore before using it with real data.

## 8. First-use workflow

For this source release, use the following safe evaluation workflow:

1. Inspect the contract schema in `shared/contract.schema.json`.
2. Run the Python preflight and compiler unit tests.
3. Build the C++ kernel separately.
4. Start the Express gateway locally and inspect its routes and request/response contract.
5. Open the static portal and verify its UI.
6. Trace a harmless sample request through the gateway and compiler only after confirming the actual route and payload shape in the source.
7. Record which components are connected and which remain standalone.

The v7 bundle does not yet provide a documented, verified single-click "write code → compile → execute → save" path. Do not represent that workflow as available until an end-to-end test proves it.

## 9. Production-readiness checklist

Before any public deployment:

- Add a reproducible root-level build/install process and pinned dependency versions.
- Add automated CI for Python tests, CMake build/tests, gateway tests, and browser smoke tests.
- Add authentication and per-user/project authorization.
- Store secrets in a server-side secret manager; never ship credentials to browser code.
- Run untrusted code in disposable, isolated workers/containers with CPU, memory, time, filesystem, and network limits.
- Add input/output size limits, request validation, rate limits, audit logs, and safe error redaction.
- Configure MongoDB securely with least-privilege credentials, tenant isolation, backups, and restore tests.
- Add TLS, secure headers, origin policy, health/ready checks, monitoring, and rollback procedures.
- Publish versioned artifacts with checksums and a tested upgrade path.

Until these checks are complete, treat Cinderforge v7 as an experimental source bundle and keep the gateway private/local.

## Troubleshooting

- **Python command not found:** install Python 3 and ensure `python3` is on PATH (Windows may use `py -3`).
- **CMake cannot find a compiler:** install a supported C++ toolchain and rerun CMake from a clean build directory.
- **npm install fails:** check the Node/npm versions, network access, and the package manifest's declared dependencies.
- **Port already in use:** use the port reported by the service and stop the conflicting local process; do not guess a production port.
- **Tests fail:** retain the complete traceback and fix the failing test/dependency before claiming the component passes.
