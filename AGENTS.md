# Repository Guidelines

## Project Structure & Module Organization

Daymark is a small macOS SwiftUI app backed by SwiftData. The Xcode project lives at `Daymark.xcodeproj`. App source is in `Daymark/`: `DaymarkApp.swift` configures the shared `ModelContainer`, `ContentView.swift` contains the primary SwiftUI list/detail UI, and `Item.swift` defines the SwiftData model. App icons, accent colors, and other bundled assets belong in `Daymark/Assets.xcassets`.

Tests are split by target. Use `DaymarkTests/` for XCTest unit and model tests, and `DaymarkUITests/` for launch and UI automation tests.

## Build, Test, and Development Commands

- `open Daymark.xcodeproj`: open the project in Xcode for local runs and previews.
- `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Daymark.xcodeproj -list`: list targets, configurations, and the `Daymark` scheme.
- `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Daymark.xcodeproj -scheme Daymark -configuration Debug -destination 'platform=macOS' -derivedDataPath /tmp/DaymarkDerivedData build`: build the app target and print compile steps such as `SwiftDriverJobDiscovery`, `CompileAssetCatalogVariant`, `Ld`, and `CodeSign`.
- `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Daymark.xcodeproj -scheme Daymark -configuration Debug -destination 'platform=macOS' -derivedDataPath /tmp/DaymarkDerivedData test`: build and run XCTest plus macOS UI tests.

Use `platform=macOS`; this scheme does not currently expose an iOS Simulator destination. To save the full build log, append `2>&1 | tee /tmp/daymark-xcodebuild.log`. If full Xcode is selected globally, the `DEVELOPER_DIR=...` prefix can be omitted.

## Coding Style & Naming Conventions

Use Swift 5 conventions with four-space indentation. Name types in `UpperCamelCase` (`ContentView`, `Item`) and properties, methods, and local variables in `lowerCamelCase` (`modelContext`, `deleteItems`). Keep SwiftUI views focused; extract private helper methods or subviews when a view starts mixing layout, persistence, and formatting logic. Keep SwiftData `@Model` types in the app target and give them explicit initializers.

## Testing Guidelines

Use XCTest. Name test files after the target or type under test, and name methods with the `test...` prefix. Prefer deterministic unit tests in `DaymarkTests/` for SwiftData models and persistence behavior. Use in-memory model containers for SwiftData tests and previews when possible. Keep UI tests in `DaymarkUITests/`, mark UI test methods `@MainActor`, and launch a fresh `XCUIApplication()` per test.

## Commit & Pull Request Guidelines

The current history contains a single `Initial Commit`, so no detailed convention is established yet. Use short, imperative commit subjects such as `Add item deletion test` or `Update SwiftData model`. Pull requests should include a concise description, test results, linked issues if any, and screenshots or screen recordings for visible UI changes.
