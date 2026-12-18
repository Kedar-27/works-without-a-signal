import SwiftUI

struct TodayView: View {
    @State private var viewModel: TodayViewModel
    @State private var isLogging = false
    #if DEBUG
    @State private var isShowingDebug = false
    #endif

    private let container: AppContainer
    private var coordinator: SyncCoordinator { container.syncCoordinator }

    init(container: AppContainer) {
        self.container = container
        _viewModel = State(initialValue: container.makeTodayViewModel())
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if coordinator.isOnline {
                        OnlineStatusCard(title: "Online · \(viewModel.visitCountText)", detail: viewModel.summary)
                    } else {
                        OfflineBanner(unsentCount: viewModel.unsentCount)
                            .listRowBackground(Palette.offlineBanner)
                    }
                } header: {
                    Text(Date.now.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
                }

                if viewModel.olderUnsyncedCount > 0 {
                    Section {
                        Label(olderText, systemImage: "tray.full")
                            .font(.subheadline)
                            .foregroundStyle(Palette.bodyText)
                    }
                }

                Section("Visits") {
                    if viewModel.visits.isEmpty && viewModel.hasLoaded {
                        ContentUnavailableView(
                            "No visits yet today",
                            systemImage: "storefront",
                            description: Text("Log your first shop. It works with or without signal.")
                        )
                    }
                    ForEach(viewModel.visits) { visit in
                        VisitRow(visit: visit)
                    }
                }

                if let error = viewModel.loadError {
                    Section { Text(error).foregroundStyle(Palette.error) }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Palette.background)
            .navigationTitle("Today")
            .toolbar { syncButton }
            .refreshable { await coordinator.syncNow(userInitiated: true) }
            .safeAreaInset(edge: .bottom) {
                BottomActionBar {
                    Button {
                        isLogging = true
                    } label: {
                        Label("Log a visit", systemImage: "plus")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }
            }
            .sheet(isPresented: $isLogging) {
                LogVisitView(viewModel: container.makeLogVisitViewModel())
            }
            #if DEBUG
            .sheet(isPresented: $isShowingDebug) {
                DebugPanelView(model: container.debugPanel)
            }
            #endif
            .task(id: coordinator.revision) {
                await viewModel.load()
            }
        }
    }

    private var olderText: String {
        let count = viewModel.olderUnsyncedCount
        return count == 1
            ? "1 visit from an earlier day is still waiting to sync"
            : "\(count) visits from earlier days are still waiting to sync"
    }

    @ToolbarContentBuilder
    private var syncButton: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button("Sync now", systemImage: "arrow.triangle.2.circlepath") {
                    Task { await coordinator.syncNow(userInitiated: true) }
                }
                #if DEBUG
                Button("Debug panel", systemImage: "ladybug") { isShowingDebug = true }
                #endif
            } label: {
                if coordinator.isSyncing {
                    ProgressView()
                } else {
                    Image(systemName: "arrow.triangle.2.circlepath")
                }
            } primaryAction: {
                Task { await coordinator.syncNow(userInitiated: true) }
            }
            .accessibilityLabel("Sync now")
            .accessibilityHint("Touch and hold for more options")
        }
    }
}

private struct OnlineStatusCard: View {
    let title: String
    let detail: String

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Palette.online)
                .frame(width: 10, height: 10)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.primaryText)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

private struct OfflineBanner: View {
    let unsentCount: Int

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "wifi.slash")
                .font(.title3)
                .foregroundStyle(.white)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("No signal")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(Palette.offlineBannerDetail)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private var detail: String {
        switch unsentCount {
        case 0: "Visits you log are saved on this phone and sync when you’re back online."
        case 1: "1 visit saved on this phone. It’ll sync when you’re back online."
        default: "\(unsentCount) visits saved on this phone. They’ll sync when you’re back online."
        }
    }
}
