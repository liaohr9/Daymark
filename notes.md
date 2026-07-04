# Notes: Daymark macOS Countdown Widget Research

## Local Project Facts
- Repository path: `/Users/liaohr/code/xcode/Daymark`
- Xcode project: `Daymark.xcodeproj`
- Scheme: `Daymark`
- App target builds as macOS, not iOS Simulator.
- Existing app uses SwiftUI and SwiftData:
  - `Daymark/DaymarkApp.swift`
  - `Daymark/ContentView.swift`
  - `Daymark/Item.swift`
- Verified command-line build:
  - `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Daymark.xcodeproj -scheme Daymark -configuration Debug -destination 'platform=macOS' -derivedDataPath /tmp/DaymarkDerivedData build`
  - Result: `** BUILD SUCCEEDED **`
- Verified command-line tests:
  - `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Daymark.xcodeproj -scheme Daymark -configuration Debug -destination 'platform=macOS' -derivedDataPath /tmp/DaymarkDerivedData test`
  - Result: `** TEST SUCCEEDED **`

## Apple Documentation Findings

### macOS desktop widgets
- Apple macOS developer page says widgets can be added to the Mac desktop or kept in Notification Center.
- Apple WidgetKit docs say native Mac app widgets can be placed on the desktop and in Notification Center.
- Apple 2023 developer news notes widgets run in new places including the desktop on Mac.

### Widget implementation model
- WidgetKit widgets are built as widget extensions.
- WidgetKit uses a timeline provider/timeline entries to decide when a widget view updates.
- Apple documents that WidgetKit enforces a minimum reload interval; day-level countdowns fit this constraint better than second-level timers.
- WidgetCenter can request widget timeline reloads when app state changes.

### Configuration
- WidgetKit supports configurable widgets using App Intents.
- An event selector in the widget configuration is feasible if events are exposed as AppEntity options.

### Data sharing
- macOS App Groups allow communication/shared access between sandboxed apps/extensions.
- SwiftData `ModelConfiguration` includes app group container support.
- Practical implication: store event data in a shared App Group container, or mirror a small widget-readable snapshot into App Group `UserDefaults`/JSON.

## Product Implications
- MVP is feasible with SwiftUI + SwiftData + WidgetKit + App Groups.
- The widget should show days, not live seconds, because WidgetKit update scheduling is system-managed.
- Main app should own event creation/editing/deletion; widget should be read-only or minimally interactive.
- After saving an event, call WidgetCenter reload APIs so widgets refresh promptly, while still accepting system scheduling limits.

## Implementation Results
- Replaced the starter `Item` model with `CountdownEvent`.
- Added `CountdownCalculator`, `WidgetSnapshot`, and `WidgetSnapshotStore` under `DaymarkShared/`.
- Rebuilt the main app as a `NavigationSplitView` event manager with settings and widget snapshot writes.
- Added `DaymarkWidget` as a WidgetKit extension target embedded in `Daymark.app`.
- Implemented `AppIntentConfiguration` with `EventSelectionIntent`, `CountdownEventEntity`, and `CountdownEventQuery`.
- Verified `Metadata.appintents` exists in:
  - `/tmp/DaymarkDerivedData/Build/Products/Debug/DaymarkWidget.appex/Contents/Resources/Metadata.appintents`
  - `/tmp/DaymarkDerivedData/Build/Products/Debug/Daymark.app/Contents/PlugIns/DaymarkWidget.appex/Contents/Resources/Metadata.appintents`

## Verification Results
- `xcodebuild ... test`: `** TEST SUCCEEDED **`
- Unit tests: 6 `CountdownCalculatorTests` passed.
- UI tests: 4 launch/UI tests passed.
- `xcodebuild ... clean build`: `** BUILD SUCCEEDED **`
- Debug widget data fix verified on 2026-07-02:
  - App and widget are sandboxed and signed locally with temporary read/write access to `~/Library/Group Containers/group.liaohr.Daymark/`.
  - Snapshot path: `~/Library/Group Containers/group.liaohr.Daymark/daymark-widget-snapshot.json`.
  - Snapshot contains the existing `期末考试` event, so widget configuration can list it.
  - Embedded widget AppIntent metadata exists at `/tmp/DaymarkDerivedData/Build/Products/Debug/Daymark.app/Contents/PlugIns/DaymarkWidget.appex/Contents/Resources/Metadata.appintents`.
