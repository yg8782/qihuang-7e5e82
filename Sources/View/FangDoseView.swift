import SwiftUI

// MARK: - 方剂剂量图
/// 每味药一条：长度按克数比例，颜色按药性分类。
/// 两套折算可切：汉制（考证 1 两 ≈ 15.6g）/ 今制（教材习惯 1 两 ≈ 3g）。
struct FangDiagramView: View {
    @EnvironmentObject var store: Store
    let name: String

    @State private var useHan = true
    @State private var selected: String?

    private var fang: FangDose? {
        store.fangDose.first { $0.n == name }
    }

    private var items: [DoseItem] { fang?.items ?? [] }

    private func grams(_ d: DoseItem) -> Double {
        guard let h = d.han else { return 0 }
        if useHan { return h }
        return d.jin ?? 0
    }

    private var maxG: Double {
        max(1, items.map { grams($0) }.max() ?? 1)
    }

    private var totalG: Double {
        items.reduce(0) { $0 + grams($1) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                head
                unitSwitch
                if items.isEmpty {
                    GoldCard {
                        Text("这首方的组成原文是散在条文里的，没有独立分量，看图解页的条文即可。")
                            .font(.system(size: 13))
                            .foregroundColor(Theme.sub)
                    }
                } else {
                    doseList
                    footNote
                }
                if let f = fang, !f.usage.isEmpty { usageBox(f.usage) }
            }
            .padding(16)
        }
        .background(Theme.bg)
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var head: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(name)
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(Theme.text)
                if let f = fang {
                    Text(f.src)
                        .font(.system(size: 11))
                        .foregroundColor(Theme.gold)
                        .padding(.horizontal, 7).padding(.vertical, 2)
                        .background(Theme.goldSoft)
                        .clipShape(Capsule())
                }
                Spacer()
            }
            HStack(spacing: 14) {
                stat("\(items.count)", "味药")
                if totalG > 0 {
                    stat(String(format: "%.0f g", totalG), useHan ? "汉制总量" : "今制总量")
                }
            }
        }
    }

    private func stat(_ big: String, _ small: String) -> some View {
        HStack(spacing: 5) {
            Text(big)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(Theme.gold)
            Text(small)
                .font(.system(size: 11))
                .foregroundColor(Theme.dim)
        }
    }

    private var unitSwitch: some View {
        HStack(spacing: 8) {
            seg("汉制 1两≈15.6g", on: useHan) { useHan = true }
            seg("今制 1两≈3g", on: !useHan) { useHan = false }
            Spacer()
        }
    }

    private func seg(_ t: String, on: Bool, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            Text(t)
                .font(.system(size: 11, weight: on ? .semibold : .regular))
                .foregroundColor(on ? Theme.bg : Theme.sub)
                .padding(.horizontal, 11).padding(.vertical, 6)
                .background(on ? Theme.gold : Theme.card2)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private var doseList: some View {
        VStack(spacing: 9) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, d in
                row(d)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func row(_ d: DoseItem) -> some View {
        let g = grams(d)
        let ratio = g > 0 ? max(0.06, g / maxG) : 0.1
        let tint = FangColor.tint(d.cat)
        let isOn = selected == d.h

        return Button {
            selected = (selected == d.h) ? nil : d.h
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .center, spacing: 10) {
                    Text(d.h)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(Theme.text)
                        .frame(width: 62, alignment: .leading)
                        .lineLimit(1)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Theme.bg2)
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(tint.opacity(0.85))
                                .frame(width: max(8, geo.size.width * ratio))
                        }
                    }
                    .frame(height: 15)

                    VStack(alignment: .trailing, spacing: 1) {
                        Text(d.raw)
                            .font(.system(size: 11))
                            .foregroundColor(Theme.sub)
                        if g > 0 {
                            Text(String(format: "%.1f g", g))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(tint)
                        } else {
                            Text("按原量")
                                .font(.system(size: 10))
                                .foregroundColor(Theme.dim)
                        }
                    }
                    .frame(width: 58, alignment: .trailing)
                }

                if isOn {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(d.cat)\(d.eff.isEmpty ? "" : " · \(d.eff)")")
                            .font(.system(size: 11))
                            .foregroundColor(Theme.sub)
                        if !d.note.isEmpty {
                            Text("原注：\(d.note)")
                                .font(.system(size: 10))
                                .foregroundColor(Theme.dim)
                        }
                        if let h = d.han, let j = d.jin {
                            Text(String(format: "汉制 %.1f g · 今制 %.1f g", h, j))
                                .font(.system(size: 10))
                                .foregroundColor(Theme.dim)
                        }
                    }
                    .padding(.leading, 72)
                    .padding(.top, 2)
                }
            }
            .padding(.vertical, 3)
        }
        .buttonStyle(.plain)
    }

    private var footNote: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("折算说明")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Theme.dim)
            Text("汉制按柯雪帆考证：1 斤 = 250g，1 两 = 15.625g，1 两 = 24 铢，1 分 = 3.9g。今制按教材临床习惯：1 两 ≈ 3g。枚、个按单枚估重；升、合是容量，不硬折克重。")
                .font(.system(size: 10))
                .foregroundColor(Theme.dim)
                .lineSpacing(3)
        }
    }

    private func usageBox(_ u: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("煎服法（原文）")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Theme.gold)
            Text(u)
                .font(.system(size: 13))
                .foregroundColor(Theme.sub)
                .lineSpacing(6)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - 药性配色
