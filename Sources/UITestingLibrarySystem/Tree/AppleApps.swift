#if os(iOS)
import EventKit
import Photos
import UITestingLibrary
import XCTest

extension SystemSession {
    /// Opens Apple's Photos on its library, which holds `samples` and nothing else. It runs on a
    /// simulator in English only, since it empties the library first:
    ///
    /// ```swift
    /// let photos = try await SystemSession.photos([SamplePhoto(ferry, taken: june)])
    /// defer { photos.close() }
    /// try await photos.moment("library")
    /// ```
    public static func photos(
        _ samples: [SamplePhoto], timeout: TimeInterval = 20,
        file: StaticString = #filePath, line: UInt = #line
    ) async throws -> SystemSession {
        let photos = SystemSession(bundleIdentifier: "com.apple.mobileslideshow", timeout: timeout)
        let location = SourceLocation(file: file, line: line)
        try photos.needsSimulator(location)
        try await photos.step("Load the sample photos", location) {
            let access = try await photos.answers("Allow Full Access", location) {
                await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            }
            guard access == .authorized else {
                throw photos.failure("The test may not use Photos", location)
            }
            if PHAsset.fetchAssets(with: nil).firstObject != nil {
                try await photos.answers("Delete", location) {
                    try await PHPhotoLibrary.shared().performChanges {
                        PHAssetChangeRequest.deleteAssets(PHAsset.fetchAssets(with: nil))
                    }
                }
            }
            try await PHPhotoLibrary.shared().performChanges {
                for sample in samples {
                    let photo = PHAssetCreationRequest.forAsset()
                    photo.addResource(with: .photo, fileURL: sample.file, options: nil)
                    if let taken = sample.taken { photo.creationDate = taken }
                }
            }
        }
        try await photos.opens("Photos", showing: .button("Select"), location)
        return photos
    }

    /// Opens Apple's Reminders on its lists, which are `samples` and no others. It runs on a
    /// simulator in English only, since it removes every other list first:
    ///
    /// ```swift
    /// let reminders = try await SystemSession.reminders([SampleList("Trip", ["Tent", "Map"])])
    /// defer { reminders.close() }
    /// try await reminders.step("Open the trip") { try reminders.taps(.text("Trip")) }
    /// try await reminders.moment("trip")
    /// ```
    public static func reminders(
        _ samples: [SampleList], timeout: TimeInterval = 20,
        file: StaticString = #filePath, line: UInt = #line
    ) async throws -> SystemSession {
        let reminders = SystemSession(bundleIdentifier: "com.apple.reminders", timeout: timeout)
        let location = SourceLocation(file: file, line: line)
        try reminders.needsSimulator(location)
        try await reminders.step("Load the sample lists", location) {
            let isAllowed = try await reminders.answers("Allow", location) {
                try await EKEventStore().requestFullAccessToReminders()
            }
            guard isAllowed else {
                throw reminders.failure("The test may not use Reminders", location)
            }
            try reminders.loads(samples, location)
        }
        try await reminders.opens("Reminders", showing: .button("Add List"), location)
        return reminders
    }

    private func loads(_ samples: [SampleList], _ location: SourceLocation) throws {
        let store = EKEventStore()
        let old = store.calendars(for: .reminder)
        let source =
            old.first?.source ?? store.defaultCalendarForNewReminders()?.source
            ?? store.sources.first { $0.sourceType == .local }
        guard let source else { throw failure("Reminders has no account to hold a list", location) }
        for sample in samples {
            let list = EKCalendar(for: .reminder, eventStore: store)
            (list.title, list.source) = (sample.name, source)
            try store.saveCalendar(list, commit: true)
            for title in sample.reminders {
                let reminder = EKReminder(eventStore: store)
                (reminder.title, reminder.calendar) = (title, list)
                try store.save(reminder, commit: true)
            }
        }
        for list in old { try store.removeCalendar(list, commit: true) }
    }

    /// Opens Apple's app until it asks a new person nothing more, so it starts at its first page,
    /// where `home` shows.
    private func opens(
        _ name: String, showing home: Query, _ location: SourceLocation
    ) async throws {
        try await step("Open \(name)", location) {
            for _ in 1...Self.openings {
                launch()
                let hasAnswered = try await answersAll(until: home, location)
                story = Story()
                if !hasAnswered { return }
            }
            throw failure("Still asked after \(Self.openings) openings", location)
        }
    }

    /// Answers each question of the system and the app, none with access, until no more come.
    /// Returns whether there was any, and waits for `home` if there was none.
    private func answersAll(until home: Query, _ location: SourceLocation) async throws -> Bool {
        var hasAnswered = false
        var since = ContinuousClock.now
        func answers(_ isTapped: Bool) -> Bool {
            if isTapped { (hasAnswered, since) = (true, .now) }
            return isTapped
        }
        let isReady = await Wait(deadline: .seconds(timeout) + Self.quiet).until {
            // The system asks a moment after a page shows, and XCTest would allow a question that
            // came up as it taps the app.
            if answers(Self.springboard.tapsShown("Don’t Allow")) { return false }
            guard ContinuousClock.now - since >= Self.quiet else { return false }
            if answers(["Continue", "Not Now", "Close"].contains(where: tapsShown)) {
                return false
            }
            return hasAnswered || shows(home)
        }
        guard isReady else { throw failure("Expected to see \(home)", location) }
        return hasAnswered
    }

    /// Runs `work`, which makes the system ask the person, and taps `label` once it shows.
    private func answers<Result: Sendable>(
        _ label: String, _ location: SourceLocation,
        while work: @escaping @Sendable () async throws -> Result
    ) async throws -> Result {
        var result: Swift.Result<Result, any Error>?
        let asking = Task {
            do { result = .success(try await work()) } catch { result = .failure(error) }
        }
        defer { asking.cancel() }
        _ = await Wait(deadline: .seconds(timeout)).until {
            if result == nil { _ = Self.springboard.tapsShown(label) }
            return result != nil
        }
        guard let result else {
            let asked = Self.springboard.application.alerts.descendants(matching: .any)
                .allElementsBoundByIndex.map(\.label).filter { !$0.isEmpty }
            throw failure("Expected to answer \"\(label)\"; the system shows \(asked)", location)
        }
        return try result.get()
    }

    /// How long the system must ask nothing before the app is tapped or is ready.
    private static let quiet = Duration.seconds(2)
    /// How many times an app may be opened before it asks nothing.
    private static let openings = 4
    private static let springboard = SystemSession(bundleIdentifier: "com.apple.springboard")

    private func tapsShown(_ label: String) -> Bool {
        guard shows(.button(label)) else { return false }
        candidates(for: .button(label)).firstMatch.tap()
        return true
    }

    private func shows(_ query: Query) -> Bool {
        let first = candidates(for: query).firstMatch
        return first.exists && first.isHittable
    }

    private func needsSimulator(_ location: SourceLocation) throws {
        #if !targetEnvironment(simulator)
        throw Failure(
            "Samples replace what Apple's app holds, so they load on a simulator only",
            report: ScreenReport(onScreen: [], offScreen: []), location: location)
        #endif
    }
}
#endif