- Manual widget diagnostics on 2026-07-02:
  - Added unified logs under subsystem `liaohr.Daymark`.
  - Initial logs showed `DaymarkWidget` invoked `defaultResult`, but reading `~/Library/Group Containers/group.liaohr.Daymark/daymark-widget-snapshot.json` failed with `NSCocoaErrorDomain Code=257` / `Operation not permitted`.
  - Moving Debug fallback to `~/Library/Application Support/Daymark/WidgetSnapshot/` first failed because sandbox APIs returned per-target container homes.
  - Final Debug fallback resolves the real account home and writes `/Users/liaohr/Library/Application Support/Daymark/WidgetSnapshot/daymark-widget-snapshot.json`.
  - Verified `DaymarkWidget` reads that file successfully with `events=2` and `activeEvents=2`.

## Current Limitation
- Debug uses local temporary entitlements because this Mac has 0 valid code-signing identities.
- Production should switch to real App Group entitlements by adding a valid Apple Development team/certificate and setting `CODE_SIGN_ENTITLEMENTS` for the app and widget targets.
- Current timeline implementation returns one entry and `.after(nextRefresh)`. If WidgetKit delays that reload while the app is not foreground, the displayed day count can stay stale.

## 2026-07-03 Event Count Rule and Display Format
- Added event-level count convention and display style fields to `CountdownEvent`; defaults preserve previous behavior: first day not counted and display in days.
- `DayCountConvention.inclusive` now adds 1 day for both future countdowns and past elapsed counts.
- Added display styles: days, weeks, months, years, years + months, years + months + days, and weeks + days.
- Widget snapshots now include `dayCountConvention` and `displayStyle`; decoding old snapshot JSON defaults missing fields to zero-based days.
- Main panel event details now expose `第一天` and `显示形式` controls. Existing app settings now describe only the default first-day rule for newly created events.
- Widget rendering uses the selected event's count convention and display style, and computes from `entry.date`.
- Verification:
  - `xcodebuild ... -only-testing:DaymarkTests test`: `** TEST SUCCEEDED **`, 9 `CountdownCalculatorTests` passed.
  - `xcodebuild ... build`: `** BUILD SUCCEEDED **`

## 2026-07-03 Trash Recovery
- Added `CountdownEvent.deletedAt` and helper methods for 7-day trash expiration.
- Normal delete now moves events to trash instead of immediately deleting them from SwiftData.
- Sidebar now shows a `回收站` section for recoverable deleted events, with context-menu restore and permanent-delete actions.
- Trash detail view shows deletion time and remaining recovery days.
- Manual `清空回收站` permanently deletes all currently recoverable trash events after confirmation.
- Expired trash entries are purged automatically during app save/reload flow.
- Widget snapshot generation excludes events with `deletedAt != nil`, so desktop widgets stop showing events moved to trash.
- Verification:
  - `xcodebuild ... -only-testing:DaymarkTests test`: `** TEST SUCCEEDED **`, 11 `CountdownCalculatorTests` passed.
  - `xcodebuild ... build`: `** BUILD SUCCEEDED **`

## 2026-07-03 Sidebar Trash Interaction Refinement
- Removed the global top-right `清空回收站` toolbar action.
- Exposed `清空回收站` inside the sidebar `回收站` section and inside the trash detail action row.
- Sidebar categories now use collapsible SwiftUI sections for `Widget 状态`, `事件`, and `回收站`.
- Fixed Cmd+Backspace delete routing by using the current `selectedEventID` at action time instead of a captured detail event. This avoids deleting the fallback first event when selection state and detail rendering diverge.
- Verification:
  - `xcodebuild ... build`: `** BUILD SUCCEEDED **`
  - `xcodebuild ... -only-testing:DaymarkTests test`: `** TEST SUCCEEDED **`, 11 `CountdownCalculatorTests` passed.

