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

                    NavigationLink(destination: LocalMediaView()) {
                        row(icon: "folder.fill", title: "本地课程文件", sub: "\(store.clips.count) 个文件")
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

// MARK: - 本地片库
struct LocalMediaView: View {
    @EnvironmentObject var store: Store
    @State private var importing = false
    @State private var errMsg: String?
    @State private var playing: LocalClip?

    private var types: [UTType] {
        var t: [UTType] = [.movie, .video, .audio, .mpeg4Movie, .quickTimeMovie]
        for ext in ["mkv", "avi", "flv", "wmv", "rmvb", "rm", "ts", "m2ts", "webm"] {
            if let u = UTType(filenameExtension: ext) { t.append(u) }
        }
        return t
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Button { importing = true } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                        Text("导入视频文件")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundColor(Theme.bg)
                    .frame(maxWidth: .infinity).frame(height: 48)
                    .background(Theme.gold)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                }
                .buttonStyle(.plain)

                if store.clips.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "tray")
                            .font(.system(size: 34))
                            .foregroundColor(Theme.dim)
                        Text("还没有导入文件")
                            .font(.system(size: 14))
                            .foregroundColor(Theme.sub)
                        Text("从「文件」App 或 iCloud 里挑，导进来就能在这儿直接播。\nmp4 / mov / m4v / mp3 原生播放最稳。")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.dim)
                            .multilineTextAlignment(.center)
                            .lineSpacing(4)
                    }
                    .padding(.top, 50)
                } else {
                    ForEach(store.clips) { c in
                        HStack(spacing: 12) {
                            Image(systemName: "play.rectangle.fill")
                                .font(.system(size: 17))
                                .foregroundColor(Theme.gold)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(c.title)
                                    .font(.system(size: 14))
                                    .foregroundColor(Theme.text)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                                Text(sizeText(c.size))
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.dim)
                            }
                            Spacer()
                            Button {
                                store.deleteClip(c)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 13))
                                    .foregroundColor(Theme.dim)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .contentShape(Rectangle())
                        .onTapGesture { playing = c }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.bg)
        .navigationTitle("本地课程文件")
        .navigationBarTitleDisplayMode(.inline)
        .fileImporter(isPresented: $importing, allowedContentTypes: types, allowsMultipleSelection: false) { result in
            switch result {
            case .success(let urls):
                if let u = urls.first, let err = store.importClip(from: u) {
                    errMsg = err
                }
            case .failure(let e):
                errMsg = e.localizedDescription
            }
        }
        .alert("导入失败", isPresented: Binding(
            get: { errMsg != nil },
            set: { if !$0 { errMsg = nil } }
        )) {
            Button("知道了", role: .cancel) { errMsg = nil }
        } message: {
            Text(errMsg ?? "")
        }
        .sheet(item: $playing) { c in
            NavigationStack {
                PlayerScreen(url: store.clipURL(c), title: c.title)
            }
        }
    }

    private func sizeText(_ b: Int64) -> String {
        let mb = Double(b) / 1024.0 / 1024.0
        if mb > 1024 { return String(format: "%.2f GB", mb / 1024) }
        return String(format: "%.1f MB", mb)
    }
}

// MARK: - 播放器
struct PlayerScreen: View {
    let url: URL
    let title: String
    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer
    @State private var failed = false

    init(url: URL, title: String) {
        self.url = url
        self.title = title
        _player = State(initialValue: AVPlayer(url: url))
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 14) {
                VideoPlayer(player: player)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(16.0 / 9.0, contentMode: .fit)
                    .background(Color.black)
                    .onAppear {
                        player.play()
                        checkPlayable()
                    }
                    .onDisappear { player.pause() }

                if failed {
                    VStack(spacing: 8) {
                        Text("这个格式 iOS 播不了")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Theme.text)
                        Text("mkv / avi / rmvb / flv 这类封装系统不支持。\n可以转成 mp4 再导进来，或者用能播 mkv 的播放器打开同一份文件。")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.sub)
                            .multilineTextAlignment(.center)
                            .lineSpacing(4)
                    }
                    .padding(14)
                } else {
                    Text(title)
                        .font(.system(size: 13))
                        .foregroundColor(Theme.sub)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                }
                Spacer()
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func checkPlayable() {
        let asset = AVURLAsset(url: url)
        Task {
            do {
                let playable = try await asset.load(.isPlayable)
                if !playable {
                    await MainActor.run { failed = true }
                }
            } catch {
                await MainActor.run { failed = true }
            }
        }
    }
}
