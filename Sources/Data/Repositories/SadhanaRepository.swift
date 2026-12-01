import Foundation

/// Manages Sadhana To-Do tasks and daily completions, resolving measured tasks (`MEASURED_JAPA`,
/// `MEASURED_READING`) dynamically from real Japa & Reading sessions.
public actor SadhanaRepository {

    private let persistence: PersistenceController
    private let japaRepository: JapaRepository

    public init(persistence: PersistenceController, japaRepository: JapaRepository) {
        self.persistence = persistence
        self.japaRepository = japaRepository
    }

    public func getDailyProgress(for date: Date = Date()) async -> [SadhanaTaskProgress] {
        // Retire legacy default tasks cleanly if present
        let rawTasks = (try? await persistence.database.getAllSadhanaTasks()) ?? []
        let tasks = rawTasks.filter { !SadhanaDefaults.retiredTitles.contains($0.title) }

        let dateStr = Self.dateString(for: date)
        let completions = (try? await persistence.database.getCompletionsForDate(dateStr)) ?? [:]

        let baseList = tasks.map { task in
            SadhanaTaskProgress(task: task, completedValue: completions[task.id] ?? 0)
        }

        let japaRoundsToday = await japaRepository.getTodayRoundsCount()
        let readingSecondsToday = await getTodayReadingSeconds(for: date)

        return SadhanaTaskResolver.resolve(
            tasks: baseList,
            japaRoundsToday: japaRoundsToday,
            readingSecondsToday: readingSecondsToday
        )
    }

    public func toggleTask(_ task: SadhanaTaskData, currentlyCompleted: Bool, date: Date = Date()) async {
        let dateStr = Self.dateString(for: date)
        if task.completionType == SadhanaCompletionType.toggle {
            let nextValue = currentlyCompleted ? 0 : max(1, task.targetValue)
            try? await persistence.database.setCompletion(taskId: task.id, dateStr: dateStr, completedValue: nextValue)
        } else if !currentlyCompleted {
            await incrementTask(task)
        }
    }

    public func incrementTask(_ task: SadhanaTaskData, date: Date = Date()) async {
        let nowMillis = Int64(Date().timeIntervalSince1970 * 1000)
        switch task.completionType {
        case SadhanaCompletionType.measuredJapa:
            _ = await japaRepository.logSession(rounds: 1, beadsRemaining: 0, durationMillis: 0, mood: "To-Do manual")
        case SadhanaCompletionType.measuredReading:
            let session = ReadingSessionData(
                id: 0,
                scriptureId: "todo_manual",
                startTimeMillis: nowMillis,
                durationSeconds: 60
            )
            _ = try? await persistence.database.insertReadingSession(session)
        default:
            let dateStr = Self.dateString(for: date)
            let completions = (try? await persistence.database.getCompletionsForDate(dateStr)) ?? [:]
            let nextValue = min(task.targetValue, (completions[task.id] ?? 0) + 1)
            try? await persistence.database.setCompletion(taskId: task.id, dateStr: dateStr, completedValue: nextValue)
        }
    }

    @discardableResult
    public func addCustomTask(
        title: String,
        category: String = "Practice",
        iconEmoji: String = "🪔",
        targetValue: Int = 1,
        unit: String = "time"
    ) async -> SadhanaTaskData? {
        let trimmed = InputSanitizer.sanitizeDisplayName(title)
        guard !trimmed.isEmpty else { return nil }
        let existingCount = ((try? await persistence.database.getAllSadhanaTasks()) ?? []).count
        let task = SadhanaTaskData(
            id: 0,
            title: trimmed,
            category: category,
            iconEmoji: iconEmoji,
            targetValue: max(1, targetValue),
            unit: unit,
            isDefault: false,
            sortOrder: existingCount + 1,
            completionType: SadhanaCompletionType.toggle
        )
        return try? await persistence.database.upsertSadhanaTask(task)
    }

    public func deleteTask(id: Int64) async {
        try? await persistence.database.deleteSadhanaTask(id: id)
    }

    private func getTodayReadingSeconds(for date: Date) async -> Int64 {
        let cal = Calendar.current
        let start = cal.startOfDay(for: date)
        let startMillis = Int64(start.timeIntervalSince1970 * 1000)
        let endMillis = startMillis + 86_400_000
        let all = (try? await persistence.database.getAllReadingSessions()) ?? []
        return all
            .filter { $0.startTimeMillis >= startMillis && $0.startTimeMillis < endMillis }
            .reduce(Int64(0)) { $0 + $1.durationSeconds }
    }

    private static func dateString(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