## 2026-07-03 Widget Freshness Finding
- Apple describes widgets as timeline-driven background extensions: the provider returns entries with dates, and the system displays each entry at the matching time.
- Apple Calendar-style behavior is to precompute known future transitions in the timeline, e.g. next meeting, in-meeting, next event, rather than needing the containing app to stay open.
- Daymark can do the same because day-count transitions are known: one update per local midnight.
- Recommended implementation:
  - Add a `referenceDate`/use `entry.date` for `CountdownCalculator.status(...)` instead of calling `Date()` inside the widget view.
  - In `timeline(for:)`, load the selected event once and generate entries for today plus the next 30-60 local midnights.
  - Use `.atEnd` after the generated entries, or `.after(lastEntryDate + smallOffset)`.
  - Keep `WidgetCenter.shared.reloadTimelines(ofKind:)` only after user changes event data in the app.
  - Later, move production data sharing to a real App Group.

## Open Implementation Choices
- Whether MVP widget selects one featured event globally or each widget instance chooses an event via App Intent.
- Whether persistence should use SwiftData directly in the App Group container or use SwiftData in app plus a compact shared snapshot for widgets.
- Whether to include menu bar quick access in v1 or leave it for a later iteration.

## 2026-07-04 Event Notifications Implementation Notes
- Branch: `codex/add-event-notifications`
- Planned notification engine: `UNUserNotificationCenter` with repeating `UNCalendarNotificationTrigger`.
- SDK evidence from `/Library/Developer/CommandLineTools/SDKs/MacOSX.sdk`: `UNUserNotificationCenter`, `UNCalendarNotificationTrigger`, `UNNotificationRequest`, and `requestAuthorization` are available on macOS 10.14+.
- Local notification requests should use stable identifiers so schedule changes can cancel or replace pending notifications.
- This repository currently has no `origin` remote and no `gh` command, so push/PR creation needs a remote URL or GitHub CLI setup.
- Implemented per-event fields for enabled state, daily/weekly/yearly frequency, hour, minute, and weekly weekday.
- Added `DaymarkNotificationScheduler` to request permission, replace pending Daymark notification requests, and log sync/add/cancel outcomes under subsystem `liaohr.Daymark`.
- Event detail now exposes notification controls; Settings now exposes current notification authorization status and a request-permission button.
- Focused unit tests in `DaymarkNotificationScheduleTests` cover daily, weekly, yearly, excluded events, identifier stability, and invalid time clamping.
- Verification:
  - `xcodebuild ... -only-testing:DaymarkTests test`: `** TEST SUCCEEDED **`
  - `xcodebuild ... build`: `** BUILD SUCCEEDED **`
- Commit:
  - `e692ef4 feat(app): add event notifications` before final plan-record amend.
- Push/PR attempt:
  - `git push -u origin codex/add-event-notifications` failed: `origin` is not configured.
  - `gh pr create --fill --base main --head codex/add-event-notifications` failed: `gh` is not installed.

## 2026-07-04 Widget Timeline Freshness
- Current widget implementation before this pass:
  - `DaymarkWidgetProvider.timeline` returns a single entry.
  - It asks WidgetKit for another reload with `.after(nextRefresh)` at the next local `00:01`.
  - `DaymarkWidgetEntryView` already computes countdown values with `entry.date`, so multi-entry timelines can reuse the current rendering path.
