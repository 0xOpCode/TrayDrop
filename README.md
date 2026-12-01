<div align="center">

<img src="assets/icon/traydrop_logo.png" width="112" height="112" alt="TrayDrop Logo" />

# TrayDrop

Save shared files into clean folders on your phone, and open them on your laptop without cluttering your drive.

[![CI Status](https://img.shields.io/github/actions/workflow/status/0xOpCode/TrayDrop/ci.yml?style=flat-square&logo=githubactions&logoColor=white&label=CI)](https://github.com/0xOpCode/TrayDrop/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/0xOpCode/TrayDrop?style=flat-square&logo=github&label=Release)](https://github.com/0xOpCode/TrayDrop/releases)
[![Platform](https://img.shields.io/badge/Android-arm64--v8a-3DDC84?style=flat-square&logo=android&logoColor=white)](#project-layout--quickstart)
[![Built With](https://img.shields.io/badge/Built_With-Flutter_%2B_Rust-DEA584?style=flat-square&logo=rust&logoColor=white)](#tech-stack)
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
![QUIC](https://img.shields.io/badge/QUIC_&_TLS_1.3-0F172A?style=for-the-badge&logo=cloudflare&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/GitHub_Actions-2088FF?style=for-the-badge&logo=githubactions&logoColor=white)

</div>

---

## Why TrayDrop

Most of us end up messaging PDFs, notes, and screenshots to ourselves on WhatsApp, or turning on folder sync and watching random files pile up on our laptop.

TrayDrop keeps your phone as the organized home for your files. When you need something on your laptop, you browse your phone folders and open the file right away. Nothing stays on your laptop disk unless you pin a file or turn on Auto-Sync for a specific folder.

### How It Works

1. **Fast Android Share Sheet:** Share any file from WhatsApp, Gmail, or Chrome, pick a folder (like `DBMS`, `OS`, or `Inbox`), and save it in under a second without waiting for the full app to load.
2. **Zero-Clutter Laptop Mode (Default):** View your phone folders from Linux or Windows and open files in your default PDF or image viewer. Temporary files clear out when you close TrayDrop.
3. **Built for College and Shared Wi-Fi:** Connects over local Wi-Fi when routers allow it, and falls back to a USB cable or phone hotspot when campus Wi-Fi blocks device-to-device traffic.
4. **Private Direct Transfers:** Pair your phone and laptop once with a QR code or 6-character code. Everything transfers directly over encrypted peer-to-peer connections with no cloud account.

---

## Roadmap

TrayDrop is being built Android-first, followed by the Linux and Windows desktop app:

| Stage | Status | What Ships |
| :--- | :--- | :--- |
| **Setup & CI** | Done | Android + Rust project template, release signing, cached `arm64-v8a` CI builds, and ADB install helper. |
| **Phase 0** | Next | Campus Wi-Fi connectivity probe tool and native Android share sheet speed test. |
| **Phase 1-2** | Planned | Phone file vault, duplicate file detection, smart cleanup for messy WhatsApp filenames, Android Direct Share shortcuts, and mobile folder browser. |
| **Phase 3** | Planned | QR and short-code pairing, encrypted peer discovery and file streaming, plus an Android Quick Settings tile to toggle laptop access. |
| **Phase 4-5** | Planned | Linux and Windows desktop clients with temporary file viewing, opt-in per-folder Auto-Sync, timetable and keyword folder suggestions, file version history, and an optional self-hosted relay for strict networks. |

---

## Project Layout & Quickstart

```text
TrayDrop/
├── lib/          # Flutter app screens and state
├── android/      # Native Kotlin share sheet, shortcuts, and background service
├── rust/         # Core storage, hashing, discovery, and encrypted transport
└── docs/         # Architecture specs and implementation plans
```

Run Rust unit tests:

```bash
cargo test --manifest-path rust/Cargo.toml
```

Download and install the latest signed `arm64-v8a` APK over ADB from [GitHub Releases](https://github.com/0xOpCode/TrayDrop/releases) or [Actions artifacts](https://github.com/0xOpCode/TrayDrop/actions/workflows/ci.yml):

```bash
gh run download -R 0xOpCode/TrayDrop -n traydrop-arm64-apk && adb install -r -d app-arm64-v8a-release.apk
```

---

## Contributing & Feedback

TrayDrop is open source and early in development. Pull requests, bug reports, UI suggestions, and campus Wi-Fi test results all help shape the app. Thank you to everyone who tries a build, shares feedback, or contributes code to help make this a fast daily tool.

- Open an issue or pull request on [GitHub](https://github.com/0xOpCode/TrayDrop/issues).
- Check [docs/specs/traydrop-architecture-spec.md](docs/specs/traydrop-architecture-spec.md) and [DEVNOTES.md](DEVNOTES.md) for technical architecture and build notes.
