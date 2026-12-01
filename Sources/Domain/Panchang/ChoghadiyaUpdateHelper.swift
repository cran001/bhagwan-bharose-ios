import Foundation

public struct ChoghadiyaUpdate: Sendable, Equatable {
    public let period: DrikPanchangaCalculator.ChoghadiyaPeriod?
    public let nowMillis: Int64

    public init(period: DrikPanchangaCalculator.ChoghadiyaPeriod?, nowMillis: Int64) {
        self.period = period
        self.nowMillis = nowMillis
    }
}

public final class ChoghadiyaUpdateHelper: Sendable {
    private static let countdownIntervalMs: Int64 = 60_000
    private let timeProvider: @Sendable () -> Int64
    private let timeZone: TimeZone

    public init(
        timeProvider: @escaping @Sendable () -> Int64 = { Int64(Date().timeIntervalSince1970 * 1000.0) },
        timeZone: TimeZone = .current
    ) {
        self.timeProvider = timeProvider
        self.timeZone = timeZone
    }

    public func updates(
        calculator: DrikPanchangaCalculator,
        latitude: Double,
        longitude: Double
    ) -> AsyncStream<ChoghadiyaUpdate> {
        let timeProvider = self.timeProvider
        let timeZone = self.timeZone
        return AsyncStream { continuation in
            let task = Task {
                var cal = Calendar(identifier: .gregorian)
                cal.timeZone = timeZone
                while !Task.isCancelled {
                    let now = timeProvider()
                    let nowDate = Date(timeIntervalSince1970: Double(now) / 1000.0)
                    let comps = cal.dateComponents([.year, .month, .day], from: nowDate)
                    let period = ChoghadiyaFormatter.currentPeriod(
                        calculator: calculator,
                        nowMillis: now,
                        year: comps.year ?? 2026,
                        month: comps.month ?? 1,
                        day: comps.day ?? 1,
                        latitude: latitude,
                        longitude: longitude
                    )
                    continuation.yield(ChoghadiyaUpdate(period: period, nowMillis: now))
                    guard let period else { break }
                    let waitMs = min(Self.countdownIntervalMs, max(1_000, period.endMillis - now + 1_000))
                    try? await Task.sleep(nanoseconds: UInt64(waitMs) * 1_000_000)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }
}
