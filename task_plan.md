# Task Plan: Build Configurable Daymark Widget

## Goal
Iteratively build Daymark into a macOS countdown/day-count app with a configurable WidgetKit desktop widget.

## Phases
- [x] Phase 1: Replace starter model with countdown domain model, calculator, shared snapshot types, and unit tests.
- [x] Phase 2: Build the main macOS event management panel with create/edit/delete and display settings.
- [x] Phase 3: Add shared widget snapshot writing from the app and reload WidgetKit timelines after data changes.
- [x] Phase 4: Add `DaymarkWidget` WidgetKit extension target and render small/medium widgets.
- [x] Phase 5: Add App Intents configuration so each widget instance can choose an event.
- [x] Phase 6: Run command-line verification and record remaining runtime/manual widget-gallery checks.

## Decisions Made
- Use the current macOS target; do not convert to iOS.
- Use SwiftData as the app source of truth.
- Use compact JSON snapshots for widget reads instead of making the widget extension open the SwiftData store directly.
- Use WidgetKit `AppIntentConfiguration` for the final configurable widget.
- Use `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` for command-line builds because global `xcode-select` points to Command Line Tools.

## Errors Encountered
- XcodeBuildMCP scheme listing failed because its environment could not find `xcodebuild`; shell `xcodebuild` with `DEVELOPER_DIR` remains the verified path.
- Enabling App Group entitlements failed because this Mac has 0 valid code-signing identities; entitlements files are kept in the repo but not linked from build settings so command-line builds remain green.
- Desktop widget could not select/display newly created events because the widget configuration query could not read the app's event data. The verified Debug fix keeps app/widget sandboxed and shares only `~/Library/Group Containers/group.liaohr.Daymark/daymark-widget-snapshot.json` through local temporary entitlements.
- While fixing the widget data path, `ContentView.swift` failed to compile because `saveAndReloadWidgets(including:)` was passed where `() -> Void` was required; resolved by wrapping it in a no-argument closure.
- Disabling sandbox made the app read an empty non-sandbox SwiftData store while the user's event remained in `~/Library/Containers/liaohr.Daymark/.../default.store`; resolved by restoring sandbox for Debug and sharing only the widget snapshot through a temporary local entitlement.
- Desktop widget configuration still shows no events on manual check. Added unified logging around app snapshot writes, snapshot store reads/writes, AppIntent entity query, and widget timeline resolution.
- Logs showed `DaymarkWidget` did call `defaultResult`, but reading `~/Library/Group Containers/group.liaohr.Daymark/daymark-widget-snapshot.json` failed with `NSCocoaErrorDomain Code=257` / `Operation not permitted`; Debug now skips App Group lookup and shares `~/Library/Application Support/Daymark/WidgetSnapshot/` through temporary local entitlements.
- Sandbox rewrote `homeDirectoryForCurrentUser`/`getpwuid` to each process container, so app and widget used different fallback paths. Debug fallback now resolves the real account home with `NSHomeDirectoryForUser(NSUserName())`, then `/Users/<account>`.
- Current widget refresh still depends too much on a single `.after(nextMidnight)` reload. Apple Calendar-style widgets precompute timeline entries for known future state changes, so Daymark should generate daily entries and compute day counts from `entry.date`.

## Status
**Needs next iteration** - Debug build/test pass, widget reads the shared snapshot successfully, but background freshness should be improved by replacing the single-entry timeline with multi-day timeline entries.
