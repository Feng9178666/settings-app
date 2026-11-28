import ActivityKit
import WidgetKit
import SwiftUI

@main
struct SettingsWidgetsBundle: WidgetBundle {
    var body: some Widget {
        DeviceStatusLiveActivity()
        DeliveryLiveActivity()
    }
}
