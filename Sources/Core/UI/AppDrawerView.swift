import FirebaseAuth
import SwiftUI

/// Slide-over / sheet sacred navigation menu matching Android's ModalNavigationDrawer items
/// (Sticky Notes, Vraja Gallery, Reminders, Sadhana Paths, 108 Names, Settings, Sign Out).
public struct AppDrawerView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.vrajaPalette) private var palette

    let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        NavigationStack {
            List {
                // Header Banner
                Section {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(palette.primaryContainer.opacity(0.25))
                                .frame(width: 52, height: 52)
                            Image(systemName: "sun.max.fill")
                                .font(.title2)
                                .foregroundStyle(palette.primary)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Bhagwan Bharose")
                                .font(VrajaTypography.titleMedium)
                                .fontWeight(.bold)
                                .foregroundStyle(palette.onSurface)
                            Text(accountSubtitle)
                                .font(VrajaTypography.bodySmall)
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                    }
                    .padding(.vertical, 6)
                }
                .listRowBackground(palette.surfaceContainer)

                Section("Sacred Practice") {
                    drawerRow(title: "Sticky Notes", icon: "note.text", route: .stickyNotes)
                    drawerRow(title: "Vraja Gallery & Darshan", icon: "photo.on.rectangle.angled", route: .vrajaGallery(selectionMode: nil))
                    drawerRow(title: "Sadhana To-Do List", icon: "checklist", route: .sadhanaTodo)
                    drawerRow(title: "Sadhana Reading Paths", icon: "map", route: .sadhanaPaths)
                    drawerRow(title: "108 Names of Krishna", icon: "sparkles", route: .krishnaNames108)
                    drawerRow(title: "18 Mahapuranas", icon: "books.vertical", route: .puranaLibrary)
                }
                .listRowBackground(palette.surfaceContainer)

                Section("App & Preferences") {
                    drawerRow(title: "Reminders & Notifications", icon: "bell.badge", route: .reminders)
                    drawerRow(title: "Settings & Privacy", icon: "gearshape", route: .settings)
                    drawerRow(title: "Open Source Licenses", icon: "doc.text", route: .openSourceLicenses)
                }
                .listRowBackground(palette.surfaceContainer)

                Section {
                    Button(role: .destructive) {
                        Task {
                            try? container.authRepository.signOut()
                            await container.accountDataCleaner.clearAllLocalUserData()
                            container.router.popAll()
                            dismiss()
                        }
                    } label: {
                        Label(
                            container.preferencesStore.guestModeEnabled ? "Exit Guest Session" : "Sign Out",
                            systemImage: "rectangle.portrait.and.arrow.right"
                        )
                    }
                }
                .listRowBackground(palette.surfaceContainer)
            }
            .scrollContentBackground(.hidden)
            .background(palette.background)
            .navigationTitle("Sanctuary Menu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var accountSubtitle: String {
        if let user = Auth.auth().currentUser {
            return user.email ?? user.phoneNumber ?? "Signed-in Devotee"
        }
        let name = container.preferencesStore.onboardingDisplayName
        return name.isEmpty ? "Guest Seeker" : "Guest • \(name)"
    }

    @ViewBuilder
    private func drawerRow(title: String, icon: String, route: AppRoute) -> some View {
        Button {
            dismiss()
            container.router.push(route)
        } label: {
            Label {
                Text(title)
                    .foregroundStyle(palette.onSurface)
            } icon: {
                Image(systemName: icon)
                    .foregroundStyle(palette.primary)
            }
        }
    }
}
