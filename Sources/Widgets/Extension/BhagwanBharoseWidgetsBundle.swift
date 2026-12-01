import SwiftUI
import WidgetKit

@main
public struct BhagwanBharoseWidgetsBundle: WidgetBundle {
    public init() {}

    public var body: some Widget {
        PanchangLockScreenWidget()
        DailyQuoteWidget()
    }
}
