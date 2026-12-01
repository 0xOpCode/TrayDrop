# TrayDrop

TrayDrop turns your Android phone into the organized source of truth for shared files while keeping desktop computers free of permanent folder clutter.

## Status
Android-first implementation in progress. Desktop companion (`apps/desktop`) starts after Android release QA.

## Repo Layout
- `lib/`: Flutter mobile UI (Riverpod, GoRouter)
- `android/`: Kotlin `ShareReceiverActivity`, Direct Share, Quick Settings Tile, Foreground Service
- `rust/traydrop_core/`: SQLite WAL, BLAKE3, UDP discovery, mTLS 1.3 QUIC server (`flutter_rust_bridge` v2)
- `docs/specs/`: Architecture specification
- `docs/plans/`: Implementation plans
- `docs/adr/`: Architecture Decision Records

## Quickstart (CI + ADB)
1. Push to `main` or open a PR to trigger GitHub Actions Android builds.
2. Download and install the latest CI APK onto a connected phone:
   ```bash
   ./install-latest-apk.sh
   ```
3. See `DEVNOTES.md` for keystore sync and vault skill details.
