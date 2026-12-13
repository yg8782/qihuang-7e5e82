import SwiftUI

// MARK: - 自动换行布局（症状胶囊用）
struct FlowLayout: Layout {
    var spacing: CGFloat = 6
    var lineSpacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let maxW = proposal.width ?? 320
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > maxW && x > 0 {
                x = 0
                y += rowH + lineSpacing
                rowH = 0
            }
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
        return CGSize(width: maxW, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX && x > bounds.minX {
                x = bounds.minX
                y += rowH + lineSpacing
                rowH = 0
            }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
    }
}

// MARK: - 六经八纲九宫格
struct LiuJingGrid: View {
    var highlight: String = ""
    var counts: [String: Int] = [:]
    var showCounts: Bool = true
    var compact: Bool = false
    var onTap: ((String) -> Void)? = nil

    private struct Cell {
        let sx: String
        let wei: String
        let xing: String
    }

    private let rows: [[Cell]] = [
        [Cell(sx: "太阳", wei: "表", xing: "阳"),
         Cell(sx: "少阳", wei: "半", xing: "阳"),
         Cell(sx: "阳明", wei: "里", xing: "阳")],
        [Cell(sx: "少阴", wei: "表", xing: "阴"),
         Cell(sx: "厥阴", wei: "半", xing: "阴"),
         Cell(sx: "太阴", wei: "里", xing: "阴")]
    ]

    var body: some View {
        VStack(spacing: compact ? 4 : 8) {
            HStack(spacing: compact ? 4 : 8) {
                ForEach(["表", "半表半里", "里"], id: \.self) { w in
                    Text(w)
                        .font(.system(size: compact ? 9 : 10))
                        .foregroundColor(Theme.dim)
                        .frame(maxWidth: .infinity)
                }
            }
            ForEach(0..<rows.count, id: \.self) { r in
                HStack(spacing: compact ? 4 : 8) {
                    ForEach(rows[r], id: \.sx) { c in
                        cell(c)
                    }
                }
            }
            HStack(spacing: compact ? 4 : 8) {
                Text("阳").font(.system(size: compact ? 9 : 10)).foregroundColor(Theme.dim)
                Spacer()
                Text("表 ← → 里 · 上为阳下为阴").font(.system(size: compact ? 8 : 10)).foregroundColor(Theme.dim)
            }
        }
    }

    private func cell(_ c: Cell) -> some View {
        let on = (highlight == c.sx)
        return Button {
            onTap?(c.sx)
        } label: {
            VStack(spacing: compact ? 1 : 4) {
                Text(c.sx)
                    .font(.system(size: compact ? 13 : 19, weight: on ? .bold : .medium))
                    .foregroundColor(on ? Theme.bg : Theme.text)
                Text("\(c.wei)·\(c.xing)")
                    .font(.system(size: compact ? 8 : 10))
                    .foregroundColor(on ? Theme.bg.opacity(0.7) : Theme.sub)
                if showCounts, let n = counts[c.sx], n > 0 {
                    Text("\(n)")
                        .font(.system(size: compact ? 8 : 11, weight: .semibold))
                        .foregroundColor(on ? Theme.bg.opacity(0.75) : Theme.gold)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, compact ? 6 : 12)
            .background(on ? Theme.gold : Theme.card2)
            .clipShape(RoundedRectangle(cornerRadius: compact ? 7 : 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: compact ? 7 : 12, style: .continuous)
                    .stroke(on ? Color.clear : Theme.line, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(onTap == nil)
    }
}

// MARK: - 流程节点（症 → 证 → 治）
struct FlowStage<Content: View>: View {
    let tag: String
    var isLast: Bool = false
    @ViewBuilder var content: Content

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                ZStack {
                    Circle().fill(Theme.goldSoft).frame(width: 28, height: 28)
                    Text(tag)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(Theme.gold)
                }
                if !isLast {
                    Rectangle()
                        .fill(Theme.gold.opacity(0.22))
                        .frame(width: 1.5, height: 22)
                        .padding(.top, 2)
                }
            }
            .frame(width: 28)

            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 3)
                .padding(.bottom, isLast ? 0 : 16)
        }
    }
}

// MARK: - 图解首页
struct DiagramHomeView: View {
    @EnvironmentObject var store: Store

