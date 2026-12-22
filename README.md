# LavalBins

Native SwiftUI iOS app (iOS 17+) and WidgetKit extension for tracking **Laval, QC** waste and recycling collections (default **Zone 13**), packaged with XcodeGen and a GitHub Actions FlareStore IPA deployment pipeline matching `FastDi`.

## Features
- **Offline-first Zone 13 schedule**:
  - `Dec 22, 2026` = Déchets
  - `Dec 29, 2026` = Récupération
  - `Jan 4, 2027` = Récupération, `Jan 11, 2027` = Déchets, `Jan 18, 2027` = Récupération, `Jan 25, 2027` = Déchets (14-day cycle)
  - Weekly Thursday **Collecte des matières organiques**
  - **Encombrants (2027)** reservation-based status with quick links to `laval.ca`
- **Hybrid verification**: Optional manual "Verify Now" and periodic check (every 12 days) against `laval.ca/recherche-par-adresse/`. Never silently overwrites local bin logic on partial or failed fetches — displays a **Verify on laval.ca** warning banner instead.
- **Appearance & Themes**: `System` / `Light` / `Dark` mode plus 4 persistent themes (`Laval Slate`, `Civic Blue`, `Nordic Frost`, `Compost Forest`) shared with the widget.
- **Multi-address & Zone Manager**: Add, edit, delete, and switch saved addresses with Zone `1`–`99` assignment or `ZoneResolver` offline fallback to Zone `13`.
- **Monday Evening Reminders**: Optional local `UNUserNotificationCenter` notification naming Tuesday's exact bin.
- **WidgetKit Extension**: `systemSmall` and `systemMedium` widgets via App Group `group.07ebc045030d1934.1`.
- **Laptop Simulator (`simulator/index.html`)**: Open directly in any browser (`file://`) — no build step required. Excluded from `project.yml` app sources, IPA packaging, and `vps-deploy/`.
- **In-App Developer / QA Lab** (`Settings → Developer / QA Lab`): Simulated date override, verifier state toggles, `ZoneResolver` tester with preview-only vs. explicit **Apply to Saved**, theme/appearance matrix, and **Preview in Widget (App Group)** with a persistent **Simulation Mode Active** banner.

## Local Setup (macOS + XcodeGen)
```bash
brew install xcodegen
xcodegen generate
open LavalBins.xcodeproj
```

## CI/CD & FlareStore Deploy
Push to `main` (repo `bigdaddycool74/LavalBins`). The workflow `.github/workflows/build-ipa.yml`:
1. Generates `LavalBins.xcodeproj` via `xcodegen generate`.
2. Builds unsigned `LavalBins.app` + `LavalBinsWidgetExtension.appex`.
3. Ad-hoc signs both with `codesign --force --sign -` and their entitlements.
4. Packages `LavalBins.ipa` and uploads the `LavalBins-ipa` artifact.
5. Stages `vps-deploy/ipas/LavalBins-${SHORT_VER}.ipa`, `vps-deploy/icon.png` (from the `1024x1024` `AppIcon.png`), and `vps-deploy/repo.json`.
6. Deploys via `appleboy/scp-action@v1` using GitHub repository secrets:
   - `VPS_HOST`
   - `VPS_USER`
   - `VPS_SSH_KEY`
   - `VPS_SSH_PASSPHRASE`
   - `REPO_SECRET_PATH` (leading `/opt/flarestore-repo/` is stripped automatically)

## Tech Stack
- **Language & UI**: Swift 5.9, SwiftUI (iOS 17.0+, iPhone / portrait & landscape)
- **Extensions & Frameworks**: WidgetKit (`systemSmall`, `systemMedium`), `UserNotifications` (`UNUserNotificationCenter`), App Groups (`group.07ebc045030d1934.1`)
- **Testing**: XCTest (`LavalBinsTests` unit test bundle)
- **Project Generation**: XcodeGen (`project.yml`, targeting Xcode 15.0+)
- **Companion Simulator**: Standalone HTML/CSS/JS (`simulator/index.html`)
- **CI/CD & Distribution**: GitHub Actions (`macos-15-intel` build, `ubuntu-latest` deploy via `appleboy/scp-action@v1`) → FlareStore IPA repository

## Folder Layout
```text
LavalBins/
├── .github/workflows/
│   └── build-ipa.yml               # Unsigned build, ad-hoc sign, IPA package, FlareStore VPS deploy
├── LavalBins/                      # Main iOS app target
│   ├── App/                        # App entry point & RootTabView
│   ├── Assets.xcassets/            # AppIcon (1024x1024) & AccentColor
│   ├── Services/                   # NotificationManager, ScheduleVerifier, ZoneResolver
│   ├── Shared/                     # Shared across app & widget (models, engine, store, theme, constants)
│   ├── ViewModels/                 # AppState
│   ├── Views/                      # Home, Schedule, Settings, AddressEditor, VerifySheet, DebugSimulatorLab
│   │   └── Components/             # BinBadgeView, SimulationModeBanner, VerificationBannerView
│   ├── Info.plist
│   └── LavalBins.entitlements
├── LavalBinsWidget/                # WidgetKit extension target (shares LavalBins/Shared)
│   ├── LavalBinsWidget.swift
│   ├── Info.plist
│   └── LavalBinsWidgetExtension.entitlements
├── LavalBinsTests/                 # Unit test target (XCTest)
│   ├── ScheduleEngineTests.swift
│   ├── SharedStoreTests.swift
│   ├── VerificationStatusTests.swift
│   └── ZoneResolverTests.swift
├── simulator/
│   └── index.html                  # Browser-based simulator (excluded from Xcode/IPA builds)
├── LavalBins App Icon.jpeg         # Source icon artwork
└── project.yml                     # XcodeGen project specification (version source of truth)
```

## Run, Build & Test Notes
- **Generate project**: Run `xcodegen generate` after adding, removing, or moving files, or after changing `project.yml` (do not rely on manual `.xcodeproj` edits).
- **Build & run**: Open `LavalBins.xcodeproj` in Xcode 15+ and run the `LavalBins` scheme on an iOS 17+ Simulator or device.
- **Unit tests**: Run `Cmd+U` in Xcode (or `xcodebuild test -project LavalBins.xcodeproj -scheme LavalBins -destination 'platform=iOS Simulator,name=iPhone 15'`).
- **Browser simulator**: Open `simulator/index.html` directly in a browser (`file://`); no build step or server is required.
- **Release versioning**: Current version in `project.yml` is `1.0.4` (`5`). `INFOPLIST_FILE` uses `GENERATE_INFOPLIST_FILE: "NO"` with `project.yml` `info.properties` as the source for `Info.plist` keys (including the widget's `NSExtension`).

## Feature History
See [BLUEPRINT.md](BLUEPRINT.md) for architecture overview and the full chronological feature and change log.
