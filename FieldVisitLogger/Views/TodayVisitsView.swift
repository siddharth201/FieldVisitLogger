import SwiftUI

struct TodayVisitsView: View {
    @Bindable var viewModel: VisitsViewModel
    @State private var isShowingLogVisit = false

    var body: some View {
        NavigationStack {
            List {
                if let errorMessage = viewModel.errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.circle.fill")
                            .foregroundStyle(.red)
                    }
                }

                if viewModel.visits.isEmpty {
                    if viewModel.isLoading {
                        ProgressView("Loading visits…")
                    } else {
                        ContentUnavailableView(
                            "No Visits Today",
                            systemImage: "clipboard",
                            description: Text("Add a visit when you stop at a shop.")
                        )
                    }
                } else {
                    ForEach(viewModel.visits) { visit in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(visit.shopName)
                                .font(.headline)

                            HStack {
                                Text(visit.outcome.title)
                                Text("·")
                                Text(visit.visitedAt, format: .dateTime.hour().minute())

                                Spacer()

                                if viewModel.syncingVisitIDs.contains(visit.id) {
                                    HStack(spacing: 5) {
                                        ProgressView()
                                            .controlSize(.small)
                                        Text("Syncing")
                                    }
                                    .foregroundStyle(.secondary)
                                } else {
                                    Text(statusTitle(for: visit.syncStatus))
                                        .foregroundStyle(statusColor(for: visit.syncStatus))

                                    if visit.syncStatus == .pending || visit.syncStatus == .failed {
                                        Button("Retry") {
                                            Task { await viewModel.retrySync(visit) }
                                        }
                                        .buttonStyle(.borderless)
                                    }
                                }
                            }
                            .font(.subheadline)
                        }
                        .padding(.vertical, 3)
                    }
                }
            }
            .navigationTitle("Today's Visits")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isShowingLogVisit = true
                    } label: {
                        Label("Add Visit", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $isShowingLogVisit) {
                LogVisitView(viewModel: viewModel)
            }
            .task {
                await viewModel.loadVisits()
            }
        }
    }

    private func statusTitle(for status: SyncStatus) -> String {
        switch status {
        case .pending:
            return "Pending"
        case .synced:
            return "Synced"
        case .failed:
            return "Failed"
        }
    }

    private func statusColor(for status: SyncStatus) -> Color {
        switch status {
        case .pending:
            return .secondary
        case .synced:
            return .green
        case .failed:
            return .red
        }
    }
}