    private var counts: [String: Int] {
        var m: [String: Int] = [:]
        for o in store.diagOverview { m[o.sx] = o.count }
        return m
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    intro

                    GoldCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "六经八纲", sub: "表里半 × 阴阳")
                            Text("六经不是六条经络，是病位和病性的六种组合。先定病位（表 / 半表半里 / 里），再定病性（阳 / 阴），落到哪一格就是哪一经。")
                                .font(.system(size: 12))
                                .foregroundColor(Theme.sub)
                                .lineSpacing(4)
                            NavigationLink(destination: LiuJingDetailView()) {
                                LiuJingGrid(counts: counts)
                            }
                            .buttonStyle(.plain)
                            Text("点一格看提纲条文和主方")
                                .font(.system(size: 10))
                                .foregroundColor(Theme.dim)
                        }
                    }

                    entry("伤寒论 · 条文图解", sub: "\(store.diagSH.count) 条 · 症 → 证 → 方", icon: "square.grid.3x3.fill", kind: .sh)
                    entry("金匮要略 · 条文图解", sub: "\(store.diagJG.count) 条 · 按篇分病位", icon: "square.grid.2x2.fill", kind: .jg)

                    NavigationLink(destination: FangDoseList()) {
                        HStack(spacing: 12) {
                            Image(systemName: "chart.bar.fill")
                                .font(.system(size: 18))
                                .foregroundColor(Theme.gold)
                                .frame(width: 40, height: 40)
                                .background(Theme.goldSoft)
                                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text("方剂剂量图")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(Theme.text)
                                Text("\(store.fangDose.count) 首 · 每味药多少克，一图看完")
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.sub)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12))
                                .foregroundColor(Theme.dim)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity)
                        .background(Theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    legend
                }
                .padding(16)
                .padding(.bottom, 10)
            }
            .background(Theme.bg)
            .navigationTitle("图解")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("看图读经")
                .font(.system(size: 26, weight: .bold))
                .foregroundColor(Theme.text)
            Text("每条条文拆成三块：有哪些症、落在六经哪一格、用哪个方。")
                .font(.system(size: 13))
                .foregroundColor(Theme.sub)
        }
    }

    private enum DiagKind { case sh, jg }

    private func entry(_ title: String, sub: String, icon: String, kind: DiagKind) -> some View {
        NavigationLink(destination: DiagListView(kind: kind == .sh ? .sh : .jg)) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundColor(Theme.gold)
                    .frame(width: 40, height: 40)
                    .background(Theme.goldSoft)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Theme.text)
                    Text(sub)
                        .font(.system(size: 11))
                        .foregroundColor(Theme.sub)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12))
                    .foregroundColor(Theme.dim)
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var legend: some View {
        GoldCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "怎么用")
                line("症", "条文里出现的症状词，蓝色胶囊")
                line("证", "这些症归到六经哪一格，以及为什么")
                line("治", "主方和治法；点方名可回背诵页查组成")
            }
        }
    }

    private func line(_ tag: String, _ txt: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(tag)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Theme.gold)
                .frame(width: 18, height: 18)
                .background(Theme.goldSoft)
                .clipShape(Circle())
            Text(txt)
                .font(.system(size: 12))
                .foregroundColor(Theme.sub)
        }
    }
}

// MARK: - 六经详情
struct LiuJingDetailView: View {
    @EnvironmentObject var store: Store
    @State private var pick = "太阳"

    private var cur: DiagOverview? {
        store.diagOverview.first { $0.sx == pick }
    }

