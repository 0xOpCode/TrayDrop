# Developer Notes

Technical notes for project maintainers. Keep terse and direct.

## Local Environment & Toolchain
- This workstation has no local Flutter SDK. Run builds and tests through GitHub Actions CI.
- Deploy CI-built APKs to a connected Android device with `./install-latest-apk.sh` over ADB.
- Sync the Android release keystore to Bitwarden and GitHub Secrets with `./save-keystore-to-bitwarden.local.sh`.
- `.projecthash` maps project capabilities to vault skills in `~/.agent-vault/`.

## Architecture Boundaries
- `android/app/src/main/kotlin/`: `ShareReceiverActivity`, Direct Share shortcuts, `TileService`, and `ForegroundService`. Never start the Flutter engine during share ingestion.
- `rust/traydrop_core/`: SQLite WAL, BLAKE3, filename sanitizer, discovery, and mTLS QUIC server.
- `lib/`: Flutter UI consuming `traydrop_core` through `flutter_rust_bridge` v2.

## Operational Quirks
- Campus Wi-Fi often blocks mDNS and UDP broadcast; test L2 client isolation with `traydrop_probe` before blaming QUIC.
- Follow `/home/akash/.agent-vault/rules/stop-slop.md` for all commits, comments, and docs: zero em-dashes, zero adverbs, active voice.
