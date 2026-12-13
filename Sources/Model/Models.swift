import Foundation

// MARK: - 伤寒论条文
struct SHItem: Codable, Identifiable {
    let no: Int
    let chap: String
    let text: String
    var id: Int { no }
}

// MARK: - 金匮要略条文
struct JGItem: Codable, Identifiable {
    let no: String
    let chap: String
    let text: String
    var id: String { no }
}

// MARK: - 方剂
struct FangItem: Codable, Identifiable {
    let name: String
    let src: String
    let comp: String
    let usage: String
    var id: String { name }
}

// MARK: - 药（本经原文）
struct HerbRaw: Codable, Identifiable {
    let name: String
    let text: String
    var id: String { name }
}

// MARK: - 中药功效
struct HerbItem: Codable, Identifiable {
    let n: String
    let e: String
    let u: String
    var id: String { n }
}

struct HerbCat: Codable, Identifiable {
    let cat: String
    let items: [HerbItem]
    var id: String { cat }
}

// MARK: - 方歌
struct FangGe: Codable, Identifiable {
    let n: String
    let s: String
    var id: String { n }
}

// MARK: - 课程
struct Course: Codable, Identifiable {
    let t: String
    let p: String
    let c: String
    let ep: String
    let d: String
    let ch: [String]
    let kw: String
    let bili: String
    let yt: String
    var id: String { t }
}

// MARK: - 学习计划
struct PlanStage: Codable, Identifiable {
    let stage: String
    let goal: String
    let items: [String]
    var id: String { stage }
}

// MARK: - 题库
struct QuizItem: Codable, Identifiable {
    let s: String
    let q: String
    let o: [String]
    let a: Int
    let e: String
    var id: String { s + "|" + q }
}

// MARK: - 本地视频
struct LocalClip: Codable, Identifiable, Hashable {
    /// 相对「视频」目录的路径，带子文件夹，例如「倪海厦/人纪-针灸/01.mp4」
    let rel: String
    let size: Int64

    var id: String { rel }

    /// 不含扩展名的文件名
    var title: String {
        (((rel as NSString).lastPathComponent) as NSString).deletingPathExtension
    }

    /// 所在文件夹（相对路径），根目录为空串
    var folder: String {
        let d = (rel as NSString).deletingLastPathComponent
        return d == "." ? "" : d
    }

    var ext: String { (rel as NSString).pathExtension.lowercased() }

    /// 文件夹第一段 = 课程 / 系列名。用户按课程建文件夹，这里就自动成组
    var group: String {
        let f = folder
        if f.isEmpty { return "未分类" }
        return f.split(separator: "/").first.map(String.init) ?? f
    }

    /// 排序用：文件夹在前，同文件夹内按文件名自然序（01、02、10 不会乱）
    static func naturalSort(_ a: LocalClip, _ b: LocalClip) -> Bool {
        if a.folder != b.folder { return a.folder.localizedStandardCompare(b.folder) == .orderedAscending }
        return a.title.localizedStandardCompare(b.title) == .orderedAscending
    }
}

// MARK: - 学习进度
struct Progress: Codable {
    var recited: [String: Bool] = [:]      // 背诵掌握标记
    var wrongIDs: [String] = []            // 错题
    var answered: Int = 0
    var correct: Int = 0
    var lastQuizDay: String = ""           // 最近一次刷题日期
    var dailyCount: Int = 0
    var stars: [String] = []               // 收藏课程
    var videoPos: [String: Double] = [:]    // 本地视频看到第几秒
    var videoSeenAt: [String: Double] = [:] // 本地视频最近观看时间（时间戳）

    init() {}

    /// 逐字段容错：以后往里加字段，旧的进度文件照样读得进来。
    /// 以前是整份 decode，多一个字段就整份失败 → 用户的背诵标记和错题全清空。
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        recited = (try? c.decode([String: Bool].self, forKey: .recited)) ?? [:]
        wrongIDs = (try? c.decode([String].self, forKey: .wrongIDs)) ?? []
        answered = (try? c.decode(Int.self, forKey: .answered)) ?? 0
        correct = (try? c.decode(Int.self, forKey: .correct)) ?? 0
        lastQuizDay = (try? c.decode(String.self, forKey: .lastQuizDay)) ?? ""
        dailyCount = (try? c.decode(Int.self, forKey: .dailyCount)) ?? 0
        stars = (try? c.decode([String].self, forKey: .stars)) ?? []
        videoPos = (try? c.decode([String: Double].self, forKey: .videoPos)) ?? [:]
        videoSeenAt = (try? c.decode([String: Double].self, forKey: .videoSeenAt)) ?? [:]
    }
}
