import SwiftUI

struct LogVisitView: View {
    @State var viewModel: LogVisitViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: Field?

    private enum Field { case shop, note }

    var body: some View {
        NavigationStack {
            Form {
                Section("Shop name") {
                    TextField("e.g. Sharma General Store", text: $viewModel.shopName)
                        .textInputAutocapitalization(.words)
                        .submitLabel(.next)
                        .focused($focusedField, equals: .shop)
                        .onSubmit { focusedField = .note }
                }

                Section("Outcome") {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                        ForEach(VisitOutcome.allCases, id: \.self) { outcome in
                            OutcomeOption(outcome: outcome, isSelected: viewModel.outcome == outcome) {
                                viewModel.outcome = outcome
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }

                Section {
                    TextField("Optional", text: $viewModel.note, axis: .vertical)
                        .lineLimit(3...6)
                        .focused($focusedField, equals: .note)
                } header: {
                    Text("Note")
                } footer: {
                    Label("Saved on this phone the moment you tap Save. It syncs by itself when there’s signal.", systemImage: "iphone")
                        .font(.footnote)
                        .foregroundStyle(Palette.bodyText)
                }

                if let error = viewModel.errorMessage {
                    Section {
                        Text(error).foregroundStyle(Palette.error)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.background)
            .navigationTitle("New visit")
            .navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                // While typing, the keyboard pushes the bottom bar up over the
                // form, so Save moves to the navigation bar instead.
                if isEditing {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save", action: save)
                            .fontWeight(.semibold)
                            .disabled(!viewModel.canSave)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !isEditing {
                    BottomActionBar {
                        Button("Save visit", action: save)
                            .buttonStyle(PrimaryButtonStyle())
                            .disabled(!viewModel.canSave)
                    }
                }
            }
            .onAppear { focusedField = .shop }
        }
    }

    private var isEditing: Bool { focusedField != nil }

    private func save() {
        Task {
            if await viewModel.save() { dismiss() }
        }
    }
}

private struct OutcomeOption: View {
    let outcome: VisitOutcome
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Circle()
                    .strokeBorder(isSelected ? Palette.accent : Palette.unselectedRing, lineWidth: isSelected ? 5 : 1.5)
                    .frame(width: 18, height: 18)
                Text(outcome.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isSelected ? Palette.selectedText : Palette.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 56)
            .background(isSelected ? Palette.selectedFill : Palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isSelected ? Palette.accent : .clear, lineWidth: 2)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