    private var counts: [String: Int] {
        var m: [String: Int] = [:]
        for o in store.diagOverview { m[o.sx] = o.count }
        return m
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                LiuJingGrid(highlight: pick, counts: counts) { s in
                    pick = s
                }

                if let o = cur {
                    GoldCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(o.sx)
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundColor(Theme.gold)
                                Text("\(o.wei) · \(o.xing)")
                                    .font(.system(size: 12))
                                    .foregroundColor(Theme.sub)
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(Theme.card2)
                                    .clipShape(Capsule())
                                Spacer()
                                Text("\(o.count) 条")
                                    .font(.system(size: 12))
                                    .foregroundColor(Theme.dim)
                            }

                            if !o.gang.isEmpty {
                                Text("提纲")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(Theme.dim)
                                ForEach(o.gang) { g in
                                    HStack(alignment: .top, spacing: 8) {
                                        Text(g.no)
                                            .font(.system(size: 10))
                                            .foregroundColor(Theme.gold)
                                            .frame(minWidth: 22, alignment: .leading)
                                        Text(g.text)
                                            .font(.system(size: 14))
                                            .foregroundColor(Theme.text)
                                            .lineSpacing(5)
                                    }
                                    .padding(10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Theme.bg2)
                                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                }
                            }

                            if !o.fangs.isEmpty {
                                Text("这一经的主方")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(Theme.dim)
                                FlowLayout(spacing: 6, lineSpacing: 6) {
                                    ForEach(o.fangs, id: \.self) { f in
                                        Text(f)
                                            .font(.system(size: 12))
                                            .foregroundColor(Theme.gold)
                                            .padding(.horizontal, 10).padding(.vertical, 5)
                                            .background(Theme.goldSoft)
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                    }
                }

                NavigationLink(destination: DiagListView(kind: .sh, onlySX: pick)) {
                    HStack {
                        Text("只看 \(pick) 的条文")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(Theme.gold)
                        Spacer()
                        Image(systemName: "arrow.right")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.gold)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity)
                    .background(Theme.goldSoft)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(16)
        }
        .background(Theme.bg)
        .navigationTitle("六经八纲")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 条文列表
struct DiagListView: View {
    @EnvironmentObject var store: Store
    let kind: DPack
    var onlySX: String = ""

    @State private var search = ""

    enum DPack { case sh, jg }

    private var source: [DiagItem] {
        let all = kind == .sh ? store.diagSH : store.diagJG
        if onlySX.isEmpty { return all }
        return all.filter { $0.sx == onlySX }
    }

    private var groups: [(String, [DiagItem])] {
        let kw = search.trimmingCharacters(in: .whitespaces)
        let base = kw.isEmpty ? source : source.filter {
            $0.text.contains(kw) || $0.fang.contains(kw) || $0.signs.contains(where: { $0.contains(kw) })
        }
        var order: [String] = []
        var map: [String: [DiagItem]] = [:]
        for it in base {
            if map[it.chap] == nil { order.append(it.chap) }
            map[it.chap, default: []].append(it)
        }
        return order.map { ($0, map[$0] ?? []) }
    }

    private var title: String {
        if !onlySX.isEmpty { return onlySX }
        return kind == .sh ? "伤寒论图解" : "金匮要略图解"
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                ForEach(groups, id: \.0) { chap, items in
                    HStack(spacing: 8) {
                        Rectangle().fill(Theme.gold).frame(width: 3, height: 13)
                            .clipShape(Capsule())
                        Text(chap)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Theme.text)
                        Text("\(items.count)")
                            .font(.system(size: 11))
                            .foregroundColor(Theme.dim)
                        Spacer()
                    }
                    .padding(.top, 8)

                    ForEach(items) { it in
                        NavigationLink(destination: DiagDetailView(item: it, kind: kind)) {
                            row(it)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.bg)
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "搜条文、症状、方名")
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ it: DiagItem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                Text(it.no)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(Theme.gold)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(Theme.goldSoft)
                    .clipShape(Capsule())
                if !it.sx.isEmpty {
                    Text(it.loc)
                        .font(.system(size: 10))
                        .foregroundColor(Theme.sub)
                } else if !it.wei.isEmpty {
                    Text(it.wei)
                        .font(.system(size: 10))
                        .foregroundColor(Theme.sub)
                }
                if it.marks.contains("提纲") {
                    Text("提纲")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(Theme.bg)
                        .padding(.horizontal, 5).padding(.vertical, 1.5)
                        .background(Theme.gold)
                        .clipShape(Capsule())
                }
                Spacer()
                if !it.fang.isEmpty {
                    Text(it.fang)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(Theme.gold)
                }
            }
            Text(it.text)
                .font(.system(size: 14))
                .foregroundColor(Theme.text)
                .lineSpacing(4)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
    }
}

// MARK: - 条文图解详情
struct DiagDetailView: View {
    @EnvironmentObject var store: Store
    let item: DiagItem
    let kind: DiagListView.DPack

    @State private var showFang = false