- Implementation target:
  - Add a small shared helper that returns `[now] + next 60 local `00:01` dates.
  - Use those dates to build `DaymarkWidgetEntry` values from one snapshot read.
  - Add unit tests for count, first entry, next refresh date, and zero-day behavior.
- Implementation result:
  - Added `WidgetTimelineSchedule.dailyEntryDates(...)`.
  - `DaymarkWidgetProvider.timeline` now reads the snapshot once, resolves the configured event once, and returns 61 entries by default.
  - Timeline policy changed from `.after(nextRefresh)` with one entry to `.atEnd` after the generated entries.
- Verification:
  - `xcodebuild ... build`: `** BUILD SUCCEEDED **`
  - `xcodebuild ... -only-testing:DaymarkTests test`: `** TEST SUCCEEDED **`
  - Default Xcode DerivedData Debug build: `** BUILD SUCCEEDED **`
- Error note:
  - Running build and tests in parallel with the same derived data path killed the unit-test host before it could connect. Sequential test rerun passed.

## 2026-07-04 Event Search and Sorting
- Current event list:
  - `@Query(sort: \CountdownEvent.targetDate)` fetches events.
  - `visibleEvents` filters out trash and archived events unless `showArchived` is enabled.
  - Delete shortcuts and selection use `visibleEvents`, so search filtering must preserve that single source of truth.
- Implementation target:
  - Add sidebar `.searchable` for active event titles and symbols.
  - Add a toolbar sort menu with target date, title, created time, and updated time.
  - Show a lightweight empty state when search returns no active events.
- Implementation result:
  - Added scene-persisted sidebar search text and sort order.
  - `visibleEvents` now filters by archive visibility, then search text, then sort order.
  - Added sort menu options: target date, name, recently created, recently modified.
  - Added sidebar/detail empty state text for no search matches.
- Verification:
  - `xcodebuild ... build`: `** BUILD SUCCEEDED **`
  - `xcodebuild ... -only-testing:DaymarkTests test`: `** TEST SUCCEEDED **`
  - Test run emitted an XCTest framework binary parsing warning, but no Daymark compile warning or test failure.

## 2026-07-04 Event Advance Reminders
- Current notification scheduler:
  - Builds one repeated `UNCalendarNotificationTrigger` per notification-enabled event.
  - Request identifier format: `daymark.event.<UUID>`.
  - Bulk cleanup removes all pending requests with the `daymark.event.` prefix.
- Implementation target:
  - Add `CountdownNotificationLeadTime` with no reminder, same day, 1 day before, 3 days before, and 7 days before.
  - Add a second one-time request identifier `daymark.event.<UUID>.target`.
  - Use `targetDate - leadDays` plus event notification hour/minute as the one-time fire date.
  - Skip one-time target requests when the calculated fire date is not in the future.
- Implementation result:
  - Added `notificationLeadTimeRawValue` and `CountdownNotificationLeadTime`.
  - Notification sync now schedules the existing repeated notification plus an optional one-time target reminder.
  - Event detail notification settings now include `目标提醒`.
  - Added tests for target reminder identifier, target fire date, no-reminder, and past-fire-date behavior.
- Verification:
  - `xcodebuild ... build`: `** BUILD SUCCEEDED **`
  - `xcodebuild ... -only-testing:DaymarkTests test`: `** TEST SUCCEEDED **`

## 2026-07-04 Widget Preview UI
- Current detail preview before this pass:
  - `EventDetailView.preview` rendered a custom wide card, separate from the actual widget layout.
  - The widget extension renders header at top-left, countdown value centered, and target date at the bottom.
- Implementation target:
  - Replace the wide card with app-side previews that simulate real desktop widget composition.
  - Show small and medium sizes together so edits can be judged against both widget layouts.
- Implementation result:
  - Added `EventWidgetPreviewGallery`, `EventWidgetPreviewFamily`, and `EventWidgetPreviewCard` in `Daymark/ContentView.swift`.
  - The preview now uses the event icon, title, target date, display style, day-count convention, and widget-style past label `已`.
  - The gallery uses `ViewThatFits` to fall back from horizontal previews to a vertical stack if the detail pane is narrow.
- Verification:
  - `xcodebuild ... build`: `** BUILD SUCCEEDED **`
  - `xcodebuild ... -only-testing:DaymarkTests test`: `** TEST SUCCEEDED **`

## 2026-07-04 Large Multi-Event Widget
- Current widget before this pass:
  - `DaymarkWidget` supported only `.systemSmall` and `.systemMedium`.
  - `DaymarkWidgetEntry` carried one selected/default `WidgetEventSnapshot`.
  - Small and medium widgets already use a centered countdown value layout that should not change.
- Implementation target:
  - Add `.systemLarge` support.
  - Keep small/medium widgets single-event.
  - Show up to 5 active events in the large widget.
  - Put the selected/default event first, then upcoming active events by target date.
- Implementation result:
  - Added `WidgetSnapshot.activeEventsSortedByTargetDate` and `eventsForLargeWidget(matching:limit:)`.
  - `DaymarkWidgetEntry` now carries both `event` and `events`.
  - Large widget renders a compact multi-event list with icon, title, target date, and countdown value per row.
  - Large widget uses `daymark://events` as its generic widget URL.
  - Added tests for default-first ordering, selected-first ordering, archived filtering, and result limits.
