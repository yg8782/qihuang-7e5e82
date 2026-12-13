import SwiftUI
import UIKit

// MARK: - 暗黑金色主题
enum Theme {
    static let bg     = Color(red: 0.043, green: 0.043, blue: 0.053)
    static let bg2    = Color(red: 0.067, green: 0.067, blue: 0.078)
    static let card   = Color(red: 0.094, green: 0.094, blue: 0.110)
    static let card2  = Color(red: 0.129, green: 0.129, blue: 0.149)
    static let gold   = Color(red: 0.804, green: 0.647, blue: 0.353)
    static let goldSoft = Color(red: 0.804, green: 0.647, blue: 0.353).opacity(0.16)
    static let text   = Color(red: 0.929, green: 0.910, blue: 0.859)
    static let sub    = Color(red: 0.600, green: 0.584, blue: 0.541)
    static let dim    = Color(red: 0.400, green: 0.392, blue: 0.373)
    static let line   = Color.white.opacity(0.07)
    static let green  = Color(red: 0.427, green: 0.690, blue: 0.502)
    static let red    = Color(red: 0.796, green: 0.400, blue: 0.380)
}

// MARK: - 通用组件
struct GoldCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(padding)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Theme.line, lineWidth: 1)
            )
    }
}

struct SectionHeader: View {
    let title: String
    var sub: String? = nil
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Rectangle().fill(Theme.gold).frame(width: 3, height: 15)
                .clipShape(Capsule())
            Text(title).font(.system(size: 17, weight: .semibold)).foregroundColor(Theme.text)
            if let s = sub {
                Text(s).font(.system(size: 12)).foregroundColor(Theme.dim)
            }
            Spacer()
        }
    }
}

struct Pill: View {
    let text: String
    var active: Bool = false
    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: active ? .semibold : .regular))
            .foregroundColor(active ? Theme.bg : Theme.sub)
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(active ? Theme.gold : Theme.card2)
            .clipShape(Capsule())
    }
}

struct GoldButton: View {
    let title: String
    var icon: String? = nil
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let i = icon { Image(systemName: i).font(.system(size: 13, weight: .semibold)) }
                Text(title).font(.system(size: 15, weight: .semibold))
            }
            .foregroundColor(Theme.bg)
            .padding(.horizontal, 18).padding(.vertical, 11)
            .background(Theme.gold)
            .clipShape(Capsule())
        }
    }
}

struct ThinButton: View {
    let title: String
    var icon: String? = nil
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let i = icon { Image(systemName: i).font(.system(size: 12)) }
                Text(title).font(.system(size: 13))
            }
            .foregroundColor(Theme.gold)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(Theme.goldSoft)
            .clipShape(Capsule())
        }
    }
}

// MARK: - 主入口
@main
struct QihuangApp: App {
    @StateObject private var store = Store()

    init() {
        let gold = UIColor(red: 0.804, green: 0.647, blue: 0.353, alpha: 1)
        let bg = UIColor(red: 0.043, green: 0.043, blue: 0.053, alpha: 1)
        let bar = UITabBarAppearance()
        bar.configureWithOpaqueBackground()
        bar.backgroundColor = bg
        bar.shadowColor = UIColor.white.withAlphaComponent(0.06)
        for item in [bar.stackedLayoutAppearance, bar.inlineLayoutAppearance, bar.compactInlineLayoutAppearance] {
            item.normal.iconColor = UIColor(white: 0.45, alpha: 1)
            item.normal.titleTextAttributes = [.foregroundColor: UIColor(white: 0.45, alpha: 1)]
            item.selected.iconColor = gold
            item.selected.titleTextAttributes = [.foregroundColor: gold]
        }
        UITabBar.appearance().standardAppearance = bar
        if #available(iOS 15.0, *) {
            UITabBar.appearance().scrollEdgeAppearance = bar
        }
        let nav = UINavigationBarAppearance()
        nav.configureWithOpaqueBackground()
        nav.backgroundColor = bg
        nav.titleTextAttributes = [.foregroundColor: UIColor(white: 0.93, alpha: 1)]
        nav.largeTitleTextAttributes = [.foregroundColor: UIColor(white: 0.93, alpha: 1)]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        UINavigationBar.appearance().tintColor = gold
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .onAppear {
                    PlayGuard.evaluateOnBoot()
                    store.markUIReady()
                }
                .preferredColorScheme(.dark)
                .tint(Theme.gold)
        }
    }
}

struct RootView: View {
    @State private var tab = 0
    var body: some View {
        TabView(selection: $tab) {
            HomeView().tabItem {
                Label("首页", systemImage: "house.fill")
            }.tag(0)

            CourseView().tabItem {
                Label("讲座", systemImage: "play.rectangle.fill")
            }.tag(1)

            ReciteView().tabItem {
                Label("背诵", systemImage: "text.book.closed.fill")
            }.tag(2)

            QuizHomeView().tabItem {
                Label("刷题", systemImage: "checkmark.circle.fill")
            }.tag(3)

            MeView().tabItem {
                Label("我的", systemImage: "person.crop.circle.fill")
            }.tag(4)
        }
        .background(Theme.bg)
        .onAppear {
            let a = UITabBarAppearance()
            a.configureWithOpaqueBackground()
            a.backgroundColor = UIColor(red: 0.043, green: 0.043, blue: 0.053, alpha: 1)
            UITabBar.appearance().standardAppearance = a
        }
    }
}
