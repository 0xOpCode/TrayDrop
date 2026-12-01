# TrayDrop Android Implementation Plan

> **For agentic workers:** Use subagent-driven development or executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build and ship the Android TrayDrop application with fast native share ingestion, Rust/FRB v2 core, mTLS QUIC transport, and Quick Settings Tile session control.

**Architecture:** A thin Kotlin native layer handles `ShareReceiverActivity` and Foreground Service lifecycle without cold-starting Flutter. Rust (`traydrop_core`) owns SQLite WAL storage, BLAKE3 hashing, UDP discovery, and mTLS QUIC RPCs, exposed to Flutter via `flutter_rust_bridge` v2.

**Tech Stack:** Flutter (Riverpod, GoRouter), Rust (`quinn`, `rustls`, `blake3`, `rusqlite`, `ciborium`, `flutter_rust_bridge` v2), Kotlin (Android SDK 26+, `WorkManager`, `TileService`).

**Spec:** `docs/specs/traydrop-architecture-spec.md`

## Global Constraints
- Android-first single-package layout (`lib/`, `android/`, `rust/`); `apps/desktop` stays deferred until Phase 4 passes.
- `arm64-v8a` release APK size must stay under 20 MB.
- `ShareReceiverActivity` must open and ingest without starting the Flutter engine.
- SQLite runs in WAL mode; `auto_sync_enabled` defaults to `0` on all folders.
- Zero em-dashes, zero adverbs, and active voice in all docs, comments, and commit messages.

## Review Focus
- **L2 Client Isolation on campus Wi-Fi**: Unicast UDP probes fail silently; the app must surface the USB ADB / Hotspot fallback rather than hanging.
- **Oversized or corrupted `ContentUri` streams**: `ShareReceiverActivity` must enforce disk free-space guards and clean up partial vault files on stream failure.
- **Path traversal or Windows-reserved filenames**: Rust `sanitize_filename` must strip `..`, `/`, `\`, and reserved names (`CON`, `PRN`, `AUX`, `NUL`, `COM1`..`LPT9`) before storing `rel_path`.
- **Android 14/15 Foreground Service restrictions**: `TileService` and `WorkManager` must declare `connectedDevice` / `dataSync` types and stop after 15 minutes of idle time.
- **Stale pairing tokens**: QR/6-char pairing tokens must expire after 120 seconds and reject reuse.

---

### Phase 0: Reality Spike

#### Task 1: Wi-Fi Probe CLI (`lane: wifi-probe`)
**Files:**
- Create: `rust/traydrop_probe/Cargo.toml`
- Create: `rust/traydrop_probe/src/main.rs`
- Test: `rust/traydrop_probe/tests/probe_test.rs`

**Interfaces:**
- Produces: `probe_subnet(gateway: IpAddr, port: u16, timeout_ms: u64) -> Vec<IpAddr>`

- [ ] **Step 1: Write failing test for HMAC beacon tag verification**
- [ ] **Step 2: Run `cargo test` in `rust/traydrop_probe` and confirm failure**
- [ ] **Step 3: Implement UDP broadcast + unicast probe CLI with 120ms per-host timeout**
- [ ] **Step 4: Run `cargo test` and verify pass**
- [ ] **Step 5: Commit `feat(probe): add udp unicast and broadcast spike cli`**

#### Task 2: Minimal ShareReceiverActivity Spike (`lane: share-spike`)
**Files:**
- Create: `android/app/src/main/kotlin/com/akashiverse/traydrop/ShareSpikeActivity.kt`
- Modify: `android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Produces: Intent filter for `ACTION_SEND` and `ACTION_SEND_MULTIPLE`

- [ ] **Step 1: Add `ShareSpikeActivity` with transparent bottom-sheet theme**
- [ ] **Step 2: Stream `ContentUri` to `filesDir/vault/spike.bin` with 64 KB buffer**
- [ ] **Step 3: Verify cold-start latency under 300ms on device via `adb shell am start`**
- [ ] **Step 4: Commit `feat(android): add minimal share receiver spike`**

---

### Phase 1: Rust Core & FRB v2

#### Task 3: Rust Data & Crypto Engine (`lane: rust-data-crypto`)
**Files:**
- Create: `rust/traydrop_core/Cargo.toml`
- Create: `rust/traydrop_core/src/db.rs`
- Create: `rust/traydrop_core/src/crypto.rs`
- Create: `rust/traydrop_core/src/sanitize.rs`
- Test: `rust/traydrop_core/tests/core_tests.rs`

**Interfaces:**
- Produces: `VaultDb::open(path: &Path) -> Result<Self>`, `hash_stream(reader: impl Read) -> Result<[u8; 32]>`, `sanitize_filename(name: &str) -> String`, `smart_rename(existing: &[String], candidate: &str) -> String`

- [ ] **Step 1: Write failing tests for SQLite WAL schema, path traversal sanitization, and Windows reserved names**
- [ ] **Step 2: Run `cargo test` and confirm failure**
- [ ] **Step 3: Implement `db.rs` (all 6 tables), `crypto.rs` (BLAKE3 + Ed25519), and `sanitize.rs`**
- [ ] **Step 4: Run `cargo test` and verify pass**
- [ ] **Step 5: Commit `feat(core): add sqlite wal schema, blake3, and sanitizer`**

#### Task 4: FRB v2 Bridge & `cargo-ndk` (`lane: frb-bridge`)
**Files:**
- Create: `rust/traydrop_core/src/api.rs`
- Create: `flutter_rust_bridge.yaml`
- Modify: `lib/src/rust/frb_generated.dart`