- Verification:
  - `xcodebuild ... build`: `** BUILD SUCCEEDED **`
  - `xcodebuild ... -only-testing:DaymarkTests test`: `** TEST SUCCEEDED **`

## 2026-07-04 Widget Gallery Icon and Family Registration
- User-visible symptom:
  - Spotlight showed the updated Daymark app icon.
  - macOS Widget Gallery still showed a generic Daymark icon and only small/medium widget previews.
- Registered debug widget bundle:
  - `/Users/liaohr/Library/Developer/Xcode/DerivedData/Daymark-fxcujvjwdnpoqedhnynrinafyeih/Build/Products/Debug/Daymark.app/Contents/PlugIns/DaymarkWidget.appex`
- Findings:
  - The registered widget binary already included large-widget strings, including `large events resolved`, so the large widget code was present.
  - The widget extension resources did not include `AppIcon.icns` or `Assets.car`, so Widget Gallery had no target-specific icon asset to show.
  - The widget extension `Info.plist` did not include `CFBundleIconFile` or `CFBundleIconName` before adding the asset catalog to the widget target.
- Implementation result:
  - Added `Daymark/Assets.xcassets` to the `DaymarkWidget` resources build phase.
  - Set widget target asset catalog build settings for `AppIcon` and `AccentColor`.
  - Bumped app and widget `CURRENT_PROJECT_VERSION` from `1` to `2` to help macOS refresh extension metadata.
- Verification:
  - `/tmp/DaymarkDerivedData` Debug build: `** BUILD SUCCEEDED **`
  - Widget build log included `GenerateAssetSymbols`, `CompileAssetCatalogVariant`, and `Emplaced ... DaymarkWidget.appex/Contents/Resources/AppIcon.icns`.
  - `/tmp/DaymarkDerivedData/Build/Products/Debug/Daymark.app/Contents/PlugIns/DaymarkWidget.appex/Contents/Info.plist` now has `CFBundleIconFile = AppIcon`, `CFBundleIconName = AppIcon`, and `CFBundleVersion = 2`.
  - Default Xcode DerivedData Debug build: `** BUILD SUCCEEDED **`
  - Default Xcode DerivedData widget bundle now contains `Resources/AppIcon.icns` and `Resources/Assets.car`.
  - Final `pluginkit -m -A -v -i liaohr.Daymark.DaymarkWidget` reports the default DerivedData bundle with refreshed timestamp `2026-07-04 01:48:33 +0000`.
  - The currently registered default DerivedData widget bundle has `CFBundleIconFile = AppIcon`, `CFBundleIconName = AppIcon`, `CFBundleVersion = 2`, `Resources/AppIcon.icns`, and `Resources/Assets.car`.
  - `xcodebuild ... -only-testing:DaymarkTests test`: `** TEST SUCCEEDED **`

## 2026-07-04 Sidebar Archive and View Menu Sort
- User-visible target:
  - Remove the compact sort button from the window/sidebar toolbar.
  - Put sorting under the macOS menu bar `View` menu.
  - Remove the `显示归档` button and show archived events as a normal left sidebar section.
- Implementation result:
  - Added `DaymarkViewCommands` in `Daymark/DaymarkApp.swift`.
  - Added `CommandGroup(after: .sidebar)` with a `Picker("事件排序", ...)`, so sorting is available from the system menu bar View menu.
  - Moved `eventSortOrderRawValue` from `@SceneStorage` to `@AppStorage(DaymarkSharedConstants.eventSortOrderKey)` so the menu command and sidebar list share one setting.
  - Split `ContentView` event lists into `visibleEvents` and `visibleArchivedEvents`.
  - Added a collapsible `归档` sidebar section between `事件` and `回收站`.
  - Removed the sidebar toolbar sort menu and `显示归档` toggle.
  - Updated selection fallback so archived events still open the normal event detail pane.
- Verification:
  - `xcodebuild ... -derivedDataPath /tmp/DaymarkDerivedData build`: `** BUILD SUCCEEDED **`
  - `xcodebuild ... -derivedDataPath /tmp/DaymarkDerivedData -only-testing:DaymarkTests test`: `** TEST SUCCEEDED **`
  - Default Xcode DerivedData Debug build: `** BUILD SUCCEEDED **`

