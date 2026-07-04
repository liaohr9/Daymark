# Daymark

Daymark is a macOS countdown and day-counting app with desktop widgets. Create an event, choose its target date, and Daymark shows either how many days remain or how many days have passed. The main app manages events and settings; the WidgetKit extension displays selected events on the macOS desktop and in Notification Center.

## Features

- Event management with create, edit, archive, trash, restore, and permanent delete flows.
- Countdown and elapsed-day display for future, past, and same-day events.
- Configurable day-count convention, including whether the first day counts.
- Display styles for days, weeks, months, years, and mixed year/month/day formats.
- Configurable SF Symbol icons per event.
- Default-event support for widgets and sidebar highlighting.
- WidgetKit support for small, medium, and large widgets.
- Large widget layout that can show multiple events at once.
- Local notifications with daily, weekly, yearly, and target-date reminder options.
- Settings for new-event defaults and developer-only one-minute notification testing.

## Project Structure

```text
Daymark.xcodeproj/          Xcode project
Daymark/                    macOS SwiftUI app views and app-level services
DaymarkShared/              shared models, date math, widget snapshots, timeline helpers
DaymarkWidget/              WidgetKit extension and App Intent event selection
DaymarkTests/               XCTest unit tests for date math, notifications, widgets, routing
DaymarkUITests/             macOS UI test target
```

## Requirements

- macOS with WidgetKit desktop widgets.
- Xcode 26.5 SDK or newer matching the project deployment target.
- Swift 5 as configured by the Xcode project.

The default build uses ad-hoc signing and a local widget snapshot path under `~/Library/Application Support/Daymark/WidgetSnapshot/`, so it does not require a paid signing profile.

## Build

Debug build:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
xcodebuild -project Daymark.xcodeproj \
  -scheme Daymark \
  -configuration Debug \
  -destination 'platform=macOS' \
  -derivedDataPath /tmp/DaymarkDerivedData \
  build
```

Optimized Release build:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
xcodebuild -project Daymark.xcodeproj \
  -scheme Daymark \
  -configuration Release \
  -destination 'platform=macOS' \
  -derivedDataPath /tmp/DaymarkReleaseDerivedData \
  SWIFT_OPTIMIZATION_LEVEL=-O \
  SWIFT_COMPILATION_MODE=wholemodule \
  GCC_OPTIMIZATION_LEVEL=3 \
  build
```

The Release app is produced at:

```text
/tmp/DaymarkReleaseDerivedData/Build/Products/Release/Daymark.app
```

## Test

Run unit tests only:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
xcodebuild -project Daymark.xcodeproj \
  -scheme Daymark \
  -configuration Debug \
  -destination 'platform=macOS' \
  -derivedDataPath /tmp/DaymarkDerivedData \
  test -only-testing:DaymarkTests
```

UI tests are kept in `DaymarkUITests/`; avoid running them in unattended automation because macOS UI automation can require user permissions.

## Widget Notes

Daymark writes a compact JSON snapshot whenever events change, then asks WidgetKit to reload timelines. Widgets read this snapshot instead of opening SwiftData directly. This keeps widget rendering simple and avoids making the extension responsible for migrations.

For public distribution with Developer ID or the Mac App Store, replace the local fallback snapshot entitlement strategy with a properly signed App Group and compile with `USE_APP_GROUP_WIDGET_SNAPSHOT`.

## Release 1.0.0

The first public release is tagged as `v1.0.0`. It includes the macOS app, the WidgetKit extension, multi-event large widgets, local notifications, settings defaults, archive/trash flows, and the refactored SwiftUI view structure.