    private var fangItem: FangItem? {
        guard !item.fang.isEmpty else { return nil }
        return store.fangs.first { $0.name == item.fang }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // 原文
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Text(item.no)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(Theme.gold)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Theme.goldSoft)
                            .clipShape(Capsule())
                        Text(item.chap)
                            .font(.system(size: 11))
                            .foregroundColor(Theme.sub)
                        Spacer()
                        ForEach(item.marks, id: \.self) { m in
                            Text(m)
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundColor(m == "提纲" ? Theme.bg : Theme.sub)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(m == "提纲" ? Theme.gold : Theme.card2)
                                .clipShape(Capsule())
                        }
                    }
                    Text(item.text)
                        .font(.system(size: 19, weight: .regular, design: .serif))
                        .foregroundColor(Theme.text)
                        .lineSpacing(9)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                // 图解
                VStack(alignment: .leading, spacing: 0) {
                    FlowStage(tag: "症") {
                        VStack(alignment: .leading, spacing: 8) {
                            if item.signs.isEmpty {
                                Text("这条没有明确症状词，多是论述或治则。")
                                    .font(.system(size: 12))
                                    .foregroundColor(Theme.dim)
                            } else {
                                FlowLayout(spacing: 6, lineSpacing: 6) {
                                    ForEach(item.signs, id: \.self) { s in
                                        Text(s)
                                            .font(.system(size: 12))
                                            .foregroundColor(Theme.text)
                                            .padding(.horizontal, 9).padding(.vertical, 4)
                                            .background(Theme.card2)
                                            .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                    }

                    FlowStage(tag: "证") {
                        VStack(alignment: .leading, spacing: 8) {
                            if kind == .sh && !item.sx.isEmpty {
                                Text("\(item.sx) · \(item.wei) · \(item.xing)")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(Theme.gold)
                                LiuJingGrid(highlight: item.sx, showCounts: false, compact: true)
                                Text(whyText)
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.sub)
                                    .lineSpacing(3)
                            } else {
                                Text(item.wei)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(Theme.gold)
                                Text("金匮按篇分病位，篇名即病类：\(item.chap)。")
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.sub)
                            }
                        }
                    }

                    FlowStage(tag: "治", isLast: true) {
                        VStack(alignment: .leading, spacing: 8) {
                            if item.fang.isEmpty {
                                Text("本条不给方，属论述、辨别或禁忌条文。")
                                    .font(.system(size: 12))
                                    .foregroundColor(Theme.dim)
                            } else {
                                HStack(spacing: 8) {
                                    NavigationLink(destination: FangDiagramView(name: item.fang)) {
                                        HStack(spacing: 4) {
                                            Text(item.fang)
                                                .font(.system(size: 17, weight: .bold))
                                                .foregroundColor(Theme.gold)
                                            Image(systemName: "chart.bar.doc.horizontal")
                                                .font(.system(size: 11))
                                                .foregroundColor(Theme.gold.opacity(0.75))
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    if item.zhuzhi {
                                        Text("主之")
                                            .font(.system(size: 9, weight: .semibold))
                                            .foregroundColor(Theme.bg)
                                            .padding(.horizontal, 6).padding(.vertical, 2)
                                            .background(Theme.gold)
                                            .clipShape(Capsule())
                                    }
                                }
                                if !item.treat.isEmpty {
                                    Text(item.treat)
                                        .font(.system(size: 13))
                                        .foregroundColor(Theme.text)
                                }
                                if let f = fangItem {
                                    Text(f.comp)
                                        .font(.system(size: 12))
                                        .foregroundColor(Theme.sub)
                                        .lineSpacing(4)
                                }
                            }
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                if let f = fangItem, !f.usage.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("煎服法")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(Theme.gold)
                        Text(f.usage)
                            .font(.system(size: 13))
                            .foregroundColor(Theme.sub)
                            .lineSpacing(5)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                if store.progress.recited["shanghan#\(item.no)"] == true {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(Theme.green)
                        Text("已标记会背")
                            .font(.system(size: 12))
                            .foregroundColor(Theme.green)
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.bg)
        .navigationTitle("第 \(item.no) 条")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// 为什么落这一格
    private var whyText: String {
        var parts: [String] = []
        parts.append("病位：\(item.wei)；病性：\(item.xing)")
        if item.marks.contains("提纲") {
            parts.append("提纲证——这一经的基本面貌")
        }
        if item.signs.contains("恶寒") || item.signs.contains("恶风") {
            parts.append("有表证")
        }
        if item.signs.contains("下利") || item.signs.contains("腹满") {
            parts.append("涉及里证")
        }
        if item.signs.contains("口苦") || item.signs.contains("咽干") || item.signs.contains("目眩") {
            parts.append("少阳提纲三症")
        }
        return parts.joined(separator: " · ")
    }
}

