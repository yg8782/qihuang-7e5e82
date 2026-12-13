import Foundation
import SwiftUI
import Combine

/// 这一版到底链没链上播放内核——自检日志里要能看见，别靠猜
enum KernelFlag {
    static var name: String {
        #if canImport(Libmpv)
        return "libmpv"
        #elseif canImport(MPVKit)
        return "mpvkit"
        #else
        return "none"
        #endif
    }
}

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
    @Published var diagSH: [DiagItem] = []
    @Published var diagJG: [DiagItem] = []
    @Published var diagOverview: [DiagOverview] = []
    @Published var fangDose: [FangDose] = []

    // 用户
    @Published var progress = Progress()
    @Published var clips: [LocalClip] = []
    @Published var ready = false

    // 缓存
    private var chapterCache: [(String, [SHItem])] = []
    private var jgChapterCache: [(String, [JGItem])] = []
    var packCache: [ReciteKind: RecitePack] = [:]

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
        diagSH = decode([DiagItem].self, "diagram_sh") ?? []
        diagJG = decode([DiagItem].self, "diagram_jg") ?? []
        diagOverview = decode([DiagOverview].self, "diagram_overview") ?? []
        fangDose = decode([FangDose].self, "fang_dose") ?? []
        writeBootLog("data_loaded=1")
    }

    // MARK: - 启动自检（云端模拟器读这个文件核对）
    private func writeBootLog(_ extra: String) {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let url = dir.appendingPathComponent("boot.log")
        var lines = [
            "time=\(Date())",
            "shanghan=\(shanghan.count)",
            "jingui=\(jingui.count)",
            "fang=\(fangs.count)",
            "herbcat=\(herbCats.count)",
            "herb=\(herbCats.reduce(0) { $0 + $1.items.count })",
            "fangge=\(fangge.count)",
            "courses=\(courses.count)",
            "plan=\(plan.count)",
            "quiz=\(quiz.count)",
            "bencao=\(bencao.count)",
            "diag_sh=\(diagSH.count)",
            "diag_jg=\(diagJG.count)",
            "diag_gang=\(diagOverview.reduce(0) { $0 + $1.gang.count })",
            "dose=\(fangDose.count)",
            "dose_items=\(fangDose.reduce(0) { $0 + $1.items.count })",
            "shanghan_chap=\(shanghanChapters.count)",
            "jingui_chap=\(jinguiChapters.count)",
            "kernel=\(KernelFlag.name)"
        ]
        lines.append(extra)
        try? lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
    }

    /// 界面真正起来了才写这一行；模拟器上没这一行就说明 UI 崩了
    func markUIReady() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let url = dir.appendingPathComponent("boot.log")
        let prev = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        try? (prev + "\nui_ready=1").write(to: url, atomically: true, encoding: .utf8)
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

    /// 认得的视频 / 音频封装。mpv 内核全吃，列在这里的是「扫进来」的范围
    static let videoExts: Set<String> = [
        "mp4","mov","m4v","mkv","avi","rmvb","rm","flv","wmv","ts","m2ts","mts",
        "webm","mpg","mpeg","3gp","ogv","vob","asf","f4v","divx","dat","iso",
        "mp3","m4a","aac","flac","wav","opus","ogg","wma","ape"
    ]

    /// 用户放视频的地方。开了文件共享，所以在「文件 → 我的 iPad → 岐黄 → 视频」里
    /// 直接拖文件夹进来就行，不用在 App 里一个个导。
    var mediaDir: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("视频", isDirectory: true)
        let fm = FileManager.default
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        migrateLegacyMedia(into: dir)
        return dir
    }

    /// 旧版把文件放在 Documents/Media，直接扫不到了。第一次进来整份搬过来，
    /// 用户升级完之后原来的片子还在。
    private func migrateLegacyMedia(into dir: URL) {
        let fm = FileManager.default
        let legacy = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Media", isDirectory: true)
        guard fm.fileExists(atPath: legacy.path) else { return }
        let items = (try? fm.contentsOfDirectory(at: legacy, includingPropertiesForKeys: nil)) ?? []
        for u in items {
            let dest = dir.appendingPathComponent(u.lastPathComponent)
            if !fm.fileExists(atPath: dest.path) {
                try? fm.moveItem(at: u, to: dest)
            }
        }
        try? fm.removeItem(at: legacy)
    }

    /// 递归扫「视频」目录下所有层级，按文件夹自动成组
    func scanClips() {
        let fm = FileManager.default
        let root = mediaDir
        let keys: [URLResourceKey] = [.fileSizeKey, .isRegularFileKey, .isDirectoryKey]
        guard let en = fm.enumerator(at: root, includingPropertiesForKeys: keys,
                                     options: [.skipsHiddenFiles]) else {
            clips = []
            return
        }
        var out: [LocalClip] = []
        let rootPath = root.standardizedFileURL.path
        for case let u as URL in en {
            let v = try? u.resourceValues(forKeys: Set(keys))
            guard v?.isRegularFile == true else { continue }
            let ext = u.pathExtension.lowercased()
            guard Self.videoExts.contains(ext) else { continue }
            let full = u.standardizedFileURL.path
            var rel = full.hasPrefix(rootPath) ? String(full.dropFirst(rootPath.count)) : u.lastPathComponent
            if rel.hasPrefix("/") { rel.removeFirst() }
            out.append(LocalClip(rel: rel, size: Int64(v?.fileSize ?? 0)))
        }
        clips = out.sorted(by: LocalClip.naturalSort)
        writeBootLog("data_loaded=1\nclips=\(clips.count)\nvideo_ext=\(Self.videoExts.count)")
    }

    /// 按课程 / 系列分组
    var clipGroups: [(name: String, items: [LocalClip])] {
        var order: [String] = []
        var map: [String: [LocalClip]] = [:]
        for c in clips {
            if map[c.group] == nil { order.append(c.group) }
            map[c.group, default: []].append(c)
        }
        return order.map { (name: $0, items: map[$0] ?? []) }
    }

    /// 这个课程名下有没有本地文件（课程页据此显示「本地已有」）
    func clipCount(courseTitle: String) -> Int {
        clips.filter { $0.group.contains(courseTitle) || courseTitle.contains($0.group) }.count
    }

    func clips(inCourse title: String) -> [LocalClip] {
        clips.filter { $0.group.contains(title) || title.contains($0.group) }
    }

    /// 导入（支持多选、也支持整个文件夹）。大文件复制走后台，别把界面按死。
    @discardableResult
    func importClips(from urls: [URL]) -> String? {
        let fm = FileManager.default
        let dest = mediaDir
        var firstError: String?
        for u in urls {
            let gotAccess = u.startAccessingSecurityScopedResource()
            defer { if gotAccess { u.stopAccessingSecurityScopedResource() } }

            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: u.path, isDirectory: &isDir) else { continue }

            if isDir.boolValue {
                // 整个文件夹拖进来：保留里面的层级
                let name = u.lastPathComponent
                let target = dest.appendingPathComponent(name, isDirectory: true)
                do {
                    if fm.fileExists(atPath: target.path) { try fm.removeItem(at: target) }
                    try fm.copyItem(at: u, to: target)
                } catch {
                    firstError = firstError ?? error.localizedDescription
                }
            } else {
                let target = dest.appendingPathComponent(u.lastPathComponent)
                do {
                    if fm.fileExists(atPath: target.path) { try fm.removeItem(at: target) }
                    try fm.copyItem(at: u, to: target)
                } catch {
                    firstError = firstError ?? error.localizedDescription
                }
            }
        }
        scanClips()
        return firstError
    }

    func deleteClip(_ item: LocalClip) {
        try? FileManager.default.removeItem(at: clipURL(item))
        progress.videoPos.removeValue(forKey: item.rel)
        progress.videoSeenAt.removeValue(forKey: item.rel)
        saveProgress()
        scanClips()
    }

    func clipURL(_ item: LocalClip) -> URL {
        mediaDir.appendingPathComponent(item.rel)
    }

    // MARK: - 播放进度

    /// 上次看到第几秒（没看过返回 0）
    func videoPos(_ item: LocalClip) -> Double {
        progress.videoPos[item.rel] ?? 0
    }

    /// 在线流的进度（键是 "online:系列/集号"）
    func posFor(_ key: String) -> Double {
        progress.videoPos[key] ?? 0
    }

    func savePos(_ key: String, _ seconds: Double) {
        let dur = max(1, seconds)
        progress.videoPos[key] = dur
        progress.videoSeenAt[key] = Date().timeIntervalSince1970
        saveProgress()
    }

    func saveVideoPos(_ item: LocalClip, _ seconds: Double) {
        let dur = max(1, seconds)
        progress.videoPos[item.rel] = dur
        progress.videoSeenAt[item.rel] = Date().timeIntervalSince1970
        saveProgress()
    }

    /// 看完的比例 0…1（列表上那条细进度条用）
    func videoWatched(_ item: LocalClip, duration: Double) -> Double {
        guard duration > 1 else { return 0 }
        return min(1, max(0, videoPos(item) / duration))
    }

    /// 最近在看的（按观看时间倒序）
    var recentClips: [LocalClip] {
        clips.filter { progress.videoSeenAt[$0.rel] != nil }
            .sorted { (progress.videoSeenAt[$0.rel] ?? 0) > (progress.videoSeenAt[$1.rel] ?? 0) }
    }

    /// 本地视频总占用
    var clipsTotalSize: Int64 {
        clips.reduce(0) { $0 + $1.size }
    }
}
