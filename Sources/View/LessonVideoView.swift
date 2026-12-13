import SwiftUI

/// 在线视频课程：点一下直接播，不下载、不占本机空间。
/// 片单从服务器拿，服务器加了新集这里自动多出来。
struct LessonVideoView: View {
    @EnvironmentObject var store: Store
    @StateObject private var media = RemoteMediaStore()
    @State private var playing: RemotePlay?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                tipBox

                if media.series.isEmpty {
                    emptyBox
                } else {
                    ForEach(media.series) { s in
                        NavigationLink(destination: SeriesDetail(series: s)) {
                            seriesCard(s)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle("视频课程")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    media.refresh()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(Theme.gold)
                }
                .buttonStyle(.plain)
            }
        }
        .onAppear { media.bootstrap() }
        .fullScreenCover(item: $playing) { p in
            QHPlayerScreen(remote: p)
                .environmentObject(store)
        }
    }

    private var tipBox: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "play.circle.fill")
                .font(.system(size: 20))
                .foregroundColor(Theme.gold)
            VStack(alignment: .leading, spacing: 4) {
                Text("点开就播，不用下载")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.text)
                Text("本地 720P 起，画面和声音都是原片。看过的进度会记住，下次接着看。")
                    .font(.system(size: 11.5))
                    .foregroundColor(Theme.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(13)
        .background(Theme.card.opacity(0.8))
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    private func seriesCard(_ s: RemoteSeries) -> some View {
        HStack(spacing: 13) {
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(Theme.goldSoft)
                    .frame(width: 46, height: 46)
                Image(systemName: "video.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(Theme.gold)
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(s.name)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.text)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                HStack(spacing: 6) {
                    Text(s.author)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(Theme.gold)
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .background(Theme.goldSoft)
                        .clipShape(Capsule())
                    Text("\(s.count) 集")
                        .font(.system(size: 10))
                        .foregroundColor(Theme.dim)
                    if let q = s.quality {
                        Text(q)
                            .font(.system(size: 10))
                            .foregroundColor(Theme.dim)
                    }
                }
            }
            Spacer(minLength: 4)
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Theme.dim)
        }
        .padding(13)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var emptyBox: some View {
        VStack(spacing: 10) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 32))
                .foregroundColor(Theme.dim)
            Text("片单没拉到")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(Theme.text)
            Text(media.state)
                .font(.system(size: 12))
                .foregroundColor(Theme.dim)
            ThinButton(title: "再试一次", icon: "arrow.clockwise") { media.refresh() }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

// MARK: - 一部课：集数网格

struct SeriesDetail: View {
    @EnvironmentObject var store: Store
    let series: RemoteSeries
    @State private var playing: RemotePlay?
    @State private var query = ""

    private var eps: [RemoteEpisode] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return series.episodes }
        return series.episodes.filter { $0.n.contains(q) || ($0.t ?? "").localizedCaseInsensitiveContains(q) }
    }

    private let cols = [GridItem(.adaptive(minimum: 68), spacing: 10)]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    infoBox("\(series.count)", "集")
                    infoBox(series.quality ?? "原画", "画质")
                    infoBox("\(watchedCount)", "看过")
                }

                if series.claimTip != nil {
                    Text(series.claimTip ?? "")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.dim)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                LazyVGrid(columns: cols, spacing: 10) {
                    ForEach(eps) { e in
                        Button { play(e) } label: { cell(e) }
                            .buttonStyle(.plain)
                    }
                }
                .padding(.top, 4)
            }
            .padding(16)
        }
        .background(Theme.bg.ignoresSafeArea())
        .navigationTitle(series.name)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "找第几集")
        .fullScreenCover(item: $playing) { p in
            QHPlayerScreen(remote: p)
                .environmentObject(store)
        }
    }

    private var watchedCount: Int {
        series.episodes.filter { store.posFor(series.key($0)) > 3 }.count
    }

    private func infoBox(_ big: String, _ small: String) -> some View {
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

    private func cell(_ e: RemoteEpisode) -> some View {
        let pos = store.posFor(series.key(e))
        let seen = pos > 3
        return VStack(spacing: 5) {
            Text(e.n)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundColor(seen ? Theme.gold : Theme.text)
            Text(seen ? mmss(pos) : "播放")
                .font(.system(size: 9))
                .foregroundColor(Theme.dim)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 56)
        .background(Theme.card)
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .stroke(seen ? Theme.gold.opacity(0.45) : Theme.line, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
    }

    private func play(_ e: RemoteEpisode) {
        guard let u = series.url(e) else { return }
        playing = RemotePlay(
            key: series.key(e),
            title: "第 \(e.n) 集",
            subtitle: series.name,
            url: u
        )
    }

    private func mmss(_ t: Double) -> String {
        let s = Int(t), h = s / 3600, m = (s % 3600) / 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s % 60) : String(format: "%d:%02d", m, s % 60)
    }
}

private extension RemoteSeries {
    /// 集数还在往服务器传时的提示（可选）
    var claimTip: String? { nil }
}
