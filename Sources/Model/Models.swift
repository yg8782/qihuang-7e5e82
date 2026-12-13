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
    let file: String
    let size: Int64
    var id: String { file }
    var title: String {
        (file as NSString).deletingPathExtension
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
}
