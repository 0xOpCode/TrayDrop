# Architecture Decision Record: Android-First Flutter, Rust Core, and Kotlin Share Layer

## Status
Accepted

## Context
TrayDrop requires a low-latency Android share sheet (~200ms open), streaming BLAKE3 hashing, SQLite WAL indexing, and mTLS 1.3 QUIC transport under a 20 MB `arm64-v8a` APK budget. Cold-starting a Flutter engine on every Android share intent takes 1.2 to 2.5 seconds, which breaks the daily-driver share workflow. Pure Dart lacks mature mTLS 1.3 QUIC and streaming native hashing.

## Decision
- **UI**: Use Flutter in a single-package Android-first layout (`lib/`, `android/`, `rust/`). Defer `apps/desktop` until Android milestones pass release QA.
- **Core Engine**: Use Rust (`traydrop_core`) bridged via `flutter_rust_bridge` v2 for SQLite WAL (`rusqlite`), BLAKE3 (`blake3`), UDP probing, and mTLS QUIC (`quinn` + `rustls`).
- **Android Native Layer**: Use a thin Kotlin `ShareReceiverActivity` and `ForegroundService` so share ingestion streams `ContentUri` bytes into `filesDir/vault/<uuid>` without starting the Flutter engine.

## Consequences
- Positive: Sub-300ms share sheet startup, zero-copy/streaming hashing, and shared Rust core ready for future desktop clients.
- Negative: Requires `cargo-ndk` and `flutter_rust_bridge_codegen` in CI and a JNI/FRB boundary between Kotlin, Rust, and Dart.
