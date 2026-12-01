import Foundation
import Network
import Observation

public enum NetworkStatus: Sendable, Equatable {
    case online
    case limited
    case offline
}

@MainActor
@Observable
public final class NetworkMonitor {
    public private(set) var status: NetworkStatus = .online
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.app.bhagwanbharose.network-monitor")

    public init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let next: NetworkStatus
            if path.status == .satisfied {
                next = path.isConstrained ? .limited : .online
            } else {
                next = .offline
            }
            Task { @MainActor [weak self] in
                self?.status = next
            }
        }
        monitor.start(queue: queue)
    }

    deinit {
        monitor.cancel()
    }
}
