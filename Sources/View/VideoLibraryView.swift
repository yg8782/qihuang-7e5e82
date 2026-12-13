import SwiftUI
import UniformTypeIdentifiers

/// 离线视频库：把课程视频放进来（整个文件夹也行），这里按课程自动分组，
/// 点开就用 mpv 内核播，没网也能看。
struct VideoLibraryView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    @State private var importing = false
    @State private var importingFolder = false
    @State private var errMsg: String?
    @State private var playing: LocalClip?
    @State private var query = ""
    @State private var collapsed: Set<String> = []

    private var filtered: [(name: String, items: [LocalClip])] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return store.clipGroups }
        return store.clipGroups.compactMap { g in
            let hit = g.items.filter {
                $0.title.localizedCaseInsensitiveContains(q) || $0.folder.localizedCaseInsensitiveContains(q)
            }
            return hit.isEmpty ? nil : (name: g.name, items: hit)
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                header
                if store.clips.isEmpty { emptyBox } else { list }
                helpBox
            }
            .padding(16)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("离线视频")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "搜课程 / 文件名")
        .fileImporter(isPresented: $importing,
                      allowedContentTypes: [.movie, .video, .audio, .audiovisualContent, .item],
                      allowsMultipleSelection: true) { result in
            handleImport(result)
        }
        .fileImporter(isPresented: $importingFolder, allowedContentTypes: [.folder],
                      allowsMultipleSelection: true) { result in
            handleImport(result)
        }
        .alert("导入没成功", isPresented: Binding(
            get: { errMsg != nil },
            set: { if !$0 { errMsg = nil } }
        )) {
            Button("知道了", role: .cancel) { errMsg = nil }
        } message: {
            Text(errMsg ?? "")
        }
        .fullScreenCover(item: $playing) { c in
            QHPlayerScreen(clip: c)
                .environmentObject(store)
        }
    }

    // MARK: 头部

    private var header: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                statBox("\(store.clips.count)", "个文件")
                statBox(sizeText(store.clipsTotalSize), "占空间")
                statBox("\(store.clipGroups.count)", "门课")
            }

            HStack(spacing: 10) {
                Button { importing = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus.circle.fill")
                        Text("导入文件")
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.bg)
                    .frame(maxWidth: .infinity).frame(height: 44)
                    .background(Theme.gold)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)

                Button { importingFolder = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "folder.badge.plus")
                        Text("导入文件夹")
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.gold)
                    .frame(maxWidth: .infinity).frame(height: 44)
                    .background(Theme.card)
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Theme.gold.opacity(0.45), lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func statBox(_ big: String, _ small: String) -> some View {
        VStack(spacing: 3) {
            Text(big)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(Theme.gold)
            Text(small)
                .font(.system(size: 11))
                .foregroundColor(Theme.dim)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    // MARK: 列表

    private var list: some View {
        VStack(spacing: 12) {
            if !store.recentClips.isEmpty && query.isEmpty {
                recentRow
            }
            ForEach(filtered, id: \.name) { g in
                groupBox(g.name, g.items)
            }
        }
    }

    private var recentRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("接着看")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Theme.gold)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(store.recentClips.prefix(8))) { c in
                        Button { playing = c } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Image(systemName: "play.circle.fill")
                                    .font(.system(size: 26))
                                    .foregroundColor(Theme.gold)
                                Text(c.title)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(Theme.text)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                                Text(c.group)
                                    .font(.system(size: 10))
                                    .foregroundColor(Theme.dim)
                                    .lineLimit(1)
                            }
                            .frame(width: 132, height: 108, alignment: .topLeading)
                            .padding(11)
                            .background(Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func groupBox(_ name: String, _ items: [LocalClip]) -> some View {
        VStack(spacing: 0) {
            Button {
                if collapsed.contains(name) { collapsed.remove(name) } else { collapsed.insert(name) }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: collapsed.contains(name) ? "chevron.right" : "chevron.down")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Theme.dim)
                    Text(name)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Theme.text)
                        .lineLimit(1)
                    Text("\(items.count)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Theme.gold)
                        .padding(.horizontal, 7).padding(.vertical, 2)
                        .background(Theme.gold.opacity(0.14))
                        .clipShape(Capsule())
                    Spacer()
                }
                .padding(.horizontal, 14).padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if !collapsed.contains(name) {
                VStack(spacing: 0) {
                    ForEach(items) { c in
                        clipRow(c)
                        if c.id != items.last?.id {
                            Rectangle().fill(Theme.line).frame(height: 0.6).padding(.leading, 14)
                        }
                    }
                }
                .padding(.bottom, 6)
            }
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    private func clipRow(_ c: LocalClip) -> some View {
        Button { playing = c } label: {
            HStack(spacing: 11) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Theme.line)
                        .frame(width: 40, height: 40)
                    Image(systemName: isAudio(c) ? "waveform" : "play.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Theme.gold)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(c.title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Theme.text)
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        Text(c.ext.uppercased())
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(Theme.dim)
                            .padding(.horizontal, 4).padding(.vertical, 1)
                            .background(Theme.line)
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                        Text(sizeText(c.size))
                            .font(.system(size: 10))
                            .foregroundColor(Theme.dim)
                        if store.videoPos(c) > 3 {
                            Text("看到 \(mmss(store.videoPos(c)))")
                                .font(.system(size: 10))
                                .foregroundColor(Theme.gold)
                        }
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Theme.dim)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(role: .destructive) {
                store.deleteClip(c)
            } label: {
                Label("删掉这个文件", systemImage: "trash")
            }
        }
    }

    // MARK: 空态与说明

    private var emptyBox: some View {
        VStack(spacing: 12) {
            Image(systemName: "play.rectangle.on.rectangle")
                .font(.system(size: 36))
                .foregroundColor(Theme.dim)
            Text("还没有离线视频")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Theme.text)
            Text("点上面的「导入文件夹」，把一门课整个选进来。\n放进来的视频不联网也能播。")
                .font(.system(size: 12))
                .foregroundColor(Theme.sub)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 46)
    }

    private var helpBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("怎么把视频放进来")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Theme.gold)
            Text("一、电脑上按「一门课一个文件夹」整理好，文件夹名就是这里显示的分组名。\n二、在「文件」App 里找到本 App 的「视频」文件夹，整个拖进去。\n三、也可以直接点上面的「导入文件夹」，一次能选好几个。\n\n能播 mkv / avi / rmvb / rm / mp4 / mov / ts / flv / wmv。字幕放同名的 .srt 或 .ass，打开就自动挂上。")
                .font(.system(size: 11))
                .foregroundColor(Theme.dim)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13)
        .background(Theme.card.opacity(0.6))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: 动作

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard !urls.isEmpty else { return }
            // 大文件复制会挡界面，放后台做
            DispatchQueue.global(qos: .userInitiated).async {
                let err = store.importClips(from: urls)
                DispatchQueue.main.async {
                    if let err { errMsg = err }
                }
            }
        case .failure(let e):
            errMsg = e.localizedDescription
        }
    }

    private func isAudio(_ c: LocalClip) -> Bool {
        ["mp3", "m4a", "aac", "flac", "wav", "opus", "ogg", "wma", "ape"].contains(c.ext)
    }

    private func sizeText(_ b: Int64) -> String {
        let gb = Double(b) / 1024 / 1024 / 1024
        if gb >= 1 { return String(format: "%.1fG", gb) }
        return String(format: "%.0fM", Double(b) / 1024 / 1024)
    }

    private func mmss(_ t: Double) -> String {
        let s = Int(t)
        let h = s / 3600, m = (s % 3600) / 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s % 60) : String(format: "%d:%02d", m, s % 60)
    }
}