## 2026-07-04 Deep Links and Default Settings
- User direction:
  - Implement P0 deep linking.
  - Implement P1 default-setting improvements.
  - Do not add colors; preserve the simple native macOS look.
  - Refactor is acceptable if scoped and useful.
- Current dirty state before this iteration:
  - `Daymark/ContentView.swift` has the previous event-detail form grouping change.
  - `Daymark.xcodeproj/xcuserdata/liaohr.xcuserdatad/xcschemes/xcschememanagement.plist` has an unrelated Xcode scheme order change; leave it untouched.
- Code findings:
  - `DaymarkWidget/DaymarkWidget.swift` already emits `daymark://event/<UUID>` and `daymark://events` URLs.
  - `Daymark/DaymarkNotificationScheduler.swift` stores `eventID` in notification `userInfo`.
  - `Daymark/DaymarkApp.swift` logs notification clicks but does not route them.
  - `ContentView` owns `selectedEventID` locally, so deep links need a small shared route state or explicit binding.
  - Settings currently expose only the default first-day rule; new events always use `.days`, `"calendar"`, and `09:00`.
- Implementation result:
  - Added `DaymarkNavigationRouter` with parsing for `daymark://event/<UUID>` and `daymark://events`.
  - Registered the `daymark` URL scheme through root-level `Daymark-Info.plist`.
  - `DaymarkApp` now injects one router into `ContentView`, handles widget URLs via `.onOpenURL`, and turns notification clicks into the same event route.
  - `ContentView` applies routes by selecting active, archived, or trash events; it clears search when the current search would hide the routed event.
  - New events now use defaults for first-day rule, display style, icon, notification enabled state, notification frequency, notification time, weekday, and target lead time.
  - `SettingsView` exposes those defaults in native grouped settings sections without adding color or theme controls.
  - Moved `EventSortOrder` and `EventSymbolOption` into small support files.
- Verification:
  - `xcodebuild ... -only-testing:DaymarkTests/DaymarkNavigationRouterTests test`: `** TEST SUCCEEDED **`
  - `plutil -extract CFBundleURLTypes .../Daymark.app/Contents/Info.plist`: confirmed `daymark` scheme is present as an array entry.
  - `xcodebuild ... -only-testing:DaymarkTests test`: `** TEST SUCCEEDED **`
  - `xcodebuild ... build`: `** BUILD SUCCEEDED **`
- Notes:
  - Full UI click-through from macOS Widget Gallery was not automated; verification covered build output, route parsing, and non-UI unit tests.
  - The unrelated Xcode scheme order change remains untouched.

## 2026-07-04 Reuse Main Window for Widget Deep Links
- User-visible symptom:
  - Clicking a desktop widget deep link opened a new Daymark window each time.
  - Expected behavior: if the main Daymark window already exists, reuse it and select the routed event.
- Root cause:
  - The app root scene used `WindowGroup`, which allows multiple main-window instances and can create a new scene for external URL events.
- Implementation result:
  - Changed the main scene in `Daymark/DaymarkApp.swift` from `WindowGroup` to `Window("Daymark", id: "main")`.
  - Added `.defaultLaunchBehavior(.presented)` so the singleton main window still appears at normal app launch.
  - Kept the existing router, `.onOpenURL`, notification route handling, model container, and View menu commands unchanged.
- Verification:
  - `xcodebuild ... build`: `** BUILD SUCCEEDED **`
  - `xcodebuild ... -only-testing:DaymarkTests test`: `** TEST SUCCEEDED **`
- Notes:
  - This was not verified through an automated widget click because that would require desktop UI interaction; the code path now uses a singleton SwiftUI `Window` scene, which prevents multiple main windows by construction.

## 2026-07-04 ContentView View Extraction
- Baseline:
  - `Daymark/ContentView.swift`: 1328 lines.
  - Worktree before refactor has one unrelated unstaged Xcode user scheme change in `Daymark.xcodeproj/xcuserdata/.../xcschememanagement.plist`.
- Refactor target:
  - Move sidebar rows/headers to `Daymark/SidebarViews.swift`.
  - Move app-side widget preview views to `Daymark/WidgetPreviewViews.swift`.
  - Move event detail form to `Daymark/EventDetailView.swift`.
  - Move trash detail view to `Daymark/TrashEventDetailView.swift`.
  - Keep behavior-owning functions and state in `ContentView.swift` for this pass.
