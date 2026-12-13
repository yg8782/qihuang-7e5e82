import SwiftUI
import WebKit

// MARK: - 课程列表
struct CourseView: View {
    @EnvironmentObject var store: Store
    @State private var cat = "全部"
    @State private var search = ""

    private var cats: [String] {
        var order: [String] = ["全部"]
        let prefer = ["伤寒论", "金匮要略", "内经", "本草", "针灸", "经方", "医案", "中基", "中诊", "中药学", "方剂学", "内科", "考试"]
        let all = Set(store.courses.map { $0.c })
        for p in prefer where all.contains(p) { order.append(p) }
        for c in all.sorted() where !order.contains(c) { order.append(c) }
        return order
    }

    private var list: [Course] {
        var out = store.courses
        if cat != "全部" { out = out.filter { $0.c == cat } }
        let kw = search.trimmingCharacters(in: .whitespaces)
        if !kw.isEmpty {
            out = out.filter { $0.t.contains(kw) || $0.p.contains(kw) || $0.d.contains(kw) }
        }
        return out
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(cats, id: \.self) { c in
                            Button { cat = c } label: { Pill(text: c, active: cat == c) }
                                .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }

                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(list) { c in
                            NavigationLink(destination: CourseDetail(course: c)) {
                                courseCard(c)
                            }
                            .buttonStyle(.plain)
                        }
                        if list.isEmpty {
                            Text("没找到，换个词试试")
                                .font(.system(size: 13))
                                .foregroundColor(Theme.dim)
                                .padding(.top, 40)
                        }
                    }
                    .padding(16)
                }
            }
            .background(Theme.bg)
            .navigationTitle("名家讲座")
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "搜讲者、课程")
        }
    }

    private func courseCard(_ c: Course) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(c.p)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Theme.gold)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Theme.goldSoft)
                    .clipShape(Capsule())
                Text(c.c)
                    .font(.system(size: 11))
                    .foregroundColor(Theme.dim)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Theme.dim)
            }
            Text(c.t)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            Text(c.d)
                .font(.system(size: 12.5))
                .foregroundColor(Theme.sub)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Text(c.ep)
                .font(.system(size: 11))
                .foregroundColor(Theme.dim)
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(Theme.line, lineWidth: 1))
    }
}

// MARK: - 课程详情
struct CourseDetail: View {
    @EnvironmentObject var store: Store
    let course: Course
    @State private var webURL: URL?
    @State private var showLocal = false
    @State private var playingLocal: LocalClip?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(course.p)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Theme.gold)
                    Text(course.t)
                        .font(.system(size: 21, weight: .bold))
                        .foregroundColor(Theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(course.ep)
                        .font(.system(size: 12))
                        .foregroundColor(Theme.dim)
                    Text(course.d)
                        .font(.system(size: 13.5))
                        .lineSpacing(6)
                        .foregroundColor(Theme.sub)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 2)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                HStack(spacing: 10) {
                    GoldButton(title: "在 B站 找这套课", icon: "play.fill") {
                        if let u = URL(string: course.bili) { webURL = u }
                    }
                    ThinButton(title: "YouTube", icon: "arrow.up.right") {
                        if let u = URL(string: course.yt) {
                            UIApplication.shared.open(u)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: "内容目录", sub: "\(course.ch.count) 个部分")
                    ForEach(Array(course.ch.enumerated()), id: \.offset) { i, ch in
                        Button {
                            openChapter(ch)
                        } label: {
                            HStack(spacing: 11) {
                                Text("\(i + 1)")
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundColor(Theme.gold)
                                    .frame(width: 24, height: 24)
                                    .background(Theme.goldSoft)
                                    .clipShape(Circle())
                                Text(ch)
                                    .font(.system(size: 14))
                                    .foregroundColor(Theme.text)
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 6)
                                if i < localClips.count {
                                    Text("本地")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(Theme.bg)
                                        .padding(.horizontal, 5).padding(.vertical, 2)
                                        .background(Theme.gold)
                                        .clipShape(RoundedRectangle(cornerRadius: 3))
                                }
                                Image(systemName: i < localClips.count ? "play.circle.fill" : "play.circle")
                                    .font(.system(size: 16))
                                    .foregroundColor(i < localClips.count ? Theme.gold : Theme.dim)
                            }
                            .padding(.horizontal, 13).padding(.vertical, 11)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    SectionHeader(title: "离线视频")
                    Text(localClips.isEmpty
                         ? "把这一门课的文件夹导进来（mkv、avi、rmvb 都能播），上面每一讲会标出「本地」，点开就不走网络。"
                         : "这一门本地已有 \(localClips.count) 集，标着「本地」的那几讲直接在本机播，不联网。")
                        .font(.system(size: 12.5))
                        .foregroundColor(Theme.sub)
                        .fixedSize(horizontal: false, vertical: true)
                    ThinButton(title: localClips.isEmpty ? "去导入课程视频" : "管理离线视频", icon: "folder") { showLocal = true }
                }
                .padding(.top, 4)
            }
            .padding(16)
        }
        .background(Theme.bg)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: Binding(
            get: { webURL.map { WebTarget(url: $0) } },
            set: { if $0 == nil { webURL = nil } }
        )) { t in
            WebSheet(url: t.url)
        }
        .sheet(isPresented: $showLocal) {
            NavigationStack { VideoLibraryView() }
        }
        .fullScreenCover(item: $playingLocal) { c in
            QHPlayerScreen(clip: c)
        }
    }

    /// 这一门课在本地已有的视频（按文件夹名对上的）
    private var localClips: [LocalClip] {
        store.clips(inCourse: course.t)
    }

    private func openChapter(_ ch: String) {
        // 本地有这一集就先播本地的——没网也照样看
        let idx = course.ch.firstIndex(of: ch) ?? 0
        if idx < localClips.count {
            playingLocal = localClips[idx]
            return
        }
        let kw = course.kw + " " + ch
        let enc = kw.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let u = URL(string: "https://search.bilibili.com/all?keyword=" + enc) {
            webURL = u
        }
    }
}

struct WebTarget: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}

// MARK: - 网页内嵌
struct WebSheet: View {
    let url: URL
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            WebView(url: url)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle("课程")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("关闭") { dismiss() }
                    }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button {
                            UIApplication.shared.open(url)
                        } label: {
                            Image(systemName: "safari")
                        }
                    }
                }
        }
    }
}

struct WebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let cfg = WKWebViewConfiguration()
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        let wv = WKWebView(frame: .zero, configuration: cfg)
        wv.backgroundColor = UIColor(red: 0.043, green: 0.043, blue: 0.053, alpha: 1)
        wv.isOpaque = false
        wv.allowsBackForwardNavigationGestures = true
        let ua = "Mozilla/5.0 (iPad; CPU OS 16_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.5 Mobile/15E148 Safari/604.1"
        wv.customUserAgent = ua
        wv.load(URLRequest(url: url))
        return wv
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
