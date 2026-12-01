import FirebaseAuth
import Observation
import SwiftUI
import WebKit

// MARK: - 1. Settings ViewModel & Screen

@MainActor
@Observable
public final class SettingsViewModel {
    public var exportedJsonText: String? = nil
    public var showDeleteConfirm: Bool = false
    public var isWorking: Bool = false
    public var statusMessage: String? = nil

    private let container: AppContainer

    public init(container: AppContainer) {
        self.container = container
    }

    public func toggleLocationConsent(_ enabled: Bool) async {
        container.preferencesStore.locationConsentEnabled = enabled
        AnalyticsHelper.trackSettingsChanged(setting: "location_consent", value: "\(enabled)")
        if !enabled {
            container.preferencesStore.clearLocationConsentData()
        }
        if Auth.auth().currentUser != nil {
            try? await container.authRepository.updateLocationConsent(enabled: enabled)
        }
    }

    public func toggleAnalyticsConsent(_ enabled: Bool) async {
        container.preferencesStore.analyticsConsentEnabled = enabled
        container.authRepository.applyAnalyticsConsent(enabled, uid: Auth.auth().currentUser?.uid)
        if Auth.auth().currentUser != nil {
            try? await container.authRepository.updateAnalyticsConsent(enabled: enabled)
        }
    }

    public func exportMyData() async {
        guard Auth.auth().currentUser != nil else {
            statusMessage = "Sign in to export cloud account data."
            return
        }
        isWorking = true
        do {
            let json = try await container.authRepository.exportMyData()
            exportedJsonText = json
        } catch {
            statusMessage = error.localizedDescription
        }
        isWorking = false
    }

    public func deleteAccount() async {
        isWorking = true
        do {
            try await container.authRepository.deleteAccount()
            await container.accountDataCleaner.clearAllLocalUserData()
            container.router.popAll()
        } catch {
            statusMessage = error.localizedDescription
        }
        isWorking = false
    }
}

public struct SettingsView: View {
    @Environment(\.vrajaPalette) private var palette
    @State private var viewModel: SettingsViewModel
    private let container: AppContainer

    private let themeOptions = ["System", "Light", "Dark"]

    public init(container: AppContainer) {
        self.container = container
        self._viewModel = State(initialValue: SettingsViewModel(container: container))
    }

