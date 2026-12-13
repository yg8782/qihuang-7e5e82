import SwiftUI
import UniformTypeIdentifiers
import AVKit

// MARK: - 我的
struct MeView: View {
    @EnvironmentObject var store: Store
    @State private var showReset = false

    private var kinds: [(ReciteKind, Int, Int)] {
        ReciteKind.allCases.map { k in
            let p = store.pack(k)
            let done = p.allEntries.reduce(0) {
                $0 + (store.progress.recited[p.prefix + "#" + $1.id] == true ? 1 : 0)
            }
            return (k, done, p.total)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(spacing: 6) {
                        Image(systemName: "leaf.circle.fill")
                            .font(.system(size: 44))
                            .foregroundColor(Theme.gold)
                        Text("岐黄 · 中医学习台")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(Theme.text)
                        Text("背经典 · 跟讲座 · 刷考点")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.sub)
                    }
                    .padding(.top, 10)

                    VStack(spacing: 12) {
                        SectionHeader(title: "背诵进度")
                        ForEach(kinds, id: \.0) { item in
                            let k = item.0
                            let done = item.1
                            let total = item.2
                            HStack(spacing: 12) {
                                Image(systemName: k.icon)
                                    .font(.system(size: 14))
                                    .foregroundColor(Theme.gold)
                                    .frame(width: 22)
                                Text(k.title)
                                    .font(.system(size: 14))
                                    .foregroundColor(Theme.text)
                                Spacer()
                                Text("\(done)/\(total)")
                                    .font(.system(size: 12, design: .rounded))
                                    .foregroundColor(Theme.dim)
                                ProgressBar(value: total == 0 ? 0 : Double(done) / Double(total))
                                    .frame(width: 64)
                            }
                        }
                    }
                    .padding(16)
                    .background(Theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                    NavigationLink(destination: LessonVideoView()) {
                        row(icon: "play.rectangle.fill", title: "视频课程",
                            sub: "倪海厦 · 胡希恕 · 点开就播，不占空间")
                    }
                    .buttonStyle(.plain)

                    NavigationLink(destination: VideoLibraryView()) {
                        row(icon: "folder.fill", title: "离线视频",
                            sub: store.clips.isEmpty
                                ? "把课程视频导进来，没网也能看"
                                : "\(store.clipGroups.count) 门课 · \(store.clips.count) 个文件")
                    }
                    .buttonStyle(.plain)

                    NavigationLink(destination: PlanDetailView()) {
                        row(icon: "calendar", title: "学习路线", sub: "半年到一年的进度安排")
                    }
                    .buttonStyle(.plain)

                    Button { showReset = true } label: {
                        row(icon: "trash", title: "清空背诵标记和刷题记录", sub: "只清记录，不删文件", red: true)
                    }
                    .buttonStyle(.plain)

                    Text("经典原文按宋本赵开美翻刻本录入。\n题目为按大纲考点自编的练习题，非历年真题。\n课程链接指向各平台公开搜索结果。")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.dim)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                        .padding(.top, 6)
                }
                .padding(16)
            }
            .background(Theme.bg)
            .navigationTitle("我的")
            .alert("确定清空？", isPresented: $showReset) {
                Button("清空", role: .destructive) {
                    store.progress = Progress()
                    store.saveProgress()
                }
                Button("取消", role: .cancel) { }
            } message: {
                Text("背诵标记、错题本、做题统计都会归零，已导入的视频文件不受影响。")
            }
        }
    }

    private func row(icon: String, title: String, sub: String, red: Bool = false) -> some View {
        HStack(spacing: 13) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundColor(red ? Theme.red : Theme.gold)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 14.5))
                    .foregroundColor(red ? Theme.red : Theme.text)
                Text(sub)
                    .font(.system(size: 11.5))
                    .foregroundColor(Theme.dim)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Theme.dim)
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
    }
}
