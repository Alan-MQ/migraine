import SwiftUI

struct RootTabView: View {
    var body: some View {
        // iOS 26 会自动把系统 TabView 渲染为 Liquid Glass 风格。
        TabView {
            TodayView()
                .tabItem { Label("今日", systemImage: "sun.max.fill") }
            HistoryView()
                .tabItem { Label("历史", systemImage: "clock.arrow.circlepath") }
            StatsView()
                .tabItem { Label("统计", systemImage: "chart.bar.xaxis") }
        }
        .tint(WeilanStyle.primary)
        .preferredColorScheme(.dark)
    }
}

