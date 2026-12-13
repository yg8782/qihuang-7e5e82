import Foundation

/// 岐黄自己的轻量留痕：内核起播、首帧、失败这些关键点写一行，
/// 出问题能对得上时间线，也不会把用户的「文件」目录刷满。
///
/// 落两处：
/// · Caches/qh-trace.log —— 自检脚本读这份
/// · Documents/岐黄-诊断日志.txt —— 「文件」App 里能看到，用户直接发过来
enum QHTrace {

    private static let fileQ = DispatchQueue(label: "qh.trace.file")
    private static let maxBytes = 192 * 1024

    private static let stamp: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MM-dd HH:mm:ss.SSS"
        return f
    }()

    static var cacheURL: URL? {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
            .appendingPathComponent("qh-trace.log")
    }

    static var publicURL: URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
            .appendingPathComponent("岐黄-诊断日志.txt")
    }

    static func mark(_ tag: String, _ detail: String = "") {
        let line = "[\(stamp.string(from: Date()))] \(tag)\(detail.isEmpty ? "" : " · \(detail)")\n"
        fileQ.async {
            for url in [cacheURL, publicURL].compactMap({ $0 }) {
                append(line, to: url)
            }
        }
    }

    private static func append(_ line: String, to url: URL) {
        let fm = FileManager.default
        if let size = try? fm.attributesOfItem(atPath: url.path)[.size] as? Int, size > maxBytes {
            try? fm.removeItem(at: url)
        }
        guard let data = line.data(using: .utf8) else { return }
        if !fm.fileExists(atPath: url.path) {
            try? data.write(to: url)
            return
        }
        if let h = try? FileHandle(forWritingTo: url) {
            defer { try? h.close() }
            try? h.seekToEnd()
            try? h.write(contentsOf: data)
        }
    }

    /// 自检用：把日志读出来
    static func tail(_ lines: Int = 40) -> String {
        guard let url = cacheURL, let text = try? String(contentsOf: url, encoding: .utf8) else { return "" }
        let all = text.split(separator: "\n")
        return all.suffix(lines).joined(separator: "\n")
    }
}
