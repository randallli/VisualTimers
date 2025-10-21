# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

VisualTimers is a SwiftUI-based iOS/macOS application for visual timer functionality. The project uses Xcode as the primary development environment.

## Build & Development Commands

### Building and Running
- **Open in Xcode**: `open VisualTimers.xcodeproj`
- **Build from command line**: `xcodebuild -scheme VisualTimers -configuration Debug build`
- **Build for specific SDK**: `xcodebuild -scheme VisualTimers -sdk iphoneos build` (iOS) or `xcodebuild -scheme VisualTimers -sdk macosx build` (macOS)

### Testing
- **Run all tests**: `xcodebuild test -scheme VisualTimers -destination 'platform=iOS Simulator,name=iPhone 15'`
- **Run unit tests only**: `xcodebuild test -scheme VisualTimers -only-testing:VisualTimersTests -destination 'platform=iOS Simulator,name=iPhone 15'`
- **Run UI tests only**: `xcodebuild test -scheme VisualTimers -only-testing:VisualTimersUITests -destination 'platform=iOS Simulator,name=iPhone 15'`
- **Run specific test**: `xcodebuild test -scheme VisualTimers -only-testing:VisualTimersTests/VisualTimersTests/testName -destination 'platform=iOS Simulator,name=iPhone 15'`

Note: Adjust the destination device name as needed for available simulators.

## Code Architecture

### App Structure
- **VisualTimersApp.swift**: Main app entry point using the `@main` attribute and SwiftUI `App` protocol
- **ContentView.swift**: Root view of the application, currently contains placeholder UI

### Testing Structure
- **VisualTimersTests/**: Unit tests using the Swift Testing framework (`import Testing`)
  - Uses `@Test` macro for test definitions
  - Uses `#expect(...)` for assertions
  - Imports the main module with `@testable import VisualTimers`

- **VisualTimersUITests/**: UI tests using XCTest framework
  - Uses traditional XCTest classes and methods
  - Tests launch performance and UI interactions
  - `VisualTimersUITestsLaunchTests.swift`: Dedicated launch screenshot tests

### Key Framework Differences
The project uses two different testing frameworks:
- **Unit tests**: Swift Testing (modern, macro-based approach with `@Test` and `#expect`)
- **UI tests**: XCTest (traditional approach with `XCTestCase` subclasses)

When writing new tests, follow the existing pattern for each test target.
