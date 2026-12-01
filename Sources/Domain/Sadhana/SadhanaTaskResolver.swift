import Foundation

public enum SadhanaTaskResolver {
    public static func resolve(
        tasks: [SadhanaTaskProgress],
        japaRoundsToday: Int,
        readingSecondsToday: Int64
    ) -> [SadhanaTaskProgress] {
        tasks.map { progress in
            switch progress.task.completionType {
            case SadhanaCompletionType.measuredJapa:
                return SadhanaTaskProgress(task: progress.task, completedValue: japaRoundsToday)
            case SadhanaCompletionType.measuredReading:
                return SadhanaTaskProgress(task: progress.task, completedValue: Int(readingSecondsToday / 60))
            default:
                return progress
            }
        }
    }
}
