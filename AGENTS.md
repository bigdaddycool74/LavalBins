# Agent Guidelines — LavalBins

## Repository Conventions
- `project.yml` is the source of truth for Xcode targets, bundle IDs, entitlements, `Info.plist` keys, and version numbers. Regenerate the Xcode project with `xcodegen generate` after structural or `project.yml` changes.
- Both `LavalBins` and `LavalBinsWidgetExtension` share code under `LavalBins/Shared` and persist data through App Group `group.07ebc045030d1934.1`. Keep widget-safe dependencies inside `LavalBins/Shared`.
- Do not add `simulator/index.html` to `project.yml` app sources, IPA packaging, or `vps-deploy/`.
- Preserve offline-first schedule integrity: failed or partial `laval.ca` verification checks must never silently overwrite local schedule calculations.
- Do not run git commits, pushes, version bumps, or release workflows automatically unless explicitly requested.

## Feature Tracking & Handoff Rules
- Before implementing a new feature, check `BLUEPRINT.md` and the codebase to avoid duplicates.
- At the end of any task that adds or modifies features/behavior, append a concise entry to `## Feature & Change Log` in `BLUEPRINT.md` (date, AG1/AG2 or user, summary, files touched).
- If you edited code without updating `BLUEPRINT.md`, explicitly flag that in your final response.
