import SwiftUI
import Observation

// Debug builds only: none of this ships in a Release build.
#if DEBUG

/// Test-only controls for the fake server and the network, so every sync
/// state can be seen without turning off the Mac's Wi-Fi.
@MainActor
@Observable
final class DebugPanelModel {
    var forceOffline = false {
        didSet { connectivity.setForcedOffline(forceOffline) }
    }
    var failureRate: Double {
        didSet { pushSettings() }
    }
    var latencySeconds: Double {
        didSet { pushSettings() }
    }

    @ObservationIgnored private let connectivity: ConnectivityService
    @ObservationIgnored private let api: StubVisitAPI
    @ObservationIgnored let syncNow: @MainActor () async -> Void

    init(connectivity: ConnectivityService, api: StubVisitAPI, syncNow: @escaping @MainActor () async -> Void) {
        let defaults = StubVisitAPI.Settings()
        self.connectivity = connectivity
        self.api = api
        self.syncNow = syncNow
        failureRate = defaults.failureRate
        latencySeconds = Double(defaults.latency.components.seconds) + Double(defaults.latency.components.attoseconds) / 1e18
    }

    private func pushSettings() {
        let settings = StubVisitAPI.Settings(failureRate: failureRate, latency: .milliseconds(Int(latencySeconds * 1000)))
        Task { [api] in await api.update(settings) }
    }
}

struct DebugPanelView: View {
    @Bindable var model: DebugPanelModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Pretend offline", isOn: $model.forceOffline)
                } footer: {
                    Text("Acts as if the phone has no signal.")
                }

                Section("Random failures") {
                    Picker("Random failures", selection: $model.failureRate) {
                        Text("0%").tag(0.0)
                        Text("30%").tag(0.3)
                        Text("100%").tag(1.0)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }

                Section("Server delay") {
                    Picker("Server delay", selection: $model.latencySeconds) {
                        Text("0.3 s").tag(0.3)
                        Text("1.2 s").tag(1.2)
                        Text("3 s").tag(3.0)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }

                Section {
                    Button("Sync now") {
                        Task { await model.syncNow() }
                    }
                }
            }
            .navigationTitle("Debug panel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#endif
