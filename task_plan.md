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

---

# Task Plan: Apply Daymark Project Icon

## Goal
Generate a Daymark app icon that matches the countdown/day-count product, install it into the macOS asset catalog, and verify Xcode accepts the asset set.

## Phases
- [x] Phase 1: Inspect app code and current asset catalog.
- [x] Phase 2: Generate and save a 1024px source icon.
- [x] Phase 3: Produce all macOS AppIcon PNG sizes and update `Contents.json`.
- [x] Phase 4: Build the app target to verify asset compilation.

## Key Questions
1. What visual concept matches Daymark without adding unsupported product meaning?
2. Which AppIcon sizes does the existing macOS asset catalog require?

## Decisions Made
- Use the existing `Daymark/Assets.xcassets/AppIcon.appiconset` rather than adding a separate icon asset.
- Preserve the modified `Daymark/ContentView.swift`; this task does not require editing app code.
- 2026-07-03 refinement: replace the initial calendar/sunrise/progress-ring icon with a simpler calendar plus stopwatch icon per user request.
- 2026-07-03 refinement 2: replace the calendar plus stopwatch icon with an even simpler centered blank calendar containing only one tick.

## Errors Encountered
- `plutil -lint Daymark/Assets.xcassets/AppIcon.appiconset/Contents.json` reported `Unexpected character { at line 1`; verified the file with `python3 -m json.tool` instead.

## Status
**Complete** - The centered blank calendar plus tick icon PNGs are installed, Xcode generated `AppIcon.icns`, and the Debug app build succeeded.

---

# Task Plan: Event Count Rules and Display Formats

## Goal
Let each Daymark event choose whether the first day counts and how the duration is displayed, then make the app and widget render the same value.

## Phases
- [x] Phase 1: Inspect event model, calculator, widget snapshot, widget view, and tests.
- [x] Phase 2: Add event-level count convention and display format data.
- [x] Phase 3: Update app form, sidebar/detail preview, and widget rendering.
- [x] Phase 4: Add focused calculator tests and run command-line verification.

## Decisions Made
- Store these options on `CountdownEvent`, not only in app settings, so each widget-selected event carries its own display rule.
- Keep defaults compatible with the current app: first day not counted and display in days.

## Status
**Complete** - Event-level first-day counting and display formats are implemented for the app and widget. `DaymarkTests` and Debug build passed.

---

# Task Plan: Event Trash Recovery

## Goal
Add a recycle bin so deleted events remain recoverable for 7 days and can also be manually emptied.

## Phases
- [x] Phase 1: Inspect current delete, snapshot, and sidebar selection paths.
- [x] Phase 2: Add event-level deletion timestamp and 7-day expiration helpers.
- [x] Phase 3: Replace destructive delete with soft delete, add trash UI, restore, permanent delete, and empty trash.
- [x] Phase 4: Add focused tests and run command-line verification.

## Decisions Made
- Use `deletedAt` on `CountdownEvent` so deleted events stay in SwiftData for recovery.
- Exclude deleted events from the main event list and Widget snapshot.
- Keep default delete confirmation, but change the result to "move to trash" instead of permanent deletion.

## Status
**Complete** - Deleted events move to a 7-day trash, can be restored or permanently deleted, and trash can be emptied manually. `DaymarkTests` and Debug build passed.

---

# Task Plan: Sidebar Trash Interaction Refinement

## Goal
Move trash cleanup out of the global top-right toolbar, make sidebar categories collapsible, and fix Cmd+Backspace deleting the wrong event.

## Phases
- [x] Phase 1: Inspect current sidebar, toolbar, selection, and delete shortcut paths.
- [x] Phase 2: Move empty-trash action into the trash context/detail area.
- [x] Phase 3: Make sidebar sections collapsible.
- [x] Phase 4: Route delete shortcuts through the current selection instead of captured detail data.
- [x] Phase 5: Run command-line build/test verification.

## Decisions Made
- Keep clear-trash destructive confirmation, but expose it inside the trash section/detail instead of as a global toolbar action.
- Use current `selectedEventID` for keyboard deletion to avoid deleting the fallback first event.

## Status
**Complete** - Trash cleanup moved out of the top-right toolbar, sidebar sections are collapsible, and delete shortcuts now resolve the current selection. `DaymarkTests` and Debug build passed.

---

# Task Plan: Event Notifications

## Goal
Add per-event local notifications so Daymark can remind users daily, weekly, or yearly at a chosen time.