    public var body: some View {
        @Bindable var prefs = container.preferencesStore

        Form {
            Section("Appearance & Language") {
                Picker("Theme", selection: $prefs.appTheme) {
                    ForEach(themeOptions, id: \.self) { option in
                        Text(option).tag(option)
                    }
                }
                .onChange(of: prefs.appTheme) { _, newValue in
                    AnalyticsHelper.trackSettingsChanged(setting: "theme", value: newValue)
                }

                Button {
                    container.router.push(.languageSelection)
                } label: {
                    HStack {
                        Text("App Language")
                            .foregroundStyle(palette.onSurface)
                        Spacer()
                        Text(AppLanguage.fromTag(prefs.appLanguage)?.endonym ?? "English")
                            .foregroundStyle(palette.onSurfaceVariant)
                    }
                }

                Stepper("Daily Japa Target: \(prefs.japaTargetRounds) rounds", value: $prefs.japaTargetRounds, in: 1...108)
            }

            Section("Widgets & Reminders") {
                Toggle("Show Sacred Quote on Widget", isOn: $prefs.showQuoteOnLockScreen)
                Button("Notification & Reminder Preferences") {
                    container.router.push(.reminders)
                }
                Button("Choose Lock Screen Widget Darshan") {
                    container.router.push(.vrajaGallery(selectionMode: "LOCK_SCREEN"))
                }
            }

            Section("Privacy & Consents") {
                Toggle("Location for Local Panchang", isOn: Binding(
                    get: { prefs.locationConsentEnabled },
                    set: { value in Task { await viewModel.toggleLocationConsent(value) } }
                ))
                Toggle("Anonymous Analytics & Crash Reports", isOn: Binding(
                    get: { prefs.analyticsConsentEnabled },
                    set: { value in Task { await viewModel.toggleAnalyticsConsent(value) } }
                ))
            }

            Section("Account & Data Portability") {
                if Auth.auth().currentUser != nil {
                    Button("Update Verified Phone Number") {
                        container.router.push(.changePhone)
                    }
                    Button("Export My Account Data (JSON)") {
                        Task { await viewModel.exportMyData() }
                    }
                    .disabled(viewModel.isWorking)

                    Button("Delete Account Permanently", role: .destructive) {
                        viewModel.showDeleteConfirm = true
                    }
                }
                Button("Clear Cached Darshan Images", role: .destructive) {
                    Task {
                        await container.imageCacheManager.clearAllCaches()
                        viewModel.statusMessage = "Cleared image cache."
                    }
                }
            }

            Section("Legal & Attributions") {
                Button("Privacy Policy") {
                    container.router.push(.legal(title: "Privacy Policy", url: "https://bhagwanbharose.app/privacy.html"))
                }
                Button("Terms of Service") {
                    container.router.push(.legal(title: "Terms of Service", url: "https://bhagwanbharose.app/terms.html"))
                }
                Button("Open Source Licenses") {
                    container.router.push(.openSourceLicenses)
                }
                Button("Scripture Attributions") {
                    container.router.push(.attribution)
                }
            }

            if let msg = viewModel.statusMessage {
                Section {
                    Text(msg)
                        .font(VrajaTypography.bodySmall)
                        .foregroundStyle(palette.primary)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(palette.background)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Delete Account?", isPresented: $viewModel.showDeleteConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Delete Permanently", role: .destructive) {
                Task { await viewModel.deleteAccount() }
            }
        } message: {
            Text("This permanently deletes your cloud profile, Japa logs, device tokens, and local sanctuary data. This action cannot be undone.")
        }
        .sheet(item: Binding(
            get: { viewModel.exportedJsonText.map { ExportPayload(json: $0) } },
            set: { _ in viewModel.exportedJsonText = nil }
        )) { item in
            NavigationStack {
                ScrollView {
                    Text(item.json)
                        .font(.system(.caption, design: .monospaced))
                        .padding(16)
                        .textSelection(.enabled)
                }
                .navigationTitle("Exported JSON")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Share") {
                            ShareCardRenderer.shareItems([item.json])
                        }
                    }
                }
            }
        }
    }
}

private struct ExportPayload: Identifiable {
    let id = UUID()
    let json: String
}

// MARK: - 2. Reminders Screen

public struct RemindersView: View {
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer

    @State private var aratiDate: Date = Date()
    @State private var permissionGranted: Bool = false

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        @Bindable var prefs = container.preferencesStore

