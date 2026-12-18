import Foundation
import Network

/// Watches the network with `NWPathMonitor`. A debug switch can force it
/// offline so the no-signal flow can be tried without turning off Wi-Fi.
final class ConnectivityService: ConnectivityProviding, @unchecked Sendable {
    private let monitor = NWPathMonitor()
    private let lock = NSLock()
    private var pathOnline = true
    private var forcedOffline = false
    private var continuations: [UUID: AsyncStream<Bool>.Continuation] = [:]

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            self?.mutate { $0.pathOnline = path.status == .satisfied }
        }
        monitor.start(queue: DispatchQueue(label: "ConnectivityService"))
    }

    deinit {
        monitor.cancel()
    }

    var isOnline: Bool {
        lock.withLock { pathOnline && !forcedOffline }
    }

    var isForcedOffline: Bool {
        lock.withLock { forcedOffline }
    }

    func setForcedOffline(_ value: Bool) {
        mutate { $0.forcedOffline = value }
    }

    func statusUpdates() -> AsyncStream<Bool> {
        AsyncStream { continuation in
            let id = UUID()
            let current = lock.withLock {
                continuations[id] = continuation
                return pathOnline && !forcedOffline
            }
            continuation.yield(current)
            continuation.onTermination = { [weak self] _ in
                guard let self else { return }
                _ = self.lock.withLock { self.continuations.removeValue(forKey: id) }
            }
        }
    }

    /// Applies a change under the lock and tells listeners if online/offline flipped.
    private func mutate(_ change: (ConnectivityService) -> Void) {
        let (changed, online, listeners) = lock.withLock {
            let before = pathOnline && !forcedOffline
            change(self)
            let after = pathOnline && !forcedOffline
            return (before != after, after, Array(continuations.values))
        }
        guard changed else { return }
        listeners.forEach { $0.yield(online) }
    }
}