- Result:
  - `Daymark/ContentView.swift`: 774 lines after extraction.
  - Added `Daymark/SidebarViews.swift` for `EventRowView`, `SidebarSectionHeader`, and `TrashEventRowView`.
  - Added `Daymark/WidgetPreviewViews.swift` for the app-side widget preview gallery/card implementation.
  - Added `Daymark/EventDetailView.swift` for the editable event form and detail toolbar.
  - Added `Daymark/TrashEventDetailView.swift` for restore/permanent-delete detail UI.
  - `xcodebuild ... build` succeeded and compiled all four new Swift files.
  - `xcodebuild ... test -only-testing:DaymarkTests` succeeded.

## 2026-07-04 GitHub Release 1.0.0
- Requested remote: `git@github.com:liaohr9/Daymark.git`.
- Current branch before release publishing: `main`.
- No existing Git remote was configured before this release pass.
- `Daymark.xcodeproj/xcuserdata/.../xcschememanagement.plist` is tracked but is user-specific Xcode state; remove it from the Git index and ignore future `xcuserdata`.
- Release artifact target: `/tmp/DaymarkReleaseDerivedData/Build/Products/Release/Daymark.app`.
- Set `MARKETING_VERSION` to `1.0.0`.
- Release build command succeeded with `SWIFT_OPTIMIZATION_LEVEL=-O`, `SWIFT_COMPILATION_MODE=wholemodule`, and `GCC_OPTIMIZATION_LEVEL=3`.
- Release entitlements now include the local snapshot temporary path for app and widget: `/Library/Application Support/Daymark/`.
- Packaged artifact: `/tmp/Daymark-1.0.0-macos-arm64.zip`.
- SHA-256: `9197e8e167cdb85326f9b46d8f80cad5966ef08108603e60d3b1dc0c3ce6d692`.
- `DaymarkTests` passed after release configuration changes.

## 2026-07-04 Release Snapshot Permission Fix
- Symptom from latest Release app: `Widget 数据写入失败: You don't have permission to save the file "daymark-widget-snapshot.json" in the folder "group.liaohr.Daymark".`
- Root cause: `WidgetSnapshotStore.containerURL()` used `FileManager.containerURL(forSecurityApplicationGroupIdentifier:)` for every non-Debug build, so the Release app still chose `group.liaohr.Daymark`.
- Fix: default to the local fallback snapshot path and make App Group storage opt-in through `USE_APP_GROUP_WIDGET_SNAPSHOT`.
- Regression: `WidgetTimelineScheduleTests.testWidgetSnapshotStoreDefaultsToLocalFallbackPath()` asserts the default path is under `/Library/Application Support/Daymark/WidgetSnapshot/` and not under `group.liaohr.Daymark`.
- Verification:
  - `xcodebuild ... test -only-testing:DaymarkTests` passed.
  - Optimized Release build passed.
  - Release binary strings include `containerURL usingFallback` and no `usingAppGroup`.
  - App and widget entitlements include `/Library/Application Support/Daymark/`.
- Rebuilt artifact: `/tmp/Daymark-1.0.0-macos-arm64.zip`.
- SHA-256 after permission fix: `029a4b67e170eed017e4b9f398b551ef6d635939f0cf1fb61969dfbb2ac27abd`.

---

# Notes: Daymark App Icon

## Local Project Facts
- Repository path: `/Users/liaohr/code/xcode/Daymark`
- Existing app icon asset set: `Daymark/Assets.xcassets/AppIcon.appiconset`
- Current `AppIcon.appiconset/Contents.json` has macOS slots for 16, 32, 128, 256, and 512 points at 1x/2x, but no PNG filenames yet.
- Existing app code presents Daymark as a countdown/day-count event manager:
  - App navigation title: `Daymark`
  - Empty state SF Symbol: `calendar.badge.plus`
  - Default event symbol: `calendar`
  - Core labels: `还有`, `已过`, `就是今天`, `天`
- `Daymark/ContentView.swift` has pre-existing uncommitted changes and is not part of this icon task.