        Form {
            Section("System Notification Status") {
                HStack {
                    Text(permissionGranted ? "Notifications Enabled" : "Notifications Disabled")
                    Spacer()
                    if !permissionGranted {
                        Button("Allow") {
                            Task {
                                permissionGranted = await NotificationManager.shared.requestAuthorization()
                                if permissionGranted {
                                    await container.scheduleLocalReminders()
                                }
                            }
                        }
                    }
                }
            }

            Section("Sacred Alerts") {
                Toggle("Ekadashi Fasting Alerts (Morning)", isOn: $prefs.ekadashiRemindersEnabled)
                Toggle("Vaishnava Festival Alerts", isOn: $prefs.festivalRemindersEnabled)
                Toggle("Parana Fasting-Break Alerts", isOn: $prefs.paranaRemindersEnabled)
                Toggle("Daily Mangal Arati Bell", isOn: $prefs.mangalAratiRemindersEnabled)
                if prefs.mangalAratiRemindersEnabled {
                    DatePicker("Mangal Arati Time", selection: $aratiDate, displayedComponents: .hourAndMinute)
                        .onChange(of: aratiDate) { _, newDate in
                            let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                            prefs.mangalAratiTime = String(format: "%02d:%02d", comps.hour ?? 4, comps.minute ?? 30)
                        }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(palette.background)
        .navigationTitle("Reminders")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let status = await NotificationManager.shared.authorizationStatus()
            permissionGranted = (status == .authorized || status == .provisional)
            let parts = container.preferencesStore.mangalAratiTime.split(separator: ":")
            if parts.count == 2, let h = Int(parts[0]), let m = Int(parts[1]),
               let date = Calendar.current.date(bySettingHour: h, minute: m, second: 0, of: Date()) {
                aratiDate = date
            }
        }
        .onDisappear {
            Task { await container.scheduleLocalReminders() }
        }
    }
}

// MARK: - 3. Change Verified Phone Number (Firebase Phone Auth)

public struct ChangePhoneView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.vrajaPalette) private var palette
    let container: AppContainer

    @State private var phoneNumber: String = "+91"
    @State private var verificationID: String? = nil
    @State private var otpCode: String = ""
    @State private var isLoading: Bool = false
    @State private var message: String? = nil

    public init(container: AppContainer) {
        self.container = container
    }

    public var body: some View {
        Form {
            Section("Current Number") {
                Text(Auth.auth().currentUser?.phoneNumber.map(InputSanitizer.maskPhoneNumber) ?? "None linked")
                    .foregroundStyle(palette.onSurfaceVariant)
            }

            Section("New Phone Number (E.164 format)") {
                TextField("+919876543210", text: $phoneNumber)
                    .keyboardType(.phonePad)
                Button(isLoading ? "Sending OTP..." : "Send Verification Code") {
                    Task { await sendCode() }
                }
                .disabled(isLoading || !InputSanitizer.isValidPhoneNumber(phoneNumber))
            }

            if verificationID != nil {
                Section("Enter 6-Digit Code") {
                    TextField("123456", text: $otpCode)
                        .keyboardType(.numberPad)
                    Button("Verify & Update") {
                        Task { await verifyCode() }
                    }
                    .disabled(isLoading || otpCode.count < 6)
                }
            }

            if let message {
                Section {
                    Text(message)
                        .foregroundStyle(palette.primary)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(palette.background)
        .navigationTitle("Update Phone")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sendCode() async {
        isLoading = true
        message = nil
        do {
            let vid = try await PhoneAuthProvider.provider().verifyPhoneNumber(phoneNumber, uiDelegate: nil)
            verificationID = vid
            message = "Verification code sent to \(phoneNumber)."
        } catch {
            message = error.localizedDescription
        }
        isLoading = false
    }

    private func verifyCode() async {
        guard let vid = verificationID else { return }
        isLoading = true
        message = nil
        do {
            let credential = PhoneAuthProvider.provider().credential(withVerificationID: vid, verificationCode: otpCode)
            try await container.authRepository.updatePhoneNumber(credential: credential)
            dismiss()
        } catch {
            message = error.localizedDescription
        }
        isLoading = false
    }
}

// MARK: - 4. Legal WebView & Open Source Licenses

public struct LegalWebView: View {
    let title: String
    let urlString: String

    public init(title: String, urlString: String) {
        self.title = title
        self.urlString = urlString
    }

    public var body: some View {
        WebViewRepresentable(urlString: urlString)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
    }
}

private struct WebViewRepresentable: UIViewRepresentable {
    let urlString: String

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        let filename = (URL(string: urlString)?.lastPathComponent ?? "")
        if !filename.isEmpty, let html = try? BundleAssetLoader.loadString(named: filename) {
            webView.loadHTMLString(html, baseURL: URL(string: "https://bhagwanbharose.app/"))
        } else if let url = URL(string: urlString) {
            webView.load(URLRequest(url: url))
        }
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}

public struct OpenSourceLicensesView: View {
    @Environment(\.vrajaPalette) private var palette

    private let libraries = [
        ("firebase-ios-sdk", "Apache 2.0", "Firebase Auth, Firestore, Cloud Functions, Messaging, Remote Config, Analytics, Crashlytics & App Check"),
        ("GoogleSignIn-iOS", "Apache 2.0", "OAuth authentication client for Google Sign-In on iOS"),
        ("Kingfisher", "MIT License", "Asynchronous image downloading and 250 MB LRU disk caching")
    ]

    public init() {}

    public var body: some View {
        List {
            ForEach(libraries, id: \.0) { lib in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(lib.0)
                            .font(VrajaTypography.titleSmall)
                            .foregroundStyle(palette.onSurface)
                        Spacer()
                        Text(lib.1)
                            .font(VrajaTypography.labelSmall)
                            .foregroundStyle(palette.primary)
                    }
                    Text(lib.2)
                        .font(VrajaTypography.bodySmall)
                        .foregroundStyle(palette.onSurfaceVariant)
                }
                .listRowBackground(palette.surfaceContainer)
            }
        }
        .scrollContentBackground(.hidden)
        .background(palette.background)
        .navigationTitle("Open Source Licenses")
        .navigationBarTitleDisplayMode(.inline)
    }
}
