<div align="center">

<img src="assets/icon/traydrop_logo.png" width="112" height="112" alt="TrayDrop Logo" />

# TrayDrop

Phone-first file vault with zero-clutter on-demand desktop access and auto-sync off by default.

[![CI Status](https://img.shields.io/github/actions/workflow/status/0xOpCode/TrayDrop/ci.yml?style=flat-square&logo=githubactions&logoColor=white&label=CI)](https://github.com/0xOpCode/TrayDrop/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/0xOpCode/TrayDrop?style=flat-square&logo=github&label=Release)](https://github.com/0xOpCode/TrayDrop/releases)
[![Platform](https://img.shields.io/badge/Platform-Android%20arm64--v8a-3DDC84?style=flat-square&logo=android&logoColor=white)](#project-layout--quickstart)
[![Core](https://img.shields.io/badge/Core-Rust%20%2B%20Flutter-DEA584?style=flat-square&logo=rust&logoColor=white)](#tech-stack)
[![Contributions Welcome](https://img.shields.io/badge/Contributions-Welcome-brightgreen?style=flat-square&logo=git&logoColor=white)](#contributing--feedback)

</div>

---

## Tech Stack

<div align="center">

![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Kotlin](https://img.shields.io/badge/Kotlin-7F52FF?style=for-the-badge&logo=kotlin&logoColor=white)
![Android](https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)
![Rust](https://img.shields.io/badge/Rust-000000?style=for-the-badge&logo=rust&logoColor=white)
![SQLite](https://img.shields.io/badge/SQLite-003B57?style=for-the-badge&logo=sqlite&logoColor=white)
![QUIC / mTLS](https://img.shields.io/badge/QUIC%20%2F%20mTLS-1.3-0F172A?style=for-the-badge&logo=cloudflare&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-2088FF?style=for-the-badge&logo=githubactions&logoColor=white)

</div>

---

## Why TrayDrop Exists & How It Works

Students and developers often message files to themselves on WhatsApp or dump permanent sync folders onto laptops just to open one PDF or photo. TrayDrop keeps your Android phone as the organized source of truth while desktop clients browse and stream files on demand into a temporary 500 MB LRU cache.

Three core mechanics drive the architecture:

1. **Fast Native Share Ingestion:** A thin Kotlin `ShareReceiverActivity` opens in under 300ms without booting the Flutter engine, streaming `ContentUri` payloads through a 64 KB buffer with BLAKE3 hashing into `filesDir/vault/<uuid>`.
2. **Phone-First SQLite WAL Catalog:** Rust (`traydrop_core`) indexes folders, files, devices, and sync state in SQLite WAL mode. `auto_sync_enabled` defaults to `0` (OFF), with optional per-folder Auto-Sync or single-file Pin.
3. **Zero-Trust QUIC & Campus Wi-Fi Discovery:** Devices pair via QR or 6-character codes with 120-second tokens and communicate over mTLS 1.3 QUIC (`quinn` + `rustls`). Discovery combines UDP unicast probes, mDNS, and broadcast, falling back to USB ADB/tethering or Phone Hotspot when campus AP Client Isolation drops peer packets.

---

## Roadmap

| Phase | Status | Milestones |
| :--- | :--- | :--- |
| **Bootstrap** | Done | Flutter Android + Rust `traydrop_core` workspace, R8 release signing, cached `arm64-v8a` CI, and ADB deploy script. |
| **Phase 0** | Next | Campus Wi-Fi UDP unicast vs L2 client-isolation probe CLI (`traydrop_probe`) and `ShareReceiverActivity` cold-start latency benchmark. |
| **Phase 1-2** | Planned | Rust SQLite WAL schema, BLAKE3 dedup, filename sanitizer, smart rename, `flutter_rust_bridge` v2 bindings, Kotlin Direct Share shortcuts, and mobile library UI. |
| **Phase 3** | Planned | Rotating-HMAC discovery beacons, QR / 6-char pairing, mTLS QUIC server, and Quick Settings Tile with 15-minute idle-auto-stop Foreground Service. |
| **Phase 4-5** | Planned | Linux (`StatusNotifierItem`, `xdg-open`) and Windows (`ShellExecute`) ephemeral desktop clients, opt-in per-folder Auto-Sync, timetable/keyword routing, file versioning, and optional blind E2EE relay. |

---

## Project Layout & Quickstart

```text
TrayDrop/
├── lib/          # Flutter UI (Riverpod, GoRouter, mobile library)
├── android/      # Kotlin ShareReceiverActivity, Direct Share, TileService
├── rust/         # traydrop_core (SQLite WAL, BLAKE3, QUIC) & traydrop_probe
└── docs/         # Architecture specs and implementation plans
```

Run Rust unit tests:

```bash
cargo test --manifest-path rust/Cargo.toml
```

Install the latest signed `arm64-v8a` APK from [GitHub Releases](https://github.com/0xOpCode/TrayDrop/releases) or [Actions artifacts](https://github.com/0xOpCode/TrayDrop/actions/workflows/ci.yml) (`./install-latest-apk.sh` automates this over ADB):

```bash
gh run download -R 0xOpCode/TrayDrop -n traydrop-arm64-apk && adb install -r -d app-arm64-v8a-release.apk
```

---

## Contributing & Feedback

TrayDrop is open for contributions, bug reports, campus Wi-Fi isolation test logs, and feature ideas. Thank you to everyone testing builds on real devices and reporting network behavior.

- Open an issue or pull request on [GitHub](https://github.com/0xOpCode/TrayDrop/issues).
- Check `DEVNOTES.md` for local build notes and troubleshooting.
