# Reach

A native macOS app in SwiftUI. It runs on this Mac only, with a local
SwiftData database and no server.

Status: af sinds 2026-11-07, stories S-001 tot S-065 done; M9 (Parallels Toolbox-tools, vanaf S-066) is in 2026-12 heropend. De werkregels hieronder gelden voor een eventuele fix.

## Layout

- `Sources/Reach/` the app. `App.swift` has the window, menus, and the database location.
  One folder per feature, see `ARCHITECTURE.md`. `Settings/` has the Settings window and app-wide pages; `UI/` has only shared parts.
- `Sources/ReachKit/` rules and data logic with no SwiftUI. Tests in `Tests/ReachKitTests/`.
- `Package.swift` a Swift package. There is no Xcode project.
- `build.sh` builds, signs, and installs `~/Applications/Reach.app`.
- `Icon/AppIcon.icon` the app icon, an Icon Composer file (JSON plus SVG layers). `build.sh` compiles it with `tools/make_icon.sh`; `tools/icon_review.sh` renders every look into one PNG.
- `docs/` the brief, the screen index, and the user stories. See `docs/INDEX.md`.
- `ARCHITECTURE.md` how the parts fit together.
- `Sources/Reach/SelfTest/` the self-test checks, per milestone.
- `Resources/` en `Info.plist.in`: gecompileerd icoon en Info.plist-sjabloon voor build.sh. `README.md`: publieke uitleg en status.

## Stories

- `docs/STORIES.md` is the only place for what has to be built and how far it is. There is no TODO or backlog file next to it; the brief says what is wanted, never the status.
- Status follows `main`: `done` means the code is on `main`; `doing` means part of it is built, or it sits on a branch that is not merged yet; `todo` means nothing is built.
- Change `Status:` in the same commit as the code.
- A new wish or bug first gets a story or an acceptance line, then gets built.

## Build and check

- Build and install: `./build.sh`. Add `--open` to restart the app with the new build. The build shows warnings; fix them.
- Unit tests: `swift test --scratch-path ~/Library/Developer/Reach/test-build`.
- Self-test (the app's real functions on a /tmp store): `tools/selftest.sh`. Exit 0 when every check passes. Add a check for every story with logic in `SelfTest.swift`. `tools/selftest.sh workflows,launcher` runs only those check groups (`SelfTest.groups`); a wrong name prints the list.
- Snapshots with sample data: `tools/snap.sh`.
  It writes `/tmp/Reach-shots/<page>-light.png` and `-dark.png` for every sidebar page, and `settings-<tab>-light.png` and `-dark.png` for every Settings tab, then quits. `APP_SNAPSHOT_PAGES=all,settings tools/snap.sh` limits the pages.
  For a panel, sheet, or popover, add a capture to `Snapshot.swift` like the Settings loop.
- Snapshots, seed data, and the self-test refuse to run without `APP_STORE` in /tmp.
- Never test against the real database in `~/Library/Application Support/Reach/`.
- Grid checks: `tools/grid-lint.sh` and `swift tools/check-layout.swift /tmp/Reach-shots/*-layout.json`. Both print PASS.

### How often to run what

- Every commit: `swift test --scratch-path ~/Library/Developer/Reach/test-build` and `./build.sh`.
- Quick feedback on the part you changed: `tools/selftest.sh <groups>`.
- The full `tools/selftest.sh` once, just before opening a PR.
- Snapshots and grid checks only for a commit that changes UI, and only the affected pages (`APP_SNAPSHOT_PAGES=…`). Look at light and dark.
- The Quick Look focus checks (and the 200 ms file search timing) flake on this Mac: report them, don't loop re-running.
- When Sander asks for a full run, run the full self-test, all snapshots and the grid checks anyway.
- A change is done when `swift test` passes, the build has no errors or warnings, and, for a UI change, the grid checks pass and you looked at the light and dark snapshots. A PR is ready when the full self-test passed once (apart from the known flaky checks).

## Design rules

- Use Apple's controls and system styles. Only the accent color is custom: `UI/Theme.swift` (`ThemeStore.defaultID`). People change it, and light or dark mode, in Settings > Appearance.
- Views use `.tint`, `Palette.accent`, `Palette.accentText` (accent-colored text), and `Palette.onAccent` (text on an accent fill). Never hard-code colors, radii, or durations in views.
- Compare accents: add `APP_ACCENT=<id>` to the snapshot command.
- Spacing comes from `Space` in `UI/Grid.swift`, on a 4 pt grid. Mark custom pages and cards with `.gridArea` and `.gridProbe`.
- Windows open calm: `.noInitialFocus()` on every window and sheet (no focus ring or selected text on open), `.fitsContent()` on sheets and Settings tabs (no scroll bar with nothing to scroll). System scroll bars. Both in `UI/WindowBehavior.swift`.
- Settings: one tab per topic in `Settings/SettingsView.swift`, one grouped Form per tab. Add a case to `SettingsTab` for a new tab.
- Window chrome (title bar, toolbar, sidebar, menus, sheets) stays system. Buttons use system styles, like `.borderedProminent`.
- Colors: `.primary`, `.secondary`, `.tint`, and system colors. Never fixed grays or white for text.
- Every action has a menu bar item and a keyboard shortcut.
- `Label` for icon and text pairs. SF Symbols for icons.
- `ContentUnavailableView` for empty states.
- Liquid Glass belongs to floating controls only, never to content.

## Skills

The bama plugin has a skill for each step: `mac-design` (design rules),
`design-system` (accent and tokens), `layout-grid`, `ux-design`,
`swift-swiftui`, `os-integrations`, `performance`, `build-and-verify`,
`test-mac-app`, `app-icon`, `user-stories`, and `improve-loop`. Use them.

## Git

- Commit after each working change, with a message that says what the user can now do.
