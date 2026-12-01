import Foundation

/// CRUD repository for Spiritual Sticky Notes persisted in SwiftData.
public actor StickyNotesRepository {

    private let persistence: PersistenceController

    public init(persistence: PersistenceController) {
        self.persistence = persistence
    }

    public func getAllNotes() async -> [StickyNoteData] {
        (try? await persistence.database.getAllNotes()) ?? []
    }

    public func getNoteById(_ id: Int64) async -> StickyNoteData? {
        try? await persistence.database.getNoteById(id)
    }

    @discardableResult
    public func saveNote(_ note: StickyNoteData) async -> StickyNoteData? {
        let trimmedTitle = note.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedContent = note.content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty || !trimmedContent.isEmpty else { return nil }

        let sanitized = StickyNoteData(
            id: note.id,
            title: trimmedTitle.isEmpty ? "Untitled Note" : trimmedTitle,
            content: trimmedContent,
            color: note.color,
            createdAtMillis: note.createdAtMillis,
            updatedAtMillis: Int64(Date().timeIntervalSince1970 * 1000),
            isPinned: note.isPinned,
            position: note.position,
            tags: note.tags
        )
        return try? await persistence.database.upsertNote(sanitized)
    }

    public func togglePin(_ note: StickyNoteData) async {
        var updated = note
        updated.isPinned.toggle()
        updated.updatedAtMillis = Int64(Date().timeIntervalSince1970 * 1000)
        _ = try? await persistence.database.upsertNote(updated)
    }

    public func deleteNote(id: Int64) async {
        try? await persistence.database.deleteNote(id: id)
    }
}