## Icon Direction
- Use a macOS app icon concept centered on a rounded calendar page with a sunrise/day marker and a small countdown numeral.
- Avoid literal in-image text that needs exact OCR rendering; use simple iconographic shapes so small sizes remain legible.
- Target a clean, scalable, non-photorealistic 3D/illustration style suitable for app icon downscaling.

## Generated Asset
- Built-in image generation source:
  `/Users/liaohr/.codex/generated_images/019f27e3-2634-71a2-8507-a5338bfd818a/ig_02c2d43e4034360a016a47a7056ed88191879e69b010504a60.png`
- Workspace asset output:
  `Daymark/Assets.xcassets/AppIcon.appiconset/daymark-icon-16.png`
  `Daymark/Assets.xcassets/AppIcon.appiconset/daymark-icon-16@2x.png`
  `Daymark/Assets.xcassets/AppIcon.appiconset/daymark-icon-32.png`
  `Daymark/Assets.xcassets/AppIcon.appiconset/daymark-icon-32@2x.png`
  `Daymark/Assets.xcassets/AppIcon.appiconset/daymark-icon-128.png`
  `Daymark/Assets.xcassets/AppIcon.appiconset/daymark-icon-128@2x.png`
  `Daymark/Assets.xcassets/AppIcon.appiconset/daymark-icon-256.png`
  `Daymark/Assets.xcassets/AppIcon.appiconset/daymark-icon-256@2x.png`
  `Daymark/Assets.xcassets/AppIcon.appiconset/daymark-icon-512.png`
  `Daymark/Assets.xcassets/AppIcon.appiconset/daymark-icon-512@2x.png`
- Dimensions verified with `sips -g pixelWidth -g pixelHeight`: 16, 32, 64, 128, 256, 512, and 1024 px outputs match their AppIcon slots.
- `Daymark/Assets.xcassets/AppIcon.appiconset/Contents.json` validated with `python3 -m json.tool`.
- Xcode build verification:
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Daymark.xcodeproj -scheme Daymark -configuration Debug -destination 'platform=macOS' -derivedDataPath /tmp/DaymarkDerivedData build`
  Result: `** BUILD SUCCEEDED **`
- Asset compilation evidence:
  `/tmp/DaymarkDerivedData/Build/Products/Debug/Daymark.app/Contents/Resources/AppIcon.icns`
  File type: `Mac OS X icon`, size `122755 bytes`.

## 2026-07-03 Simplified Icon Revision
- User requested a simpler concept: one calendar plus one stopwatch.
- Built-in image generation source:
  `/Users/liaohr/.codex/generated_images/019f27e3-2634-71a2-8507-a5338bfd818a/ig_05f1695175feff49016a47a81425a481919581f8d0006336de.png`
- Replaced the existing `daymark-icon-*` PNG files in `Daymark/Assets.xcassets/AppIcon.appiconset/` using the same filenames, so `Contents.json` did not need another change.
- Dimensions re-verified with `sips -g pixelWidth -g pixelHeight`: all 10 PNG files still match their AppIcon slots.
- Xcode build verification after replacement:
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Daymark.xcodeproj -scheme Daymark -configuration Debug -destination 'platform=macOS' -derivedDataPath /tmp/DaymarkDerivedData build`
  Result: `** BUILD SUCCEEDED **`

## 2026-07-03 Blank Calendar Tick Revision
- User requested an even simpler concept: a centered calendar page, blank inside except for one tick.
- Built-in image generation source:
  `/Users/liaohr/.codex/generated_images/019f27e3-2634-71a2-8507-a5338bfd818a/ig_0d40929141cc4646016a47aab4493c819182903fd0f45d1e6a.png`
- Replaced the existing `daymark-icon-*` PNG files in `Daymark/Assets.xcassets/AppIcon.appiconset/` using the same filenames, so `Contents.json` did not need another change.
- Dimensions re-verified with `sips -g pixelWidth -g pixelHeight`: all 10 PNG files still match their AppIcon slots.
- Xcode build verification after replacement:
  `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Daymark.xcodeproj -scheme Daymark -configuration Debug -destination 'platform=macOS' -derivedDataPath /tmp/DaymarkDerivedData build`
  Result: `** BUILD SUCCEEDED **`
