import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: Store

    private var dateString: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 EEEE"
        return f.string(from: Date())
    }

    private var masteredTotal: Int {
        store.progress.recited.values.filter { $0 }.count
    }

    private var reciteTotal: Int {
        store.shanghan.count + store.jingui.count + store.fangge.count
            + store.herbCats.reduce(0) { $0 + $1.items.count } + store.fangs.count
    }

    private let quick: [(String, String, ReciteKind)] = [
        ("伤寒论", "text.book.closed.fill", .shanghan),
        ("金匮", "book.fill", .jingui),
        ("方歌", "music.note.list", .fangge),
        ("中药", "leaf.fill", .herb),
        ("方剂", "drop.fill", .fang),
        ("本经", "scroll.fill", .bencao)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    statsCard
                    quickEntry
                    diagramCard
                    planCard
                    courseRow
                }
                .padding(16)
                .padding(.bottom, 12)
            }
            .background(Theme.bg)
            .navigationBarHidden(true)
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text("岐黄")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(Theme.text)
                Text("背经典 · 跟讲座 · 刷考点")
                    .font(.system(size: 13))
                    .foregroundColor(Theme.sub)
            }
            Spacer()
            Text(dateString)
                .font(.system(size: 12))
                .foregroundColor(Theme.dim)
                .padding(.top, 8)
        }
        .padding(.top, 8)
    }


    // 图解入口
    private var diagramCard: some View {
        NavigationLink(destination: DiagramHomeView()) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Theme.goldSoft)
                        .frame(width: 46, height: 46)
                    Image(systemName: "square.grid.3x3.fill")
                        .font(.system(size: 19))
                        .foregroundColor(Theme.gold)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("条文图解")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Theme.text)
                    Text("伤寒 398 · 金匮 435，一条一张图：症 → 证 → 方")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.sub)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.dim)
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Theme.gold.opacity(0.28), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var statsCard: some View {
        VStack(spacing: 14) {
            HStack {
                Text("当前进度")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.sub)
                Spacer()
                Text("已掌握 \(masteredTotal) 条")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.gold)
            }
            HStack(spacing: 0) {
                statItem("\(masteredTotal)", "已掌握")
                statDivider
                statItem("\(max(0, reciteTotal - masteredTotal))", "待学")
                statDivider
                statItem("\(store.progress.answered)", "已做题")
                statDivider
                statItem(store.progress.answered == 0 ? "—" : String(format: "%.0f%%", store.accuracy * 100), "正确率")
            }
            ProgressBar(value: reciteTotal == 0 ? 0 : Double(masteredTotal) / Double(reciteTotal))
                .frame(height: 5)
        }
        .padding(16)
        .background(
            LinearGradient(colors: [Theme.card, Theme.bg2],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .stroke(Theme.gold.opacity(0.18), lineWidth: 1))
    }

    private var statDivider: some View {
        Rectangle().fill(Theme.line).frame(width: 1, height: 26)
    }

    private func statItem(_ v: String, _ t: String) -> some View {
        VStack(spacing: 5) {
            Text(v)
                .font(.system(size: 19, weight: .semibold, design: .rounded))
                .foregroundColor(Theme.text)
            Text(t)
                .font(.system(size: 11))
                .foregroundColor(Theme.dim)
        }
        .frame(maxWidth: .infinity)
    }

    private var quickEntry: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "背诵经典", sub: "点开就背")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(quick, id: \.0) { item in
                    NavigationLink(destination: ReciteList(pack: store.pack(item.2))) {
                        VStack(alignment: .leading, spacing: 10) {
                            Image(systemName: item.1)
                                .font(.system(size: 17))
                                .foregroundColor(Theme.gold)
                            Text(item.0)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(Theme.text)
                            Text("\(store.pack(item.2).total)")
                                .font(.system(size: 11, design: .rounded))
                                .foregroundColor(Theme.dim)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(13)
                        .background(Theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionHeader(title: "学习路线", sub: "半年到一年")
                NavigationLink(destination: PlanDetailView()) {
                    Text("全部").font(.system(size: 12)).foregroundColor(Theme.gold)
                }
            }
            if let first = store.plan.first {
                VStack(alignment: .leading, spacing: 9) {
                    Text(first.stage)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Theme.gold)
                    Text(first.goal)
                        .font(.system(size: 13))
                        .foregroundColor(Theme.sub)
                    ForEach(first.items.prefix(3), id: \.self) { it in
                        HStack(alignment: .top, spacing: 7) {
                            Circle().fill(Theme.gold.opacity(0.5))
                                .frame(width: 5, height: 5).padding(.top, 5)
                            Text(it)
                                .font(.system(size: 12.5))
                                .foregroundColor(Theme.text.opacity(0.85))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(15)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
            }
        }
    }

    private var courseRow: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "名家讲座", sub: "胡希恕 · 倪海厦 · 教材课")

            NavigationLink(destination: LessonVideoView()) {
                HStack(spacing: 11) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Theme.goldSoft)
                            .frame(width: 42, height: 42)
                        Image(systemName: "play.rectangle.fill")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(Theme.gold)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("视频课程 · 点开就播")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Theme.text)
                        Text("倪海厦《人纪》· 胡希恕讲座 · 不用下载")
                            .font(.system(size: 11))
                            .foregroundColor(Theme.dim)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Theme.dim)
                }
                .padding(12)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(featuredCourses) { c in
                        NavigationLink(destination: CourseDetail(course: c)) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(c.p)
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(Theme.gold)
                                Text(c.t)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(Theme.text)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                                    .frame(height: 40, alignment: .top)
                                Text(c.ep)
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.dim)
                                    .lineLimit(1)
                            }
                            .padding(13)
                            .frame(width: 190, alignment: .leading)
                            .background(Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var featuredCourses: [Course] {
        let want = ["胡希恕", "倪海厦"]
        var out: [Course] = []
        for w in want {
            out.append(contentsOf: store.courses.filter { $0.p == w }.prefix(4))
        }
        return out
    }
}

struct PlanDetailView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                ForEach(store.plan) { st in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(st.stage)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Theme.gold)
                        Text(st.goal)
                            .font(.system(size: 13))
                            .foregroundColor(Theme.sub)
                        Divider().background(Theme.line)
                        ForEach(st.items, id: \.self) { it in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "circle.dashed")
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.gold.opacity(0.6))
                                    .padding(.top, 3)
                                Text(it)
                                    .font(.system(size: 13.5))
                                    .foregroundColor(Theme.text.opacity(0.9))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
            .padding(16)
        }
        .background(Theme.bg)
        .navigationTitle("学习路线")
        .navigationBarTitleDisplayMode(.inline)
    }
}