## Phases
- [x] Phase 1: Commit current default-star fix and create a feature branch.
- [x] Phase 2: Add notification schedule data to `CountdownEvent`.
- [x] Phase 3: Add a local notification scheduler with logging and permission handling.
- [x] Phase 4: Add event-detail and settings UI for notification configuration.
- [x] Phase 5: Add focused unit tests for schedule generation.
- [x] Phase 6: Run command-line tests/build, commit, push, and create PR if a remote is available.

## Decisions Made
- Use local `UserNotifications` scheduling, not APNs and not WidgetKit, so notifications can fire after the app has scheduled them without the app staying in the foreground.
- Store notification settings per event, matching the existing per-event day-count and display settings.
- Keep one pending notification request per event using a stable `daymark.event.<UUID>` identifier.
- Do not run UI tests because notification permission prompts require user interaction.

## Errors Encountered
- The repository currently has no configured git remote and `gh` is not installed, so PR creation may be blocked after local implementation.
- Initial notification test build produced one Swift actor-isolation warning from using `DaymarkNotificationSchedule.identifier` as a function reference; replaced it with an explicit closure and reran verification cleanly.
- `git push -u origin codex/add-event-notifications` failed because `origin` is not configured.
- `gh pr create --fill --base main --head codex/add-event-notifications` failed because `gh` is not installed.

## Status
**Complete locally, PR blocked by repository setup** - Build and `DaymarkTests` passed; implementation is committed on `codex/add-event-notifications`, but push/PR needs a configured remote or GitHub CLI.

---

# Task Plan: Widget Timeline Freshness

## Goal
Make the desktop widget update day counts from precomputed daily timeline entries instead of depending on the main app being open around midnight.

## Phases
- [x] Phase 1: Inspect current widget provider and tests.
- [x] Phase 2: Add a shared daily timeline date generator.
- [x] Phase 3: Update `DaymarkWidgetProvider.timeline` to return multiple future entries.
- [x] Phase 4: Add focused tests for daily timeline dates.
- [x] Phase 5: Run command-line tests/build and commit.

## Decisions Made
- Generate `Date()` plus 60 future local `00:01` entries; day-count transitions are calendar-day based, so one entry after midnight is enough.
- Keep app-triggered `WidgetCenter.shared.reloadAllTimelines()` for user edits, but reduce dependence on foreground app runtime for normal daily changes.

## Errors Encountered
- Running build and tests in parallel against the same `/tmp/DaymarkDerivedData` caused the unit-test host to be killed before establishing a connection. Rerunning `DaymarkTests` by itself passed.

## Status
**Complete** - Widget now precomputes daily timeline entries; Debug build and `DaymarkTests` passed.

---

# Task Plan: Event Search and Sorting

## Goal
Make the left sidebar easier to use when the user has many events by adding event search and configurable sorting.

## Phases
- [x] Phase 1: Inspect current sidebar list and selection paths.
- [x] Phase 2: Add event search state and filtering.
- [x] Phase 3: Add sort order options and toolbar menu.
- [x] Phase 4: Add empty search-result feedback.
- [x] Phase 5: Run command-line build/tests and commit.

## Decisions Made
- Search applies only to active events, not the trash section.
- Search respects the existing `显示归档` toggle.
- Sorting changes only the sidebar presentation order; persistence and widget snapshot behavior stay unchanged.

## Errors Encountered
- `DaymarkTests` emitted an XCTest framework binary parsing warning, but all tests passed and the app build had no warning.

## Status
**Complete** - Sidebar search and sort controls are implemented; Debug build and `DaymarkTests` passed.

---

# Task Plan: Deep Links and Default Settings

## Goal
Make widget/notification clicks open the matching event in Daymark, and let settings define new-event defaults without adding custom color theming.

## Phases
- [x] Phase 1: Record current dirty state and identify routing/default-setting boundaries.
- [x] Phase 2: Add a small app navigation route layer and URL parsing for `daymark://event/<UUID>`.
- [x] Phase 3: Apply deep-link selection in the main sidebar/detail UI and route notification clicks through the same path.
- [x] Phase 4: Add default display style, default symbol, and default notification time settings for new events.
- [x] Phase 5: Do a minimal refactor that moves reusable routing/default helpers out of `ContentView.swift`.
- [x] Phase 6: Run focused tests/build and record verification.

## Decisions Made
- Do not add event colors or theme controls; keep the app using native macOS tint/material styling.
- Prefer small support files over a large `ContentView.swift` rewrite in this pass.

