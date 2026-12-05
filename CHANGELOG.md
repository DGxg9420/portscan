# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.1] - 2026-12-05

### Changed

- Replaced the default Flutter launcher icon with PortScan's in-app
  `Icons.radar_rounded` mark on a `AppTheme.seed` background for Android APKs.
- Added a reproducible `assets/icon/app_icon.png` source asset.

## [1.0.0] - 2026-12-05

### Added

- Cross-platform Flutter app for Windows, macOS, Linux, Android, iOS and Web.
- TCP connect scanning with an isolate-based worker pool.
- UDP scanning with an explicit `open|filtered` result instead of false certainty.
- HTTP/HTTPS URL probing, including a `{port}` URL template and redirect/TLS options.
- Port expression parser supporting lists, ranges, full-width commas and `1-65535`.
- Live progress, throughput and ETA, plus open / open|filtered / closed / error results.
- Result filtering and JSON, CSV and TXT export.
- Local scan history (last 50 scans) and configurable defaults.
- Responsive desktop two-column layout and mobile single-column layout.
- Built-in examples, mode guidance, platform capability table and compliance notices.
- GitHub Actions CI and a multi-platform release workflow.

### Platform notes

- Web builds can only probe HTTP(S) URLs because browsers cannot open raw sockets.
- Android and iOS builds apply mobile-friendly concurrency/timeout limits.
- iOS artifacts are unsigned; macOS artifacts are universal (Intel + Apple
  Silicon) and ad-hoc signed, so Gatekeeper may warn on first launch.

[Unreleased]: https://github.com/DGxg9420/portscan/compare/v1.0.1...HEAD
[1.0.1]: https://github.com/DGxg9420/portscan/releases/tag/v1.0.1
[1.0.0]: https://github.com/DGxg9420/portscan/releases/tag/v1.0.0
