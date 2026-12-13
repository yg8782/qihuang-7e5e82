import SwiftUI

// MARK: - 刷题首页
struct QuizHomeView: View {
    @EnvironmentObject var store: Store
    @State private var subject = "全部"
    @State private var count = 10
    @State private var go = false

    private var subjects: [String] {
        var order: [String] = ["全部"]
        var seen = Set<String>()
        for q in store.quiz where !seen.contains(q.s) {
            seen.insert(q.s); order.append(q.s)
        }
        return order
    }

    private var pool: [QuizItem] {
        subject == "全部" ? store.quiz : store.quiz.filter { $0.s == subject }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    statCard
                    subjectPicker
                    countPicker
                    startButton
                    wrongEntry
                    Text("题目按中医执业助理医师考试大纲考点自编，用于练手和查漏，非历年真题。")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.dim)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
            }
            .background(Theme.bg)
            .navigationTitle("刷题")
            .navigationDestination(isPresented: $go) {
                QuizSession(items: Array(pool.shuffled().prefix(min(count, max(pool.count, 1)))))
            }
        }
    }

    private var statCard: some View {
        HStack(spacing: 0) {
            VStack(spacing: 6) {
                Text("\(store.progress.answered)")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundColor(Theme.text)
                Text("累计做题").font(.system(size: 11)).foregroundColor(Theme.dim)
            }.frame(maxWidth: .infinity)
            Rectangle().fill(Theme.line).frame(width: 1, height: 30)
            VStack(spacing: 6) {
                Text(store.progress.answered == 0 ? "—" : String(format: "%.0f%%", store.accuracy * 100))
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundColor(Theme.gold)
                Text("正确率").font(.system(size: 11)).foregroundColor(Theme.dim)
            }.frame(maxWidth: .infinity)
            Rectangle().fill(Theme.line).frame(width: 1, height: 30)
            VStack(spacing: 6) {
                Text("\(store.wrongItems.count)")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundColor(Theme.red)
                Text("错题").font(.system(size: 11)).foregroundColor(Theme.dim)
            }.frame(maxWidth: .infinity)
        }
        .padding(.vertical, 16)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var subjectPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "选科目", sub: "共 \(pool.count) 题")
            FlowLayout(spacing: 8) {
                ForEach(subjects, id: \.self) { s in
                    Button { subject = s } label: {
                        Pill(text: s + (s == "全部" ? "" : " \(countOf(s))"), active: subject == s)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func countOf(_ s: String) -> Int {
        store.quiz.filter { $0.s == s }.count
    }

    private var countPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "这组做几题")
            HStack(spacing: 10) {
                ForEach([10, 20, 50], id: \.self) { n in
                    Button { count = n } label: {
                        Text("\(n) 题").font(.system(size: 14, weight: count == n ? .semibold : .regular))
                            .foregroundColor(count == n ? Theme.bg : Theme.text)
                            .frame(maxWidth: .infinity).frame(height: 42)
                            .background(count == n ? Theme.gold : Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var startButton: some View {
        Button {
            if !pool.isEmpty { go = true }
        } label: {
            Text(pool.isEmpty ? "这个科目还没有题" : "开始 · \(min(count, pool.count)) 题")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Theme.bg)
                .frame(maxWidth: .infinity).frame(height: 50)
                .background(pool.isEmpty ? Theme.card2 : Theme.gold)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(pool.isEmpty)
    }

    private var wrongEntry: some View {
        NavigationLink(destination: WrongBookView()) {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(Theme.red)
                VStack(alignment: .leading, spacing: 3) {
                    Text("错题本")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(Theme.text)
                    Text("做错的题会攒在这里，答对后自动移出")
                        .font(.system(size: 11.5))
                        .foregroundColor(Theme.dim)
                }
                Spacer()
                Text("\(store.wrongItems.count)")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundColor(Theme.red)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Theme.dim)
            }
            .padding(15)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 简单流式布局
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? 360
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > maxW && x > 0 {
                x = 0; y += rowH + spacing; rowH = 0
            }
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
        return CGSize(width: maxW, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x + s.width > bounds.maxX && x > bounds.minX {
                x = bounds.minX; y += rowH + spacing; rowH = 0
            }
            v.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(s))
            x += s.width + spacing
            rowH = max(rowH, s.height)
        }
    }
}

// MARK: - 做题
struct QuizSession: View {
    @EnvironmentObject var store: Store
    let items: [QuizItem]

    @State private var idx = 0
    @State private var chosen: Int? = nil
    @State private var right = 0
    @State private var wrong = 0
    @State private var finished = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            if finished || items.isEmpty {
                resultView
            } else {
                questionView
            }
        }
        .background(Theme.bg)
        .navigationBarTitleDisplayMode(.inline)
        .navigationTitle(finished ? "成绩" : "第 \(idx + 1)/\(items.count) 题")
    }

    private var questionView: some View {
        let item = items[idx]
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    Text(item.s)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Theme.gold)
                        .padding(.horizontal, 9).padding(.vertical, 4)
                        .background(Theme.goldSoft)
                        .clipShape(Capsule())
                    Spacer()
                    Text("答对 \(right) · 答错 \(wrong)")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundColor(Theme.dim)
                }

                Text(item.q)
                    .font(.system(size: 17, weight: .medium))
                    .lineSpacing(5)
                    .foregroundColor(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 2)

                ForEach(Array(item.o.enumerated()), id: \.offset) { i, opt in
                    optionRow(i, opt, item)
                }

                if let c = chosen {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: c == item.a ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundColor(c == item.a ? Theme.green : Theme.red)
                            Text(c == item.a ? "答对了" : "答错了，正确答案是 \(letters[item.a])")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(c == item.a ? Theme.green : Theme.red)
                        }
                        Text(item.e)
                            .font(.system(size: 13.5))
                            .lineSpacing(5)
                            .foregroundColor(Theme.sub)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))

                    Button {
                        next()
                    } label: {
                        Text(idx == items.count - 1 ? "看成绩" : "下一题")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Theme.bg)
                            .frame(maxWidth: .infinity).frame(height: 48)
                            .background(Theme.gold)
                            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
    }

    private let letters = ["A", "B", "C", "D", "E"]

    private func optionRow(_ i: Int, _ opt: String, _ item: QuizItem) -> some View {
        let picked = chosen == i
        let isAnswer = i == item.a
        var bg = Theme.card
        var border = Theme.line
        var fg = Theme.text
        if let c = chosen {
            if isAnswer { bg = Theme.green.opacity(0.14); border = Theme.green.opacity(0.5); fg = Theme.green }
            else if picked && c != item.a { bg = Theme.red.opacity(0.14); border = Theme.red.opacity(0.5); fg = Theme.red }
        }
        return Button {
            guard chosen == nil else { return }
            chosen = i
            store.submit(item, choice: i)
            if i == item.a { right += 1 } else { wrong += 1 }
        } label: {
            HStack(alignment: .top, spacing: 11) {
                Text(letters[i])
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundColor(fg)
                    .frame(width: 22, height: 22)
                    .background(fg.opacity(0.14))
                    .clipShape(Circle())
                Text(opt)
                    .font(.system(size: 14.5))
                    .foregroundColor(fg)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(bg)
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous)
                .stroke(border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func next() {
        if idx == items.count - 1 {
            finished = true
        } else {
            idx += 1
            chosen = nil
        }
    }

    private var resultView: some View {
        VStack(spacing: 18) {
            Spacer()
            ZStack {
                Circle().stroke(Theme.card2, lineWidth: 10).frame(width: 150, height: 150)
                Circle()
                    .trim(from: 0, to: items.isEmpty ? 0 : CGFloat(right) / CGFloat(items.count))
                    .stroke(Theme.gold, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 150, height: 150)
                VStack(spacing: 4) {
                    Text(String(format: "%.0f%%", items.isEmpty ? 0 : Double(right) / Double(items.count) * 100))
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundColor(Theme.text)
                    Text("\(right)/\(items.count)")
                        .font(.system(size: 12, design: .rounded))
                        .foregroundColor(Theme.dim)
                }
            }
            Text(right == items.count ? "全对，这科可以过" : (wrong > items.count / 2 ? "错的这几道，回去补一下那块" : "不错，错的都进错题本了"))
                .font(.system(size: 14))
                .foregroundColor(Theme.sub)

            VStack(spacing: 10) {
                GoldButton(title: "再来一组", icon: "arrow.clockwise") {
                    idx = 0; chosen = nil; right = 0; wrong = 0; finished = false
                }
                ThinButton(title: "返回", icon: "chevron.left") { dismiss() }
            }
            .padding(.top, 8)
            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .background(Theme.bg)
    }
}

// MARK: - 错题本
struct WrongBookView: View {
    @EnvironmentObject var store: Store
    @State private var idx = 0

    var body: some View {
        Group {
            if store.wrongItems.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 40))
                        .foregroundColor(Theme.green.opacity(0.7))
                    Text("错题本是空的")
                        .font(.system(size: 15))
                        .foregroundColor(Theme.sub)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.bg)
            } else {
                QuizSession(items: store.wrongItems)
            }
        }
        .navigationTitle("错题本")
        .navigationBarTitleDisplayMode(.inline)
    }
}
