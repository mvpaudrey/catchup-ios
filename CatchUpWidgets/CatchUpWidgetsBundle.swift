import SwiftUI
import WidgetKit

@main
struct CatchUpWidgetsBundle: WidgetBundle {
    var body: some Widget {
        ReadingListWidget()
        ReadingActivityLiveActivity()
        AddArticleControl()
    }
}
