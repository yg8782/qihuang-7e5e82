import SwiftUI

// MARK: - 背诵分类
enum ReciteKind: String, CaseIterable, Identifiable {
    case shanghan, jingui, fangge, herb, fang, bencao
    var id: String { rawValue }

    var title: String {
        switch self {
        case .shanghan: return "伤寒论"
        case .jingui:   return "金匮要略"
        case .fangge:   return "方歌"
        case .herb:     return "中药功效"
        case .fang:     return "方剂"
        case .bencao:   return "本经原文"
        }
    }
    var sub: String {
        switch self {
        case .shanghan: return "398 条 · 宋本原文"
        case .jingui:   return "435 条 · 22 篇"
        case .fangge:   return "42 首 · 必背方"
        case .herb:     return "220 味 · 按功效分类"
        case .fang:     return "275 首 · 组成与用法"
        case .bencao:   return "172 味 · 神农本草经"
        }
    }
    var icon: String {
        switch self {
        case .shanghan: return "text.book.closed.fill"
        case .jingui:   return "book.fill"
        case .fangge:   return "music.note.list"
        case .herb:     return "leaf.fill"
        case .fang:     return "drop.fill"
        case .bencao:   return "scroll.fill"
        }
    }
}

struct ReciteEntry: Identifiable {
    let id: String
    let title: String
    let tag: String
    let body: String
    let sub: String
}

struct ReciteSection: Identifiable {
    let id: String
    let title: String
    let entries: [ReciteEntry]
}

struct RecitePack {
    let kind: ReciteKind
    let sections: [ReciteSection]
    let prefix: String

    var allEntries: [ReciteEntry] { sections.flatMap { $0.entries } }
    var total: Int { allEntries.count }
}

extension Store {
    func pack(_ kind: ReciteKind) -> RecitePack {
        if let cached = packCache[kind] { return cached }
        let made = buildPack(kind)
        packCache[kind] = made
        return made
    }

    private func buildPack(_ kind: ReciteKind) -> RecitePack {
        switch kind {
        case .shanghan:
            let secs = shanghanChapters.map { chap, items in
                ReciteSection(id: chap, title: chap, entries: items.map {
                    ReciteEntry(id: "\($0.no)", title: "第 \($0.no) 条", tag: $0.chap, body: $0.text, sub: "")
                })
            }
            return RecitePack(kind: kind, sections: secs, prefix: "sh")

        case .jingui:
            let secs = jinguiChapters.map { chap, items in
                ReciteSection(id: chap, title: chap, entries: items.map {
                    ReciteEntry(id: $0.no, title: "第 \($0.no) 条", tag: $0.chap, body: $0.text, sub: "")
                })
            }
            return RecitePack(kind: kind, sections: secs, prefix: "jg")

        case .fangge:
            let e = fangge.map { ReciteEntry(id: $0.n, title: $0.n, tag: "方歌", body: $0.s, sub: "") }
            return RecitePack(kind: kind, sections: [ReciteSection(id: "fg", title: "必背方歌", entries: e)], prefix: "fg")

        case .herb:
            let secs = herbCats.map { c in
                ReciteSection(id: c.cat, title: c.cat, entries: c.items.map {
                    ReciteEntry(id: $0.n, title: $0.n, tag: c.cat, body: $0.e, sub: "主治：" + $0.u)
                })
            }
            return RecitePack(kind: kind, sections: secs, prefix: "hb")

        case .fang:
            var order: [String] = []
            var map: [String: [ReciteEntry]] = [:]
            for f in fangs {
                if map[f.src] == nil { order.append(f.src) }
                map[f.src, default: []].append(
                    ReciteEntry(id: f.name, title: f.name, tag: f.src, body: f.comp, sub: f.usage)
                )
            }
            let secs = order.map { ReciteSection(id: $0, title: $0, entries: map[$0] ?? []) }
            return RecitePack(kind: kind, sections: secs, prefix: "fw")

        case .bencao:
            let e = bencao.map { ReciteEntry(id: $0.name, title: $0.name, tag: "本经", body: $0.text, sub: "") }
            return RecitePack(kind: kind, sections: [ReciteSection(id: "bc", title: "神农本草经 · 名医别录", entries: e)], prefix: "bc")
        }
    }
}

// MARK: - 背诵首页
struct ReciteView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    ForEach(ReciteKind.allCases) { kind in
                        let pack = store.pack(kind)
                        let done = pack.allEntries.reduce(0) {
                            $0 + (store.progress.recited[pack.prefix + "#" + $1.id] == true ? 1 : 0)
                        }
                        NavigationLink(destination: ReciteList(pack: pack)) {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Theme.goldSoft)
                                        .frame(width: 46, height: 46)
                                    Image(systemName: kind.icon)
                                        .font(.system(size: 18))
                                        .foregroundColor(Theme.gold)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(kind.title)
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(Theme.text)
                                    Text(kind.sub)
                                        .font(.system(size: 12))
                                        .foregroundColor(Theme.sub)
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text("\(done)/\(pack.total)")
                                        .font(.system(size: 13, weight: .medium, design: .rounded))
                                        .foregroundColor(done > 0 ? Theme.gold : Theme.dim)
                                    ProgressBar(value: pack.total == 0 ? 0 : Double(done) / Double(pack.total))
                                        .frame(width: 58)
                                }
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(Theme.dim)
                            }
                            .padding(14)
                            .background(Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Theme.line, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    Text("条文按宋本赵开美翻刻本录入，共 398 条；金匮 22 篇 435 条。\n标记为「已会」的条目会记住，换机重装会清空。")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.dim)
                        .multilineTextAlignment(.center)
                        .padding(.top, 8)
                }
                .padding(16)
            }
            .background(Theme.bg)
            .navigationTitle("背诵")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

