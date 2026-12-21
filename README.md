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