enum FangColor {
    static func tint(_ cat: String) -> Color {
        switch cat {
        case "解表": return Color(red: 0.42, green: 0.72, blue: 0.62)
        case "清热": return Color(red: 0.42, green: 0.62, blue: 0.82)
        case "温里": return Color(red: 0.85, green: 0.52, blue: 0.35)
        case "补益": return Color(red: 0.80, green: 0.65, blue: 0.35)
        case "利水": return Color(red: 0.38, green: 0.68, blue: 0.75)
        case "攻下": return Color(red: 0.62, green: 0.45, blue: 0.75)
        case "理气": return Color(red: 0.72, green: 0.72, blue: 0.40)
        case "活血": return Color(red: 0.80, green: 0.42, blue: 0.45)
        case "收涩": return Color(red: 0.68, green: 0.55, blue: 0.42)
        case "安神": return Color(red: 0.58, green: 0.55, blue: 0.80)
        case "祛湿": return Color(red: 0.55, green: 0.62, blue: 0.45)
        default: return Color(red: 0.55, green: 0.55, blue: 0.55)
        }
    }
}

// MARK: - 方剂目录（按出处分组）
struct FangDoseList: View {
    @EnvironmentObject var store: Store
    @State private var search = ""

    private var groups: [(String, [FangDose])] {
        let kw = search.trimmingCharacters(in: .whitespaces)
        let base = kw.isEmpty ? store.fangDose : store.fangDose.filter {
            $0.n.contains(kw) || $0.items.contains { $0.h.contains(kw) }
        }
        var order: [String] = []
        var map: [String: [FangDose]] = [:]
        for f in base {
            let k = f.src.isEmpty ? "其它" : f.src
            if map[k] == nil { order.append(k) }
            map[k, default: []].append(f)
        }
        return order.map { ($0, map[$0] ?? []) }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                ForEach(groups, id: \.0) { src, list in
                    HStack(spacing: 8) {
                        Rectangle().fill(Theme.gold).frame(width: 3, height: 13)
                            .clipShape(Capsule())
                        Text(src).font(.system(size: 13, weight: .semibold)).foregroundColor(Theme.text)
                        Text("\(list.count)").font(.system(size: 11)).foregroundColor(Theme.dim)
                        Spacer()
                    }
                    .padding(.top, 8)

                    ForEach(list) { f in
                        NavigationLink(destination: FangDiagramView(name: f.n)) {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(f.n)
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundColor(Theme.text)
                                    Text(f.items.isEmpty ? f.comp : f.items.map { $0.h }.joined(separator: " · "))
                                        .font(.system(size: 11))
                                        .foregroundColor(Theme.sub)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer(minLength: 4)
                                if !f.items.isEmpty {
                                    Text("\(f.items.count) 味")
                                        .font(.system(size: 10))
                                        .foregroundColor(Theme.gold)
                                }
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 11))
                                    .foregroundColor(Theme.dim)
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
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "搜方名、药名")
        .navigationTitle("方剂剂量图")
        .navigationBarTitleDisplayMode(.inline)
    }
}