struct ProgressBar: View {
    let value: Double
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.card2)
                Capsule().fill(Theme.gold)
                    .frame(width: max(0, min(1, value)) * geo.size.width)
            }
        }
        .frame(height: 4)
    }
}

// MARK: - 背诵列表
struct ReciteList: View {
    @EnvironmentObject var store: Store
    let pack: RecitePack
    @State private var search = ""

    private var filtered: [ReciteSection] {
        let kw = search.trimmingCharacters(in: .whitespaces)
        if kw.isEmpty { return pack.sections }
        return pack.sections.compactMap { sec in
            let hit = sec.entries.filter {
                $0.title.contains(kw) || $0.body.contains(kw) || $0.sub.contains(kw)
            }
            return hit.isEmpty ? nil : ReciteSection(id: sec.id, title: sec.title, entries: hit)
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10, pinnedViews: []) {
                ForEach(filtered) { sec in
                    HStack(spacing: 8) {
                        Text(sec.title)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(Theme.gold)
                        Text("\(sec.entries.count)")
                            .font(.system(size: 11))
                            .foregroundColor(Theme.dim)
                        Spacer()
                    }
                    .padding(.top, 10)

                    ForEach(sec.entries) { e in
                        NavigationLink(destination: ReciteCard(pack: pack, startID: e.id)) {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(e.title)
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundColor(Theme.text)
                                        .lineLimit(1)
                                    Text(e.body)
                                        .font(.system(size: 13))
                                        .foregroundColor(Theme.sub)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer(minLength: 4)
                                if store.progress.recited[pack.prefix + "#" + e.id] == true {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 17))
                                        .foregroundColor(Theme.green)
                                }
                            }
                            .padding(13)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.bg)
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "搜条文、药名、方名")
        .navigationTitle(pack.kind.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 背诵卡片
struct ReciteCard: View {
    @EnvironmentObject var store: Store
    let pack: RecitePack
    @State private var idx = 0
    @State private var hidden = false
    @State private var initialized = false

    private var entries: [ReciteEntry] { pack.allEntries }

    var body: some View {
        VStack(spacing: 0) {
            if entries.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "tray")
                        .font(.system(size: 30))
                        .foregroundColor(Theme.dim)
                    Text("这一类没有内容")
                        .font(.system(size: 14))
                        .foregroundColor(Theme.sub)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
            TabView(selection: $idx) {
                ForEach(Array(entries.enumerated()), id: \.element.id) { i, e in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text(e.tag)
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.gold)
                                    .padding(.horizontal, 9).padding(.vertical, 4)
                                    .background(Theme.goldSoft)
                                    .clipShape(Capsule())
                                Spacer()
                                Text("\(i + 1) / \(entries.count)")
                                    .font(.system(size: 11, design: .rounded))
                                    .foregroundColor(Theme.dim)
                            }

                            Text(e.title)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(Theme.dim)

                            ZStack {
                                if hidden {
                                    VStack(spacing: 10) {
                                        Image(systemName: "eye.slash")
                                            .font(.system(size: 22))
                                            .foregroundColor(Theme.dim)
                                        Text("先在心里默一遍，再点开对")
                                            .font(.system(size: 13))
                                            .foregroundColor(Theme.dim)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 60)
                                } else {
                                    VStack(alignment: .leading, spacing: 14) {
                                        Text(e.body)
                                            .font(.system(size: 21, weight: .regular))
                                            .lineSpacing(9)
                                            .foregroundColor(Theme.text)
                                            .fixedSize(horizontal: false, vertical: true)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                        if !e.sub.isEmpty {
                                            Divider().background(Theme.line)
                                            Text(e.sub)
                                                .font(.system(size: 14))
                                                .lineSpacing(6)
                                                .foregroundColor(Theme.sub)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                }
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .onTapGesture { withAnimation(.easeInOut(duration: 0.15)) { hidden.toggle() } }

                            HStack(spacing: 10) {
                                ThinButton(title: hidden ? "显示原文" : "遮住原文", icon: hidden ? "eye" : "eye.slash") {
                                    withAnimation(.easeInOut(duration: 0.15)) { hidden.toggle() }
                                }
                                Spacer()
                            }
                            Spacer(minLength: 40)
                        }
                        .padding(16)
                    }
                    .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            HStack(spacing: 12) {
                Button {
                    if idx > 0 { withAnimation { idx -= 1 } }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(idx > 0 ? Theme.text : Theme.dim)
                        .frame(width: 52, height: 44)
                        .background(Theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .disabled(idx == 0)

                Button {
                    let e = entries[idx]
                    store.toggleRecited(pack.prefix, e.id)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: store.progress.recited[pack.prefix + "#" + entries[idx].id] == true
                              ? "checkmark.circle.fill" : "circle")
                        Text(store.progress.recited[pack.prefix + "#" + entries[idx].id] == true ? "已会" : "标记为会")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundColor(Theme.bg)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(Theme.gold)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                Button {
                    if idx < entries.count - 1 { withAnimation { idx += 1 } }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(idx < entries.count - 1 ? Theme.text : Theme.dim)
                        .frame(width: 52, height: 44)
                        .background(Theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .disabled(idx >= entries.count - 1)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
            .padding(.top, 6)
            .background(Theme.bg)
            }
        }
        .background(Theme.bg)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard !initialized else { return }
            initialized = true
            if let i = entries.firstIndex(where: { $0.id == startID }) { idx = i }
        }
        .onChange(of: idx) { _ in
            hidden = false
        }
    }

    let startID: String
}
