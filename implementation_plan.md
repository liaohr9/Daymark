# Daymark macOS Countdown Widget Implementation Plan

## Conclusion

This app is feasible with Apple-supported APIs. The recommended route is a normal macOS SwiftUI app for event management plus a WidgetKit widget extension for desktop and Notification Center display. The current repository is already a macOS SwiftUI + SwiftData app, so the implementation is an evolution of the existing project rather than a rewrite.

## Supported Apple APIs

- **SwiftUI**: main macOS app UI, settings window, sidebars, forms, toolbars, previews.
- **SwiftData**: local persistence for countdown events and display preferences.
- **WidgetKit**: desktop and Notification Center widgets. Apple documents native Mac app widgets on the desktop and in Notification Center.
- **App Intents**: configurable widget options, such as selecting which event a widget instance displays.
- **App Groups**: shared storage between the app target and widget extension.
- **WidgetCenter**: request widget timeline reloads after event data changes.

## Key System Constraints

- The app cannot silently place or pin a widget on the desktop for the user. The user adds the widget through macOS widget controls.
- WidgetKit updates are timeline-based and system-managed. A day-level countdown is a good fit; a second-by-second live timer is not.
- Widget UI should be compact and mostly read-only. Event creation and detailed editing should stay in the main app.
- Shared data needs explicit App Group setup because the widget extension runs separately from the main app.

## Recommended Architecture

### Data Model

Replace the starter `Item` model with:

- `CountdownEvent`
  - `id: UUID`
  - `title: String`
  - `targetDate: Date`
  - `calendarMode: startOfDay | exactTime`
  - `accentName: String`
  - `symbolName: String`
  - `isArchived: Bool`
  - `createdAt: Date`
  - `updatedAt: Date`

- `DisplaySettings`
  - default selected event
  - preferred widget family/layout
  - day-count wording style
  - whether today counts as day 0 or day 1

### Countdown Logic

Create a shared pure Swift helper:

- `CountdownCalculator.status(for:eventDate:now:calendar:)`
- Output:
  - `.future(daysRemaining: Int)`
  - `.past(daysElapsed: Int)`
  - `.today`

Use `Calendar` date components for day counts instead of raw seconds divided by 86400, because daylight-saving changes and local calendar boundaries matter.

### Main App

Use a native macOS layout:

- `NavigationSplitView`
  - sidebar: event list, archived filter, settings entry
  - detail: event editor and live preview
- toolbar:
  - add event
  - duplicate
  - archive/delete
- `Settings` scene:
  - default display style
  - date counting mode
  - widget refresh/help text

### Widget Extension

Add a Widget Extension target named `DaymarkWidget`.

Start with:

- `systemSmall`: one featured event, big day number.
- `systemMedium`: title, date, status phrase, optional accent.
- `systemLarge`: multiple upcoming/recent events after MVP.

Use `AppIntentConfiguration` when widget-specific event selection is needed. The intent should expose events as selectable entities from shared storage.

### Shared Data Strategy

Use the low-risk path first:

1. Keep SwiftData as the app's source of truth.
2. After every event save/delete, write a compact widget snapshot JSON to the App Group container.
3. Widget reads only the snapshot.
4. Call `WidgetCenter.shared.reloadAllTimelines()`.

This avoids making the widget extension responsible for SwiftData migrations. Direct SwiftData-in-App-Group sharing can be considered later if the snapshot becomes limiting.

## Difficulty Assessment

- **MVP difficulty: Medium.** Main app CRUD, date math, and one widget are straightforward, but Xcode target/capability setup and App Group sharing need careful verification.
- **Widget configuration: Medium to Medium-High.** App Intents and dynamic event selection add moving parts.
- **Polished product: Medium-High.** Good macOS UX, multiple widget sizes, empty states, accessibility, and settings take iteration.
- **iCloud sync / cross-device: High.** Defer until the local version is stable.

## Iterative Execution Plan

### Phase 0: Baseline

- Keep command-line build green.
- Preserve the verified build command in `AGENTS.md`.
- Add a project-local run script only if repeated manual launching becomes painful.

### Phase 1: Core Data and Logic

- Replace `Item` with `CountdownEvent`.
- Add `CountdownCalculator`.
- Add unit tests for future, past, today, leap day, and daylight-saving-adjacent dates.
- Verify with `xcodebuild ... test`.

### Phase 2: Main Management UI

- Build a `NavigationSplitView` event manager.
- Add create/edit/delete/archive flows.
- Add a detail preview that uses the same calculator as the widget.
- Add basic settings with `@AppStorage` or SwiftData-backed settings.

### Phase 3: Widget MVP

- Add `DaymarkWidget` target.
- Add App Group entitlement to app and widget.
- Write widget snapshot JSON from the main app.
- Render `systemSmall` and `systemMedium`.
- Reload timelines after event changes.
- Verify build/test from command line.

### Phase 4: Configurable Widget

- Add App Intent event selection.
- Let each widget instance choose an event.
- Add placeholder, snapshot, and empty-state views.
- Test behavior when the selected event is deleted or archived.

### Phase 5: Polish

- Add `systemLarge` multi-event widget.
- Add visual themes using semantic colors and SF Symbols.
- Add accessibility labels and dynamic type checks.
- Add onboarding/help text explaining how to add the widget to the Mac desktop.

### Phase 6: Optional Later Work

- Menu bar quick access.
- iCloud sync.
- Import from Calendar/Reminders.
- Notifications for event day.
- App Store packaging and sandbox review.

## Verification After Each Phase

Run:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Daymark.xcodeproj -scheme Daymark -configuration Debug -destination 'platform=macOS' -derivedDataPath /tmp/DaymarkDerivedData test
```

For widget phases, also inspect the built products under `/tmp/DaymarkDerivedData/Build/Products/Debug` and verify the widget appears in the macOS widget gallery after installing/running the app.

## Sources

- Apple macOS developer page: https://developer.apple.com/macos/
- Apple WidgetKit documentation: https://developer.apple.com/documentation/widgetkit
- Apple WidgetKit update documentation: https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date
- Apple configurable widget documentation: https://developer.apple.com/documentation/widgetkit/making-a-configurable-widget
- Apple App Groups entitlement documentation: https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.application-groups
- Apple SwiftData `ModelConfiguration` app group support: https://developer.apple.com/documentation/swiftdata/modelconfiguration/groupappcontaineridentifier
