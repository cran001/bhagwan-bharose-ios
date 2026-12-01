import Foundation
import Observation
import UIKit

@MainActor
@Observable
public final class JapaViewModel {
    public var currentBead: Int = 0
    public var sessionRounds: Int = 0
    public var todayRounds: Int = 0
    public var targetRounds: Int = 16
    public var hapticsEnabled: Bool = true
    public var selectedMood: String = "Peaceful"
    public var recentSessions: [JapaSessionData] = []
    public var savedToast: String? = nil

    private var sessionStartMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000)
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let roundNotification = UINotificationFeedbackGenerator()
    private let container: AppContainer

    public let moods = ["Peaceful", "Devoted", "Grateful", "Focused", "Contemplative"]

    public init(container: AppContainer) {
        self.container = container
        self.targetRounds = container.preferencesStore.japaTargetRounds
    }

    public func load() async {
        targetRounds = container.preferencesStore.japaTargetRounds
        todayRounds = await container.japaRepository.getTodayRoundsCount()
        recentSessions = await container.japaRepository.getAllSessions()
    }

    public func tapBead() {
        if currentBead == 0 && sessionRounds == 0 {
            sessionStartMillis = Int64(Date().timeIntervalSince1970 * 1000)
        }
        currentBead += 1
        if currentBead >= 108 {
            currentBead = 0
            sessionRounds += 1
            if hapticsEnabled {
                roundNotification.notificationOccurred(.success)
            }
        } else if hapticsEnabled {
            lightImpact.impactOccurred()
        }
    }

    public func resetCurrentBeads() {
        currentBead = 0
    }

    public func saveSession() async {
        guard sessionRounds > 0 || currentBead > 0 else { return }
        let hadPriorSessions = !recentSessions.isEmpty
        let nowMillis = Int64(Date().timeIntervalSince1970 * 1000)
        let duration = max(0, nowMillis - sessionStartMillis)

        _ = await container.japaRepository.logSession(
            rounds: sessionRounds,
            beadsRemaining: currentBead,
            durationMillis: duration,
            mood: selectedMood
        )

        AnalyticsHelper.trackJapaSessionCompleted(rounds: sessionRounds)
        if !hadPriorSessions && sessionRounds > 0 {
            AnalyticsHelper.trackFirstJapaCompleted()
        }

        let loggedRounds = sessionRounds
        sessionRounds = 0
        currentBead = 0
        sessionStartMillis = nowMillis
        savedToast = "Saved \(loggedRounds) round(s) to your Sadhana log."
        await load()
    }

    public func logManualRounds(_ count: Int) async {
        guard count > 0 else { return }
        _ = await container.japaRepository.logSession(
            rounds: count,
            beadsRemaining: 0,
            durationMillis: 0,
            mood: "Manual Log"
        )
        AnalyticsHelper.trackManualJapaAdded(rounds: count)
        savedToast = "Logged \(count) round(s)."
        await load()
    }
}
