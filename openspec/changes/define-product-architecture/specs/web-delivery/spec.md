# web-delivery

## ADDED Requirements

### Requirement: Dual-target web build

The released Flutter web build SHALL include both a WebAssembly target and the generated
JavaScript fallback, and SHALL use content hashing for compiled bundles and assets.

#### Scenario: A release web build is produced

- **WHEN** `scripts/distribute.sh web` runs
- **THEN** the build SHALL pass `--wasm --web-content-hash`
- **AND** `main.dart.wasm`, `main.dart.js`, and `flutter_bootstrap.js` SHALL all be present
- **AND** hashed assets SHALL be cacheable long-term while `index.html` and the bootstrap remain
  `no-cache`

#### Scenario: A browser lacks WasmGC support

- **WHEN** the bootstrap probe finds an unsupported engine
- **THEN** the app SHALL fall back to the JavaScript target automatically
- **AND** no user-visible error SHALL be produced by the probe

### Requirement: Cross-origin isolation headers

The document response SHALL send the headers required by the multi-threaded renderer, and
`.wasm` files SHALL be served with the correct MIME type and pre-compression.

#### Scenario: Multi-threaded rendering is enabled

- **WHEN** a document is served for the Wasm build
- **THEN** `Cross-Origin-Opener-Policy: same-origin` SHALL be present
- **AND** `Cross-Origin-Embedder-Policy: credentialless` SHALL be present
- **AND** `.wasm` responses SHALL use `Content-Type: application/wasm` with Brotli or Gzip

#### Scenario: Headers are missing

- **WHEN** a deployment omits either cross-origin isolation header
- **THEN** the renderer SHALL fall back to single-threaded operation
- **AND** the deployment SHALL be corrected before release
