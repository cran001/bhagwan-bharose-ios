import SwiftData
import SwiftUI

@main
public struct BhagwanBharoseApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var container = AppContainer()

    public init() {}

    public var body: some Scene {
        WindowGroup {
            RootView(container: container)
                .modelContainer(container.persistenceController.container)
                .vrajaTheme(container.preferencesStore.appTheme)
                .onOpenURL { url in
                    container.router.handleDeepLink(url.absoluteString)
                }
                .task {
                    appDelegate.container = container
                    appDelegate.scheduleNextCalendarRefresh()
                    appDelegate.scheduleNextQuoteRefresh()
                    await container.bootstrap()
                }
        }
    }
}
