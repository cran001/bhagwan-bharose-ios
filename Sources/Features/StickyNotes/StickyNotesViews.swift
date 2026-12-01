import Observation
import SwiftUI

// MARK: - 1. Sticky Notes ViewModel & List Grid

@MainActor
@Observable
public final class StickyNotesViewModel {
    public var notes: [StickyNoteData] = []
    public var searchQuery: String = ""
    public var isLoading: Bool = true

    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
    }

    public var filteredNotes: [StickyNoteData] {
        guard !searchQuery.isEmpty else { return notes }
        return notes.filter {
            $0.title.localizedCaseInsensitiveContains(searchQuery)
            || $0.content.localizedCaseInsensitiveContains(searchQuery)
        }
    }

    public func load() async {
        notes = await container.stickyNotesRepository.getAllNotes()
        isLoading = false
    }

    public func togglePin(_ note: StickyNoteData) async {
        await container.stickyNotesRepository.togglePin(note)
        await load()
    }

    public func delete(_ note: StickyNoteData) async {
        await container.stickyNotesRepository.deleteNote(id: note.id)
        await load()
    }
}

public struct StickyNotesView: View {
    @Environment(\.vrajaPalette) private var palette
    @State private var viewModel: StickyNotesViewModel

    private let container: AppContainer
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    public init(container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: StickyNotesViewModel(container: container))
    }

    public var body: some View {
        ScrollView {
            if viewModel.isLoading {
                LotusLoadingView(message: "Loading reflections...")
            } else if viewModel.filteredNotes.isEmpty {
                EmptySanctuaryView(
                    systemImage: "note.text.badge.plus",
                    title: "Your Sacred Notebook is Empty",
                    subtitle: "Capture realizations from Gita verses, Kirtan reflections, or Ekadashi sankalpas.",
                    actionTitle: "New Sticky Note"
                ) {
                    container.router.push(.noteEditor(noteId: nil))
                }
            } else {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(viewModel.filteredNotes) { note in
                        Button {
                            container.router.push(.noteEditor(noteId: note.id))
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(note.title)
                                        .font(VrajaTypography.titleSmall)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(palette.isDark ? palette.onSurface : VrajaColors.agedOnBg)
                                        .lineLimit(1)
                                    Spacer()
                                    if note.isPinned {
                                        Image(systemName: "pin.fill")
                                            .font(.caption)
                                            .foregroundStyle(palette.primary)
                                    }
                                }
                                Text(note.content)
                                    .font(VrajaTypography.bodySmall)
                                    .foregroundStyle((palette.isDark ? palette.onSurface : VrajaColors.agedOnBg).opacity(0.85))
                                    .lineLimit(5)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 4)
                                Text(DateTimeUtils.formatMillisToDateString(note.updatedAtMillis, dateFormat: "MMM d"))
                                    .font(VrajaTypography.labelSmall)
                                    .foregroundStyle((palette.isDark ? palette.onSurfaceVariant : VrajaColors.agedOnSurfaceVariant))
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, minHeight: 140, alignment: .topLeading)
                            .background(Color(hexString: note.color).opacity(palette.isDark ? 0.25 : 1.0))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(palette.outlineVariant, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button(note.isPinned ? "Unpin" : "Pin to Top") {
                                Task { await viewModel.togglePin(note) }
                            }
                            Button("Delete Note", role: .destructive) {
                                Task { await viewModel.delete(note) }
                            }
                        }
                    }
                }
                .padding(16)
            }
        }
        .background(palette.background.ignoresSafeArea())
        .searchable(text: $viewModel.searchQuery, prompt: "Search sticky notes...")
        .navigationTitle("Sticky Notes")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    container.router.push(.noteEditor(noteId: nil))
                } label: {
                    Image(systemName: "square.and.pencil")
                }
            }
        }
        .task {
            AnalyticsHelper.trackScreenView("sticky_notes")
            await viewModel.load()
        }
    }
}

// MARK: - 2. Note Editor Screen

public struct NoteEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer
    let noteId: Int64?

    @State private var title: String = ""
    @State private var content: String = ""
    @State private var selectedHex: String = VrajaColors.noteHexPalette[0]
    @State private var isPinned: Bool = false
    @State private var existingNote: StickyNoteData? = nil

    public init(container: AppContainer, noteId: Int64?) {
        self.container = container
        self.noteId = noteId
    }

    public var body: some View {
        VStack(spacing: 14) {
            // Color Tint Picker
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(VrajaColors.noteHexPalette, id: \.self) { hex in
                        Button {
                            selectedHex = hex
                        } label: {
                            Circle()
                                .fill(Color(hexString: hex))
                                .frame(width: 30, height: 30)
                                .overlay {
                                    Circle().stroke(selectedHex == hex ? palette.primary : palette.outlineVariant, lineWidth: selectedHex == hex ? 3 : 1)
                                }
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.top, 8)

            VrajaCard(backgroundColor: Color(hexString: selectedHex).opacity(palette.isDark ? 0.22 : 1.0)) {
                VStack(spacing: 12) {
                    TextField("Title", text: $title)
                        .font(VrajaTypography.titleMedium)
                        .foregroundStyle(palette.isDark ? palette.onSurface : VrajaColors.agedOnBg)

                    Divider()

                    TextEditor(text: $content)
                        .scrollContentBackground(.hidden)
                        .font(VrajaTypography.bodyLarge)
                        .foregroundStyle(palette.isDark ? palette.onSurface : VrajaColors.agedOnBg)
                        .frame(maxHeight: .infinity)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(palette.background.ignoresSafeArea())
        .navigationTitle(noteId == nil ? "New Note" : "Edit Note")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    isPinned.toggle()
                } label: {
                    Image(systemName: isPinned ? "pin.fill" : "pin")
                }
                if let existingNote {
                    Button(role: .destructive) {
                        Task {
                            await container.stickyNotesRepository.deleteNote(id: existingNote.id)
                            dismiss()
                        }
                    } label: {
                        Image(systemName: "trash")
                    }
                }
                Button("Save") {
                    Task { await saveAndDismiss() }
                }
                .fontWeight(.semibold)
            }
        }
        .task {
            if let noteId, let found = await container.stickyNotesRepository.getNoteById(noteId) {
                existingNote = found
                title = found.title
                content = found.content
                selectedHex = found.color
                isPinned = found.isPinned
            }
        }
    }

    private func saveAndDismiss() async {
        let nowMillis = Int64(Date().timeIntervalSince1970 * 1000)
        let dto = StickyNoteData(
            id: existingNote?.id ?? 0,
            title: title,
            content: InputSanitizer.sanitizeStickyNote(content),
            color: selectedHex,
            createdAtMillis: existingNote?.createdAtMillis ?? nowMillis,
            updatedAtMillis: nowMillis,
            isPinned: isPinned,
            position: existingNote?.position ?? 0,
            tags: existingNote?.tags ?? []
        )
        _ = await container.stickyNotesRepository.saveNote(dto)
        dismiss()
    }
}
