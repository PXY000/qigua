import SwiftUI

struct RootView: View {
    @Environment(AppState.self) private var state
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        @Bindable var state = state
        let tabView = TabView(selection: $state.tab) {
            Tab("起课", systemImage: "circle.hexagongrid", value: 0) {
                CastView()
                    .background(Ink.paper(scheme).ignoresSafeArea())
            }
            Tab("卦例", systemImage: "book.closed", value: 1) {
                RecordsView()
                    .background(Ink.paper(scheme).ignoresSafeArea())
            }
            Tab("命盘", systemImage: "circle.hexagongrid.circle", value: 2) {
                ChartView()
                    .background(Ink.paper(scheme).ignoresSafeArea())
            }
            Tab("设置", systemImage: "gearshape", value: 3) {
                SettingsView()
                    .background(Ink.paper(scheme).ignoresSafeArea())
            }
        }
        .tint(Ink.cinnabar)

        return Group {
            if #available(iOS 26.0, *) {
                // 页签不需要收起：始终保持带文字的完整玻璃条
                tabView.tabBarMinimizeBehavior(.never)
            } else {
                tabView
            }
        }
    }
}
