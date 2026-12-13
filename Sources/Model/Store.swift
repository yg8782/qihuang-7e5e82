import Foundation
import SwiftUI
import Combine

final class Store: ObservableObject {
    // 内容
    @Published var shanghan: [SHItem] = []
    @Published var jingui: [JGItem] = []
    @Published var fangs: [FangItem] = []
    @Published var bencao: [HerbRaw] = []
    @Published var herbCats: [HerbCat] = []
    @Published var fangge: [FangGe] = []
    @Published var courses: [Course] = []
    @Published var plan: [PlanStage] = []
    @Published var quiz: [QuizItem] = []

    // 用户
    @Published var progress = Progress()
    @Published var clips: [LocalClip] = []
    @Published var ready = false

    // 缓存
    private var chapterCache: [(String, [SHItem])] = []
    private var jgChapterCache: [(String, [JGItem])] = []
    private var packCache: [ReciteKind: RecitePack] = [:]

    init() {
        loadContent()
        loadProgress()
        scanClips()
        ready = true
    }

    // MARK: - 读取内置数据
    private func decode<T: Decodable>(_ type: T.Type, _ name: String) -> T? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            print("缺资源: \(name).json")
            return nil
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            print("解码失败 \(name): \(error)")
            return nil
        }
    }

    private func loadContent() {
        shanghan = decode([SHItem].self, "shanghan") ?? []
        jingui = decode([JGItem].self, "jingui") ?? []
        fangs = decode([FangItem].self, "fang") ?? []
        bencao = decode([HerbRaw].self, "bencao") ?? []
        herbCats = decode([HerbCat].self, "herbs") ?? []
        fangge = decode([FangGe].self, "fangge") ?? []
        courses = decode([Course].self, "courses") ?? []
        plan = decode([PlanStage].self, "plan") ?? []
        quiz = decode([QuizItem].self, "quiz") ?? []
    }

    // MARK: - 分组
    var shanghanChapters: [(String, [SHItem])] {
        if !chapterCache.isEmpty { return chapterCache }
        var order: [String] = []
        var map: [String: [SHItem]] = [:]
        for it in shanghan {
            if map[it.chap] == nil { order.append(it.chap) }
            map[it.chap, default: []].append(it)
        }
        chapterCache = order.map { ($0, map[$0] ?? []) }
        return chapterCache
    }

    var jinguiChapters: [(String, [JGItem])] {
        if !jgChapterCache.isEmpty { return jgChapterCache }
        var order: [String] = []
        var map: [String: [JGItem]] = [:]
        for it in jingui {
            if map[it.chap] == nil { order.append(it.chap) }
            map[it.chap, default: []].append(it)
        }
        jgChapterCache = order.map { ($0, map[$0] ?? []) }
        return jgChapterCache
    }

    // MARK: - 进度存取
    private var progressURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("progress.json")
    }

    private func loadProgress() {
        guard let data = try? Data(contentsOf: progressURL),
              let p = try? JSONDecoder().decode(Progress.self, from: data) else { return }
        progress = p
        rollDayIfNeeded()
    }

    func saveProgress() {
        do {
            let data = try JSONEncoder().encode(progress)
            try data.write(to: progressURL, options: .atomic)
        } catch {
            print("进度保存失败: \(error)")
        }
    }

    private func todayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    func rollDayIfNeeded() {
        let t = todayKey()
        if progress.lastQuizDay != t {
            progress.lastQuizDay = t
            progress.dailyCount = 0
        }
    }

    // MARK: - 背诵标记
    func key(_ prefix: String, _ id: String) -> String { prefix + "#" + id }

    func isRecited(_ prefix: String, _ id: String) -> Bool {
        progress.recited[key(prefix, id)] ?? false
    }

    func toggleRecited(_ prefix: String, _ id: String) {
        let k = key(prefix, id)
        progress.recited[k] = !(progress.recited[k] ?? false)
        saveProgress()
    }

    func recitedCount(_ prefix: String, total: Int, ids: [String]) -> Int {
        ids.reduce(0) { $0 + (progress.recited[key(prefix, $1)] == true ? 1 : 0) }
    }

    // MARK: - 刷题
    func submit(_ item: QuizItem, choice: Int) {
        progress.answered += 1
        progress.dailyCount += 1
        if choice == item.a {
            progress.correct += 1
            progress.wrongIDs.removeAll { $0 == item.id }
        } else {
            if !progress.wrongIDs.contains(item.id) {
                progress.wrongIDs.append(item.id)
            }
        }
        saveProgress()
    }

    var wrongItems: [QuizItem] {
        let set = Set(progress.wrongIDs)
        return quiz.filter { set.contains($0.id) }
    }

    var accuracy: Double {
        progress.answered == 0 ? 0 : Double(progress.correct) / Double(progress.answered)
    }

    // MARK: - 本地视频
    var mediaDir: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Media", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    func scanClips() {
        let dir = mediaDir
        let keys: [URLResourceKey] = [.fileSizeKey, .isRegularFileKey]
        guard let list = try? FileManager.default.contentsOfDirectory(
            at: dir, includingPropertiesForKeys: keys) else {
            clips = []
            return
        }
        var out: [LocalClip] = []
        for u in list {
            let v = try? u.resourceValues(forKeys: Set(keys))
            let size = Int64(v?.fileSize ?? 0)
            out.append(LocalClip(file: u.lastPathComponent, size: size))
        }
        clips = out.sorted { $0.file.localizedStandardCompare($1.file) == .orderedAscending }
    }

    func importClip(from url: URL) -> String? {
        let gotAccess = url.startAccessingSecurityScopedResource()
        defer { if gotAccess { url.stopAccessingSecurityScopedResource() } }
        let name = url.lastPathComponent
        let dest = mediaDir.appendingPathComponent(name)
        do {
            if FileManager.default.fileExists(atPath: dest.path) {
                try FileManager.default.removeItem(at: dest)
            }
            try FileManager.default.copyItem(at: url, to: dest)
            scanClips()
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    func deleteClip(_ item: LocalClip) {
        let u = mediaDir.appendingPathComponent(item.file)
        try? FileManager.default.removeItem(at: u)
        scanClips()
    }

    func clipURL(_ item: LocalClip) -> URL {
        mediaDir.appendingPathComponent(item.file)
    }
}
