# Changelog

All notable changes to the EchoStream audio platform will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.3+4] - 2026-12-24

### Added
- Sprint 28: Discovery Quick-Download Bridge & Live Vault Progress Sync.
- Added `CancelDownloadEvent`, `RemoveDownloadedTrackEvent`, `downloadedTrackIds`, and `averageDownloadProgress` to `VaultBloc` with timer cleanup on purge/cancel/remove.
- Added `ToggleLikeTrackEvent`, `SyncTrackLikeStatusEvent`, and `SyncTrackDownloadStatusEvent` to `DiscoveryBloc` for reactive, per-track favorites and offline status synchronization.
- Added `SyncCurrentTrackLikeEvent` to `AudioPlayerBloc` to sync favorite state without duplicate database writes.
- Added live `Offline Vault Queue` progress banner, per-track download progress ring with cancel action, and one-tap offline download/remove controls to `DiscoveryView` (portrait & 360dp landscape).
- Upgraded `VaultView` to render active download queue progress even when the vault has zero completed files and added per-track remove buttons.
- Added 4 unit tests (`test/unit/discovery_vault_bridge_test.dart`) and 2 landscape-safe widget tests (`test/widget/discovery_download_bridge_test.dart`).

### Fixed
- Fixed liking a non-active track in `DiscoveryView` mutating the currently playing track instead of the tapped track.
- Fixed active download timers leaking or re-marking tracks downloaded after `PurgeCacheEvent` in `VaultBloc`.
- Fixed Discovery search field clear icon visibility to update reactively from `DiscoveryState.searchQuery`.

### Changed
- Synchronized `AppConstants.appVersion` with release version `1.0.3+4`.
- Expanded automated test suite from 30 to 36 tests.

## [1.0.2+3] - 2026-12-09

### Added
- Sprint 27: Interactive Transcript Keyword Search, Saved Timestamp Clip Manager & Markdown Highlight Exporter.
- Added `TranscriptExporter` utility (`lib/core/utils/transcript_exporter.dart`) for chapter filtering, transcript sentence search, timestamp formatting, and Markdown highlight export.
- Added `LoadTrackClipsEvent`, `DeleteTimestampClipEvent`, optional `initialPositionSec` on `LoadTrackEvent`, and `trackClips` state to `AudioPlayerBloc` backed by SQLite `timestamp_clips`.
- Upgraded `ChapterTimelineSheet` with dual section switcher (`Chapters` & `Saved Clips`), inline keyword match highlighting via `RichText`, tap-to-seek clips, clip deletion, and one-tap Markdown clipboard export.
- Added 5 unit tests (in `transcript_exporter_test.dart` and `audio_player_bloc_test.dart`) and 1 landscape-safe widget test (`transcript_search_sheet_test.dart`).

### Changed
- Updated `SpatialPlayerDeckView` chapter bar to display live clip counts (`N Clips` / `Search`) and unified timestamp formatting through `TranscriptExporter.formatTimestamp`.
- Synchronized `AppConstants.appVersion` with release version `1.0.2+3`.

## [1.0.1+2] - 2026-11-18

### Added
- Sprint 26: A/B Repeat Loop Engine in `AudioPlayerBloc` with `LoopMode.off`, `LoopMode.track`, and `LoopMode.abRepeat`.
- Interactive A-B loop marker controls in `SpatialPlayerDeckView` with Point A, Point B, and Clear triggers.
- Active loop duration pill indicator under playback scrubber with dynamic color mapping.
- 3 new unit tests in `audio_player_bloc_test.dart` validating mode cycling, marker setting, and boundary tick looping.
- Automated release workflow in `.github/workflows/release.yml` for automated APK artifact packaging.

### Changed
- Enhanced scrubber slider styling to dynamically tint with secondary accent when A-B looping is active.
- Updated automated sprint test suite to 24 test cases with 100% pass rate.

## [1.0.0+1] - 2026-11-15

### Added
- Initial release of EchoStream Lossless Spatial Audio Streaming Platform.
- Native 10-Band Hardware DSP Equalizer Bridge for Android Kotlin and iOS Swift.
- Real-time 32-band FFT Spectrum Analyzer with 60fps CustomPainter visualizer.
- Live Interactive Audio Room Studio with speaker roster, hand-raising, and reactions.
- Offline Media Vault with SQLite storage allocation and custom playlist manager.
- On-Device AI Transcript Copilot with streaming token processing.
- Adaptive ergonomics with 360dp landscape-safe NavigationRail and 36dp toolbar.
- Automated sprint gate verification script (`tool/sprint_gate.dart`).
- GitHub Actions CI/CD pipeline (`.github/workflows/ci.yml`).
