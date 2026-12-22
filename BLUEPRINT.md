# LavalBins Blueprint

## Overview
Native SwiftUI iOS 17+ app and WidgetKit extension for tracking **Laval, QC** waste and recycling collections (default **Zone 13**), including a standalone browser simulator and a GitHub Actions CI/CD pipeline targeting FlareStore.

## Key Architecture & Invariants
- **Targets (`project.yml`)**:
  - `LavalBins` (`com.bigdaddycool74.LavalBins`) — main iOS app embedding the widget extension.
  - `LavalBinsWidgetExtension` (`com.bigdaddycool74.LavalBins.widget`) — WidgetKit extension compiling `LavalBinsWidget` and `LavalBins/Shared`.
  - `LavalBinsTests` (`com.bigdaddycool74.LavalBinsTests`) — XCTest unit test bundle.
- **Shared State**: App Group `group.07ebc045030d1934.1` via `LavalBins/Shared/SharedStore.swift`.
- **Offline-First Schedule**: `ScheduleEngine.swift` is the deterministic source of truth for bin rotation. Verification against `laval.ca/recherche-par-adresse/` (`ScheduleVerifier.swift`) never silently overwrites local bin logic on partial or failed fetches.
- **Info.plist Management**: Both app and widget targets set `GENERATE_INFOPLIST_FILE: "NO"` and define keys under `info.properties` in `project.yml` so XcodeGen preserves `NSExtension` and app metadata.
- **Current Version**: `MARKETING_VERSION: "1.0.4"`, `CURRENT_PROJECT_VERSION: "5"` (in `project.yml`).
- **Simulator**: `simulator/index.html` is standalone and intentionally excluded from Xcode targets, IPA packaging, and `vps-deploy/`.

## Feature & Change Log

| Date | Actor | Summary | Files Touched |
| --- | --- | --- | --- |
| 2026-12-21 | user (`bigdaddycool74`) | Initial commit: LavalBins iOS app, WidgetKit extension, QA simulator lab, HTML browser simulator, unit tests, and GitHub Actions CI/CD pipeline (`695a502`) | `.github/workflows/build-ipa.yml`, `.gitignore`, `LavalBins App Icon.jpeg`, `LavalBins/App/*`, `LavalBins/Assets.xcassets/*`, `LavalBins/Info.plist`, `LavalBins/LavalBins.entitlements`, `LavalBins/Services/*`, `LavalBins/Shared/*`, `LavalBins/ViewModels/AppState.swift`, `LavalBins/Views/*`, `LavalBinsTests/{ScheduleEngineTests,SharedStoreTests,ZoneResolverTests}.swift`, `LavalBinsWidget/*`, `README.md`, `project.yml`, `simulator/index.html` |
| 2026-12-21 | user (`bigdaddycool74`) | Switched CI runner to `macos-15-intel` to bypass macOS arm64 capacity outage (`e93735f`) | `.github/workflows/build-ipa.yml` |
| 2026-12-21 | user (`bigdaddycool74`) | Moved `appleboy/scp-action` VPS deploy into a separate `ubuntu-latest` job (`needs: build-ipa`) (`eea4ead`) | `.github/workflows/build-ipa.yml` |
| 2026-12-21 | user (`bigdaddycool74`) | Aligned `scp-action` deploy options with `FastDi` (`overwrite`, `VPS_HOS` fallback, secret path masking) (`cd4e155`) | `.github/workflows/build-ipa.yml` |
| 2026-12-21 | user (`bigdaddycool74`) | Matched `FastDi` IPA packaging and ad-hoc entitlements signing (`AD_HOC_CODE_SIGNING_ALLOWED`, `generic/platform=iOS`, `PlugIns` embed) (`1737eb2`) | `.github/workflows/build-ipa.yml`, `project.yml` |
| 2026-12-21 | user (`bigdaddycool74`) | Bumped version to `1.0.1 (2)` to bust FlareStore IPA cache and set widget display name (`b19f61c`) | `LavalBinsWidget/Info.plist`, `project.yml` |
| 2026-12-21 | user (`bigdaddycool74`) | Fixed XcodeGen overwriting `Info.plist` by defining app and widget `NSExtension` keys in `project.yml` and verifying `NSExtensionPointIdentifier` in CI (`0f61c33`) | `.github/workflows/build-ipa.yml`, `project.yml` |
| 2026-12-21 | user (`bigdaddycool74`) | Added in-app `VerifySheet`, honest verification status modeling, `Today` truncation fix, and `VerificationStatusTests` (`405e06b`) | `LavalBins/Services/ScheduleVerifier.swift`, `LavalBins/Shared/BinModels.swift`, `LavalBins/ViewModels/AppState.swift`, `LavalBins/Views/Components/VerificationBannerView.swift`, `LavalBins/Views/DebugSimulatorLabView.swift`, `LavalBins/Views/HomeView.swift`, `LavalBins/Views/SettingsView.swift`, `LavalBins/Views/VerifySheet.swift`, `LavalBinsTests/VerificationStatusTests.swift` |
| 2026-12-21 | user (`bigdaddycool74`) | Made verification banner dismissible, displayed full address in Settings, and bumped version (`af8b595`) | `LavalBins/Shared/BinModels.swift`, `LavalBins/ViewModels/AppState.swift`, `LavalBins/Views/Components/VerificationBannerView.swift`, `LavalBins/Views/HomeView.swift`, `LavalBins/Views/SettingsView.swift`, `project.yml` |
| 2026-12-21 | user (`bigdaddycool74`) | Updated medium widget to display address nickname instead of full address and bumped version (`95238e2`) | `LavalBins/Views/DebugSimulatorLabView.swift`, `LavalBinsWidget/LavalBinsWidget.swift`, `project.yml` |
| 2026-12-21 | user (`bigdaddycool74`) | Fixed hero card footer truncation and bumped version to `1.0.4 (5)` (`f099e63`) | `LavalBins/Shared/BinModels.swift`, `LavalBins/Views/HomeView.swift`, `project.yml` |
