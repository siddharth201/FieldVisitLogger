import SwiftUI

struct LogVisitView: View {
    @Bindable var viewModel: VisitsViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var shopName = ""
    @State private var outcome: VisitOutcome = .orderPlaced
    @State private var note = ""
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            Form {
                if let errorMessage = viewModel.errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.circle.fill")
                            .foregroundStyle(.red)
                    }
                }

                Section("Visit Details") {
                    TextField("Shop name", text: $shopName)
                        .textInputAutocapitalization(.words)

                    Picker("Outcome", selection: $outcome) {
                        ForEach(VisitOutcome.allCases, id: \.self) { outcome in
                            Text(outcome.title).tag(outcome)
                        }
                    }
                }

                Section("Note") {
                    TextEditor(text: $note)
                        .frame(minHeight: 120)
                }

                Section {
                    Button {
                        Task {
                            isSaving = true
                            let didSave = await viewModel.addVisit(
                                shopName: shopName,
                                outcome: outcome,
                                note: note
                            )
                            isSaving = false

                            if didSave {
                                dismiss()
                            }
                        }
                    } label: {
                        HStack {
                            Spacer()
                            if isSaving {
                                ProgressView()
                            } else {
                                Text("Save Visit")
                            }
                            Spacer()
                        }
                    }
                    .disabled(isSaving)
                }
            }
            .navigationTitle("Log a Visit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .interactiveDismissDisabled(isSaving)
        }
    }
}