## Errors Encountered
- Initial focused test build failed because `ContentView` used `DaymarkNavigationRouter()` as a default parameter for a main actor-isolated type; resolved by making the router an explicit initializer argument and updating the preview.
- Generated Info.plist build settings did not emit `CFBundleURLTypes`; resolved by adding explicit root-level `Daymark-Info.plist`.
- Putting the explicit plist under the synchronized `Daymark/` source folder caused a resource-copy warning; resolved by keeping `Daymark-Info.plist` at the project root.

## Status
**Complete** - Deep links, notification routing, new-event defaults, focused refactor, unit tests, URL scheme inspection, and Debug build are complete.

---

# Task Plan: Event Advance Reminders

## Goal
Add optional one-time target-date reminders for events so users can be notified on the day of an event or several days before it.

## Phases
- [x] Phase 1: Inspect current notification model, scheduler, UI, and tests.
- [x] Phase 2: Add notification lead-time data to `CountdownEvent`.
- [x] Phase 3: Schedule one-time target reminders alongside existing repeated notifications.
- [x] Phase 4: Add event-detail UI and summary text.
- [x] Phase 5: Add focused scheduler tests.
- [x] Phase 6: Run command-line build/tests and commit.

## Decisions Made
- Keep existing daily/weekly/yearly repeated notification behavior unchanged.
- Add a separate target reminder with choices: no reminder, same day, 1 day before, 3 days before, or 7 days before.
- Use the event notification time for both repeated notifications and target reminders.
- Do not schedule target reminders whose fire date is already in the past.

## Errors Encountered
- None yet.

## Status
**Complete** - Event target reminders are implemented; Debug build and `DaymarkTests` passed.

---

# Task Plan: Widget Preview UI

## Goal
Replace the event detail preview with a closer simulation of the actual desktop widget UI.

## Phases
- [x] Phase 1: Confirm current git state and latest commit.
- [x] Phase 2: Inspect existing event detail preview and widget rendering.
- [x] Phase 3: Add app-side small and medium widget preview cards.
- [x] Phase 4: Run command-line build/tests and commit.

## Decisions Made
- Keep this as an app-side preview only; do not change the WidgetKit extension runtime behavior.
- Show both small and medium previews so the detail page reflects the two widget sizes the user has been tuning.
- Reuse the same countdown calculation, title, icon, target-date formatting, and status labels as the widget layout.

## Errors Encountered
- First patch attempt used `/Users/liaohr/code/xcode/Daymark/ContentView.swift`; corrected to `/Users/liaohr/code/xcode/Daymark/Daymark/ContentView.swift`.

## Status
**Complete** - Event detail now shows small and medium widget-style previews; Debug build and `DaymarkTests` passed.

---

# Task Plan: Large Multi-Event Widget

## Goal
Add a large desktop widget that shows multiple Daymark events at once while preserving the existing small and medium single-event widgets.

## Phases
- [x] Phase 1: Confirm current git state and inspect widget provider/rendering.
- [x] Phase 2: Add shared event selection logic for multi-event widget rows.
- [x] Phase 3: Update widget entry/provider/view to support `.systemLarge`.
- [x] Phase 4: Add focused tests for multi-event ordering and filtering.
- [x] Phase 5: Run command-line build/tests and commit.

## Decisions Made
- Small and medium widgets keep the existing selected/default single-event behavior.
- Large widget shows multiple active events, with the selected/default event first and upcoming events after it.
- Limit the large widget list to 5 events to avoid cramped rows and text overlap.

## Errors Encountered
- None yet.

## Status
**Complete** - Large multi-event widget support is implemented; Debug build and `DaymarkTests` passed.

---

# Task Plan: Widget Gallery Icon and Family Registration

## Goal
Make the macOS widget gallery pick up Daymark's real icon and refresh the widget extension metadata after adding the large widget family.

## Phases
- [x] Phase 1: Inspect the registered widget extension bundle used by macOS.
- [x] Phase 2: Add the app asset catalog to the widget extension resources.
- [x] Phase 3: Bump app/widget build versions to force metadata refresh.
- [x] Phase 4: Rebuild the default Xcode DerivedData product so LaunchServices/PluginKit see the updated extension.
- [x] Phase 5: Run command-line build and unit-test verification.

## Decisions Made
- Keep using the existing `Daymark/Assets.xcassets` icon set instead of duplicating icon PNGs for the widget target.
- Bump `CURRENT_PROJECT_VERSION` from 1 to 2 for the app and widget targets because Widget Gallery can cache extension metadata.
- Build once with the repository `/tmp/DaymarkDerivedData` path for repeatable verification, then build once with Xcode's default DerivedData path to update the actually registered debug app bundle.