**Interfaces:**
- Consumes: `VaultDb`, `hash_stream`, `sanitize_filename`
- Produces: Dart bindings `listFolders()`, `listFiles(folderId)`, `ingestFile(path, folderId)`

- [ ] **Step 1: Write FRB v2 API surface in `api.rs`**
- [ ] **Step 2: Run `flutter_rust_bridge_codegen generate`**
- [ ] **Step 3: Build `arm64-v8a` `.so` via `cargo ndk -t arm64-v8a build --release`**
- [ ] **Step 4: Commit `build(frb): generate v2 bindings and cargo-ndk config`**

---

### Phase 2: Kotlin Share Sheet & Flutter Mobile UI

#### Task 5: Kotlin Share Sheet & Direct Share (`lane: kotlin-share-native`)
**Files:**
- Create: `android/app/src/main/kotlin/com/akashiverse/traydrop/ShareReceiverActivity.kt`
- Create: `android/app/src/main/kotlin/com/akashiverse/traydrop/DirectShareService.kt`
- Modify: `android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Consumes: `traydrop_core` JNI/FRB ingestion entry point
- Produces: Folder picker bottom sheet + `ChooserTargetService` / `ShortcutManagerCompat` Direct Share targets

- [ ] **Step 1: Implement `ShareReceiverActivity` with folder picker and disk free-space check**
- [ ] **Step 2: Stream `ContentUri` through 64 KB buffer + BLAKE3 into `filesDir/vault/<uuid>`**
- [ ] **Step 3: Publish top 4 recent folders as Direct Share shortcuts**
- [ ] **Step 4: Commit `feat(android): implement ShareReceiverActivity and direct share`**

#### Task 6: Flutter Mobile UI (`lane: flutter-mobile-ui`)
**Files:**
- Create: `lib/routing/app_router.dart`
- Create: `lib/theme/app_theme.dart`
- Create: `lib/features/folders/folder_list_screen.dart`
- Create: `lib/features/files/file_list_screen.dart`
- Test: `test/smoke_test.dart`

**Interfaces:**
- Consumes: `lib/src/rust/frb_generated.dart` (`listFolders`, `listFiles`)

- [ ] **Step 1: Write failing widget test for folder list and empty-state rendering**
- [ ] **Step 2: Run `flutter test` and confirm failure**
- [ ] **Step 3: Implement Riverpod providers, GoRouter routes, and folder/file screens**
- [ ] **Step 4: Run `flutter test` and verify pass**
- [ ] **Step 5: Commit `feat(ui): add mobile folder and file browser screens`**

---

### Phase 3: Zero-Trust Discovery, QR Pairing, mTLS QUIC Server & FGS

#### Task 7: Rust Discovery, Pairing & QUIC Server (`lane: rust-quic-discovery`)
**Files:**
- Create: `rust/traydrop_core/src/discovery.rs`
- Create: `rust/traydrop_core/src/pairing.rs`
- Create: `rust/traydrop_core/src/quic_server.rs`
- Test: `rust/traydrop_core/tests/quic_tests.rs`

**Interfaces:**
- Consumes: `VaultDb` (`devices`, `files`, `sync_state`)
- Produces: `start_quic_server(db: Arc<VaultDb>) -> Result<ServerHandle>`, `generate_pairing_payload() -> PairingPayload`

- [ ] **Step 1: Write failing tests for 120s pairing token expiry and mTLS rejection of unpaired clients**
- [ ] **Step 2: Run `cargo test` and confirm failure**
- [ ] **Step 3: Implement mDNS + UDP broadcast/unicast probe, QR/6-char pairing, and CBOR/QUIC RPCs (`LIST_CATALOG`, `STREAM_FILE`)**
- [ ] **Step 4: Run `cargo test` and verify pass**
- [ ] **Step 5: Commit `feat(net): add discovery, qr pairing, and mtls quic server`**

#### Task 8: Quick Settings Tile & Foreground Service (`lane: android-session-tile`)
**Files:**
- Create: `android/app/src/main/kotlin/com/akashiverse/traydrop/TrayDropTileService.kt`
- Create: `android/app/src/main/kotlin/com/akashiverse/traydrop/TrayDropSessionService.kt`
- Modify: `android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Consumes: `start_quic_server` / `stop_quic_server`

- [ ] **Step 1: Implement `TrayDropTileService` to toggle on-demand session**
- [ ] **Step 2: Implement `TrayDropSessionService` (`connectedDevice` / `dataSync`) with 15-minute idle auto-stop**
- [ ] **Step 3: Verify notification and auto-stop behavior via `adb dumpsys activity services`**
- [ ] **Step 4: Commit `feat(android): add quick settings tile and session fgs`**

---

### Phase 4: Android Release Hardening & Desktop Companion Handoff

#### Task 9: Release QA & Size Budget (`lane: release-qa`)
**Files:**
- Modify: `android/app/build.gradle.kts`
- Modify: `.github/workflows/release.yml`

- [ ] **Step 1: Enable R8 `isMinifyEnabled = true` and `isShrinkResources = true`**
- [ ] **Step 2: Build split-ABI release APK in CI and verify `arm64-v8a` size < 20 MB**
- [ ] **Step 3: Run end-to-end smoke test on physical device (share, pair, stream over LAN and USB ADB)**
- [ ] **Step 4: Tag `v0.1.0-android` and unlock `apps/desktop` milestone**
