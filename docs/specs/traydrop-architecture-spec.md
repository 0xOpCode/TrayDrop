# TrayDrop Architecture Specification

TrayDrop turns an Android phone into the organized source of truth for shared files while keeping desktop computers free of permanent folder clutter. Desktop clients browse and open files on demand from an ephemeral cache unless you enable per-folder Auto-Sync or pin a file.

## 1. Product Model
- **Phone as source of truth**: Every shared or added file lives in the phone vault (`filesDir/vault/<uuid>`) indexed by SQLite in WAL mode.
- **Zero-clutter desktop default**: Desktop clients display the phone catalog and stream files to a temporary 500 MB LRU cache on open.
- **Opt-in persistence**: Per-folder `auto_sync_enabled` defaults to `0` (OFF). Users toggle Auto-Sync per folder or pin individual files.
- **Android-first scope**: The Android application ships first (`lib/`, `android/`, `rust/`). Desktop companion (`apps/desktop`) starts after Android milestones pass release QA.

## 2. College Wi-Fi Reality Check
Campus networks exhibit two distinct behaviors:
1. **Multicast and broadcast filtering**: Routers drop mDNS (`224.0.0.251`) and UDP broadcast (`255.255.255.255`) to save airtime while allowing unicast UDP. TrayDrop sends small UDP unicast probes to `last_ip` and local subnet gateways.
2. **L2 Client/AP Isolation**: Access points drop all peer-to-peer packets (TCP, UDP broadcast, and UDP unicast). No UDP technique bypasses L2 isolation, so TrayDrop falls back to USB tethering / ADB reverse, Phone Hotspot, or an optional v1.1 blind E2EE relay.

## 3. Tech Stack & Anti-Bloat Strategy
- **UI**: Flutter (Android-first single-package layout in `lib/`).
- **Core Engine**: Rust `traydrop_core` bridged via `flutter_rust_bridge` v2 (`quinn`, `rustls`, `blake3`, `rusqlite`).
- **Android Native Layer**: Thin Kotlin module (`ShareReceiverActivity`, Direct Share shortcuts, `ContentResolver` streaming, Foreground Service).
- **APK Size Budget**: `arm64-v8a` split ABI release APK under 20 MB (target 14 to 18 MB) using Rust `opt-level = "z"`, `lto = true`, `strip = true`, `panic = "abort"`, and R8 minification.

## 4. SQLite WAL Schema
- `folders`: `id (TEXT PK)`, `name`, `icon`, `color_hex`, `semester_tag`, `sort_order`, `auto_sync_enabled (INT DEFAULT 0)`, `last_used_at`, `created_at`
- `files`: `id (TEXT PK)`, `folder_id (FK)`, `display_name`, `original_name`, `rel_path`, `mime_type`, `size_bytes`, `blake3_hash`, `version (INT DEFAULT 1)`, `source_app`, `created_at`, `deleted_at`
- `devices`: `device_id (TEXT PK - SHA256 of Ed25519 pubkey)`, `name`, `platform (android/linux/windows)`, `pubkey_ed25519`, `tls_cert_fingerprint`, `last_ip`, `last_port`, `last_seen_at`, `revoked (INT DEFAULT 0)`
- `sync_state`: `file_id (FK)`, `device_id (FK)`, `status (pending/transferring/synced/failed)`, `bytes_acked`, `synced_at`, `pinned_permanently (INT DEFAULT 0)`
- `ephemeral_cache` (Desktop): `file_id (PK)`, `blake3_hash`, `local_temp_path`, `opened_at`, `expires_at`
- `routing_rules` (v1.1): `id`, `type (keyword/timetable)`, `pattern_or_day`, `start_min`, `end_min`, `target_folder_id (FK)`, `enabled`

## 5. Wire Protocol
- **Transport**: QUIC (`quinn` + `rustls` mTLS 1.3) carrying length-prefixed CBOR headers and 256 KB binary chunk streams.
- **Discovery**: mDNS `_traydrop._udp.local`, UDP broadcast on port `45890`, and UDP unicast probes to `last_ip` and gateway/hotspot peer IPs with a rotating HMAC `beacon_tag`.
- **Pairing**: QR code and 6-character short code encoding `temp_ip_list`, `port`, `ephemeral_token_128bit`, and `ed25519_pubkey_fingerprint`. Devices verify TLS fingerprints and confirm in one tap.
- **RPCs**:
  - Mode 1 (On-Demand): `LIST_CATALOG`, `STREAM_FILE`, `PIN_TO_PERMANENT`
  - Mode 2 (Opt-In Auto-Sync): `NOTIFY_NEW_FILES`, `SKIP_DUPLICATE`, `RESUME_FROM`, `PULL_CHUNKS`, `ACK_SYNCED`

## 6. Security Model & Fallback Ladder
- **Authentication**: mTLS 1.3 over QUIC with pinned Ed25519 certificates; unpaired clients fail before RPC dispatch.
- **Key Storage**: Android Keystore on mobile; Secret Service (`0600` fallback) on Linux; DPAPI on Windows.
- **Input Safety**: Path traversal and Windows reserved-name sanitization in Rust; declared-size checks and disk free-space guards.
- **Revocation**: Single-use 120s pairing tokens and one-tap device revocation (`revoked = 1`).
- **Client-Isolation Fallback Ladder**:
  1. Direct LAN (UDP unicast probe + mDNS + broadcast)
  2. USB cable (USB tethering / ADB reverse)
  3. Phone Hotspot / Local-Only Hotspot
  4. Optional v1.1 blind E2EE relay

## 7. Android Background & Battery Strategy (Android 12 to 15+)
- **No permanent daemon**: Auto-Sync defaults to OFF.
- **Share flow**: `ShareReceiverActivity` streams `ContentUri` via a 64 KB buffer with BLAKE3 hashing into `filesDir/vault/<uuid>`, writes SQLite WAL, and exits.
- **On-demand sessions**: An Android Quick Settings Tile starts a short-lived Foreground Service (`connectedDevice` / `dataSync`) with a 15-minute idle auto-stop.
- **Opt-in Auto-Sync**: `WorkManager` (`UNMETERED`) runs a 5s UDP probe and starts a short Foreground Service only if a paired laptop responds and `queue > 0`.