## Errors Encountered
- The registered `DaymarkWidget.appex` already contained the large-widget code, but it did not package `AppIcon.icns` or `Assets.car`; Widget Gallery therefore showed a generic icon and could continue showing stale metadata.

## Status
**Complete** - The widget extension now packages the app icon assets, the registered debug bundle has build version 2, and Debug build plus `DaymarkTests` passed.

---

# Task Plan: Sidebar Archive and View Menu Sort

## Goal
Move event sorting out of the sidebar toolbar into the macOS View menu, and show archived events as their own collapsible sidebar section.

## Phases
- [x] Phase 1: Inspect current sidebar, sorting, and archive filtering.
- [x] Phase 2: Add a View-menu sorting command wired to the same event sort setting.
- [x] Phase 3: Replace the "显示归档" toolbar toggle with an "归档" sidebar section.
- [x] Phase 4: Run command-line build/tests and record verification.

## Decisions Made
- Use the existing `CountdownEvent.isArchived` field; no data migration is needed.
- Store the sort order in app storage so the View menu command and sidebar list share one setting.

## Errors Encountered
- None yet.

## Status
**Complete** - Sorting now lives in the macOS View menu, archived events have their own sidebar section, and Debug build plus `DaymarkTests` passed.

---

# Task Plan: ContentView View Extraction

## Goal
Reduce `ContentView.swift` size and responsibility by moving existing SwiftUI subviews into focused files without behavior changes.

## Phases
- [x] Phase 1: Record baseline structure and file-size target.
- [x] Phase 2: Move sidebar row/header views into a sidebar-specific file.
- [x] Phase 3: Move widget preview views into a preview-specific file.
- [x] Phase 4: Move event and trash detail views into detail-specific files.
- [x] Phase 5: Run command-line build/tests and record verification.

## Decisions Made
- Keep `ContentView` as the owner of selection, mutation, persistence, widget reload, and notification sync in this pass.
- Do not change UI behavior, labels, shortcut wiring, or persistence behavior.
- Use top-level internal view types for extracted views so `ContentView` can reference them across files.

## Errors Encountered
- None yet.

## Status
**Complete** - `ContentView.swift` now keeps the root composition and behavior logic, extracted view-only types build successfully, and Debug build plus `DaymarkTests` passed.

---

# Task Plan: GitHub Release 1.0.0

## Goal
Publish the Daymark repository to GitHub and attach an optimized macOS Release build as version `1.0.0`.

## Phases
- [x] Phase 1: Inspect repository, remote, and version settings.
- [x] Phase 2: Add public README and repository ignore rules.
- [x] Phase 3: Set app/widget marketing version to `1.0.0`.
- [x] Phase 4: Build optimized Release artifact and package it.
- [ ] Phase 5: Commit, push `main`, and create GitHub Release `v1.0.0`.

## Decisions Made
- Use `git@github.com:liaohr9/Daymark.git` as `origin` because the user provided it.
- Keep local ad-hoc signing because this machine does not have a Developer ID signing requirement in the request.
- Remove Xcode `xcuserdata` from Git tracking while keeping the local file.

## Errors Encountered
- Initial Release signature check showed the app/widget did not include the local snapshot temporary entitlement because Release build settings did not point at the entitlement files. Added Release `CODE_SIGN_ENTITLEMENTS` for both targets and rebuilt successfully.

## Status
**Currently in Phase 5** - Release artifact is packaged; committing and publishing to GitHub next.

---

# Task Plan: Release Snapshot Permission Fix

## Goal
Fix the `v1.0.0` Release app so widget snapshot writing uses the local fallback path instead of the unsigned App Group container.

## Phases
- [x] Phase 1: Identify the failing path from the screenshot and current store implementation.
- [x] Phase 2: Change the snapshot store to default to local fallback storage for unsigned builds.
- [x] Phase 3: Add regression coverage for the default local snapshot path.
- [x] Phase 4: Rebuild tests and optimized Release artifact.
- [ ] Phase 5: Commit, push, and refresh the `v1.0.0` tag/artifact.

## Decisions Made
- Keep App Group support behind an explicit `USE_APP_GROUP_WIDGET_SNAPSHOT` compile flag.
- Keep the normal local path at `~/Library/Application Support/Daymark/WidgetSnapshot/`.

## Errors Encountered
- The previous Release still preferred `group.liaohr.Daymark` because `WidgetSnapshotStore` used App Group whenever the build was not Debug.

## Status
**Currently in Phase 5** - Tests and Release build passed; committing and refreshing `v1.0.0` next.
