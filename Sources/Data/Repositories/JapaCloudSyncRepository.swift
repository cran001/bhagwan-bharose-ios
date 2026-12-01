import FirebaseAuth
import FirebaseFirestore
import Foundation

/// Bidirectional Firestore synchronization for user Japa sessions (`users/{uid}/japaSessions`).
/// Skips network writes cleanly when guest mode or unauthenticated.
public actor JapaCloudSyncRepository {

    private let persistence: PersistenceController

    public init(persistence: PersistenceController) {
        self.persistence = persistence
    }

    public func pushSession(_ session: JapaSessionData) async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        let docId = "\(session.timestamp)"
        let payload: [String: Any] = [
            "rounds": session.rounds,
            "beadsRemaining": session.beadsRemaining,
            "totalBeadsChanted": session.totalBeadsChanted,
            "timestamp": session.timestamp,
            "durationMillis": session.durationMillis,
            "mood": session.mood ?? ""
        ]
        do {
            try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .collection("japaSessions")
                .document(docId)
                .setData(payload, merge: true)
        } catch {
            // Retry on next pull/merge or launch
        }
    }

    /// Pulls missing remote sessions into SwiftData and uploads unsynced local sessions.
    @discardableResult
    public func pullAndMerge() async -> Int {
        guard let uid = Auth.auth().currentUser?.uid else { return 0 }
        do {
            let snapshot = try await Firestore.firestore()
                .collection("users")
                .document(uid)
                .collection("japaSessions")
                .order(by: "timestamp", descending: true)
                .limit(to: 500)
                .getDocuments()

            let remoteSessions: [JapaSessionData] = snapshot.documents.compactMap { doc in
                let data = doc.data()
                guard let timestamp = (data["timestamp"] as? Int64) ?? (data["timestamp"] as? Int).map(Int64.init),
                      let rounds = data["rounds"] as? Int else {
                    return nil
                }
                let beadsRemaining = (data["beadsRemaining"] as? Int) ?? 0
                let totalBeads = (data["totalBeadsChanted"] as? Int) ?? (rounds * 108 + beadsRemaining)
                let durationMillis = (data["durationMillis"] as? Int64) ?? (data["durationMillis"] as? Int).map(Int64.init) ?? 0
                let mood = (data["mood"] as? String).flatMap { $0.isEmpty ? nil : $0 }

                return JapaSessionData(
                    id: 0,
                    rounds: rounds,
                    beadsRemaining: beadsRemaining,
                    totalBeadsChanted: totalBeads,
                    timestamp: timestamp,
                    durationMillis: durationMillis,
                    mood: mood
                )
            }

            let mergedCount = try await persistence.database.insertJapaSessionsIgnoreDuplicates(remoteSessions)

            // Backfill recent local sessions that aren't on Firestore yet
            let remoteTimestamps = Set(remoteSessions.map(\.timestamp))
            let localSessions = try await persistence.database.getAllJapaSessions()
            for local in localSessions.prefix(50) where !remoteTimestamps.contains(local.timestamp) {
                await pushSession(local)
            }

            return mergedCount
        } catch {
            return 0
        }
    }
}
