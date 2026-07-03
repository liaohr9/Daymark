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
