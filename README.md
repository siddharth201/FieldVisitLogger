# FieldVisitLogger

## 1. Project Overview

FieldVisitLogger is a small iOS app for field agents who visit shops and need to record each visit on their phone. It is offline-first: a visit is written to local storage before synchronization is attempted, so the record remains available even when there is no connection.

## 2. Features

- **Today's Visits:** Lists visits from the current calendar day, including shop, outcome, visit time, and sync status.
- **Log a Visit:** Records a shop name, outcome, and optional note.
- **Local JSON persistence:** Stores Codable visit records in a JSON file in the app's Application Support directory.
- **Synchronization status:** Persists `pending`, `synced`, or `failed`; displays a temporary syncing indicator while an attempt is in progress.
- **Manual retry:** Offers Retry for pending or failed visits that are not currently syncing.
- **Persistence across restarts:** Visits are loaded from the local JSON file when the app starts again.

The current app configuration uses a fake sync service that succeeds by default. There is no real backend connection.

## 3. Technology Stack

- Swift 5.0 language mode
- SwiftUI
- Swift Concurrency (async/await and actors)
- `Codable` for visit serialization
- XCTest for unit and UI test targets

## 4. Architecture

The app uses **MVVM**. `VisitsViewModel` is an `@MainActor`, `@Observable` model that supplies view state and coordinates user actions. `TodayVisitsView` and `LogVisitView` render that shared state and call its methods.

The **Repository pattern** isolates visit storage behind `VisitRepository`. `JSONVisitRepository` is an actor that reads and writes the JSON file, filters visits by day, and updates sync status. Its writes are atomic.

The app entry point, `FieldVisitLoggerApp`, uses **constructor-based dependency injection** to create one repository and one sync service, then injects them into a shared view model passed to the main screen and its sheet.

`SyncService` defines the synchronization boundary. `FakeSyncService` is an actor that simulates latency and can consume configured success or failure responses. The production app currently constructs it with its default behavior, which is success; no network requests are made.

## 5. Project Structure

```text
FieldVisitLogger/
  Assets.xcassets/
    AccentColor.colorset/Contents.json
    AppIcon.appiconset/Contents.json
    Contents.json
  ContentView.swift
  Data/
    JSONVisitRepository.swift
    VisitRepository.swift
  FieldVisitLoggerApp.swift
  Models/
    SyncStatus.swift
    Visit.swift
    VisitOutcome.swift
  Services/
    FakeSyncService.swift
    SyncService.swift
  ViewModels/
    VisitsViewModel.swift
  Views/
    LogVisitView.swift
    TodayVisitsView.swift
FieldVisitLoggerTests/
  FieldVisitLoggerTests.swift
  JSONVisitRepositoryTests.swift
  VisitsViewModelTests.swift
FieldVisitLoggerUITests/
  FieldVisitLoggerUITests.swift
  FieldVisitLoggerUITestsLaunchTests.swift
FieldVisitLogger.xcodeproj/
  project.pbxproj
  project.xcworkspace/contents.xcworkspacedata
```

`ContentView.swift` is the starter view; the app entry point currently presents `TodayVisitsView`.

Xcode also maintains user-specific workspace and scheme state under `xcuserdata/`.

## 6. Data Flow

When an agent saves a visit, the view model trims and validates the shop name, creates a pending visit, and saves it through the repository. Only after the local save succeeds does it refresh today's list and start synchronization.

On synchronization success, the repository stores the visit as `synced`. On failure, the visit remains saved and its status is stored as `failed`; the view model reports the error. The agent can tap Retry for a pending or failed visit. The in-progress syncing state is held in the view model and is not persisted.

## 7. Setup and Execution

The app, unit test, and UI test targets all set their iOS deployment target to **iOS 17.6**. The project-level default is iOS 26.2, which these three targets override. All targets use Swift 5.0 language mode. The project metadata records Xcode 26.2 as the last upgrade version; it does not specify a minimum Xcode version. The current project was built and tested with Xcode 26.2.

Clone using the repository's hosting URL, replacing the placeholder with the actual URL, then open the project from its checkout directory:

```sh
git clone <repository-url>
cd <checkout-directory>
open FieldVisitLogger.xcodeproj
```

In Xcode, select the `FieldVisitLogger` scheme and an iOS Simulator destination, then run with **Product > Run** (Cmd+R). The simulator runtime must be installed in Xcode.

## 8. Running Tests

Select the `FieldVisitLogger` scheme and a simulator, then press **Cmd+U** to run the enabled tests in the scheme. The scheme includes unit and UI test targets; use the Test navigator to select only `FieldVisitLoggerTests` when you want just the unit tests.

Implemented unit tests:

- `JSONVisitRepositoryTests.testSavePersistsVisitAcrossRepositoryInstances` writes to a unique temporary directory, opens the same JSON file through a second repository, and checks the saved visit's properties.
- `VisitsViewModelTests.testFailedSynchronizationCanBeRetriedSuccessfully` uses an in-memory repository and the fake service's failure-then-success response sequence to verify the status transition from failed to synced.

The original unit target also has an empty example test and an empty performance measurement. UI tests launch the app, measure launch time, and attach a launch screenshot; they do not assert visit behavior.

## 9. Design Decisions and Limitations

JSON with `Codable` keeps local persistence lightweight and makes visit records easy to serialize without adding a database dependency. This is suitable for the assignment's small data set; it does not provide database queries or a migration framework.

Background synchronization and automatic network monitoring are excluded to keep the app simple. Retries are initiated manually. Synchronization currently uses `FakeSyncService`, not a real backend, and the app's default fake response succeeds.

## 10. Future Improvements

- Integrate a real API through `SyncService`.
- Add automatic retry and background synchronization.
- Add network availability monitoring.
- Add optional shop-front photo capture.
- Expand tests for persistence errors, concurrency, and user-interface behavior.

## 11. Author

Siddharth
