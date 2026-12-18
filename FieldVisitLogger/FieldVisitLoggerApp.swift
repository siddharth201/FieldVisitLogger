//
//  FieldVisitLoggerApp.swift
//  FieldVisitLogger
//
//  Created by Siddharth on 18/12/26.
//

import SwiftUI

@main
struct FieldVisitLoggerApp: App {
    @State private var viewModel: VisitsViewModel?
    @State private var startupError: String?

    init() {
        do {
            let repository = try JSONVisitRepository()
            let syncService = FakeSyncService()
            let viewModel = VisitsViewModel(repository: repository, syncService: syncService)
            _viewModel = State(initialValue: viewModel)
            _startupError = State(initialValue: nil)
        } catch {
            _viewModel = State(initialValue: nil)
            _startupError = State(initialValue: error.localizedDescription)
        }
    }

    var body: some Scene {
        WindowGroup {
            if let viewModel {
                TodayVisitsView(viewModel: viewModel)
            } else {
                NavigationStack {
                    ContentUnavailableView(
                        "Unable to Open Visits",
                        systemImage: "externaldrive.badge.exclamationmark",
                        description: Text(startupError ?? "Visit storage could not be initialized.")
                    )
                }
            }
        }
    }
}
