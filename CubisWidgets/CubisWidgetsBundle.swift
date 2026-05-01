import SwiftUI
import WidgetKit

@main
struct CubisWidgetsBundle: WidgetBundle {
    var body: some Widget {
        CafeteriaWidget()
        TodayScheduleWidget()
    }
}
