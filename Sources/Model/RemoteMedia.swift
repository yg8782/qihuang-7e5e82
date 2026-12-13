import Foundation

// MARK: - 在线课程视频（不下载，点开就播）

/// 一集
struct RemoteEpisode: Codable, Identifiable, Hashable {
    /// 集号，同时也是服务器上的文件名（"01" → 01.mp4）
    let n: String
    /// 标题（没有就显示集号）
    let t: String?
    var id: String { n }

    var label: String { (t?.isEmpty == false) ? (t ?? n) : "第 \(n) 集" }
}

/// 一部课
struct RemoteSeries: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    /// 讲者
    let author: String
    /// 存放目录（末尾带斜杠）
    let base: String
    /// 扩展名，默认 mp4
    let ext: String?
    /// 分辨率说明，例如「720P」
    let quality: String?
    var episodes: [RemoteEpisode]

    var count: Int { episodes.count }

    func url(_ e: RemoteEpisode) -> URL? {
        URL(string: base + e.n + "." + (ext ?? "mp4") + "?v=2")
    }

    /// 播放进度存在哪个键下
    func key(_ e: RemoteEpisode) -> String { "online:" + id + "/" + e.n }
}

struct RemoteIndex: Codable {
    let updated: String?
    let series: [RemoteSeries]
}

// MARK: - 播放来源

/// 在线播放的一集（给播放页用）
struct RemotePlay: Hashable, Identifiable {
    let key: String
    var id: String { key }
    let title: String
    let subtitle: String
    let url: URL
}

// MARK: - 拉取片单

/// 片单放在服务器上，App 启动去拉一次。
/// 以后往服务器加新集，客户端不用重新出包就能看到。
final class RemoteMediaStore: ObservableObject {
    /// 片单源。视频按站分开放，客户端把所有站的片单合并成一份总清单；
    /// 任意一个站挂了，其余站照样能看。
    static let indexURLs: [URL] = [
        URL(string: "https://magnet-vault.web.zaka.live/qhv/index.json")!,
        URL(string: "https://qhmedia.web.zaka.live/index.json")!,
    ]

    @Published var series: [RemoteSeries] = []
    @Published var updated: String = ""
    @Published var state: String = "还没拉"
    @Published var loading = false

    private var cacheURL: URL {
        let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return d.appendingPathComponent("media_index.json")
    }

    init() {
        // 先用随包兜底清单，断网进来也有目录
        if let s = Self.loadBundled(), !s.series.isEmpty {
            series = s.series
            updated = s.updated ?? ""
            state = "内置清单 · \(s.series.count) 部"
        }
    }

    /// 启动时：先读本机缓存，再去各个站拿最新
    func bootstrap() {
        if let s = Self.loadFile(cacheURL), !s.series.isEmpty {
            series = s.series
            updated = s.updated ?? ""
            state = "本机缓存 · \(s.series.count) 部"
        }
        refresh()
    }

    func refresh() {
        loading = true
        let group = DispatchGroup()
        let lock = NSLock()
        var bucket: [RemoteSeries] = []
        var okCount = 0
        var lastCode = 0
        var hadNetErr = false

        for u in Self.indexURLs {
            group.enter()
            var req = URLRequest(url: u)
            req.cachePolicy = .reloadIgnoringLocalCacheData
            req.timeoutInterval = 12
            req.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
            URLSession.shared.dataTask(with: req) { data, resp, err in
                defer { group.leave() }
                let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
                lock.lock()
                lastCode = max(lastCode, code)
                if err != nil { hadNetErr = true }
                lock.unlock()
                guard err == nil, let data, code == 200,
                      let p = try? JSONDecoder().decode(RemoteIndex.self, from: data),
                      !p.series.isEmpty else { return }
                lock.lock()
                bucket.append(contentsOf: p.series)
                okCount += 1
                lock.unlock()
            }.resume()
        }

        group.notify(queue: .main) { [weak self] in
            guard let self else { return }
            self.loading = false
            if okCount > 0 {
                let merged = Self.merge(bucket)
                self.series = merged
                let day = Self.today()
                self.updated = day
                let total = merged.reduce(0) { $0 + $1.count }
                self.state = "已更新 · \(merged.count) 部 · \(total) 集 · \(okCount)/\(Self.indexURLs.count) 个源"
                if let d = try? JSONEncoder().encode(RemoteIndex(updated: day, series: merged)) {
                    try? d.write(to: self.cacheURL, options: .atomic)
                }
            } else if hadNetErr {
                self.state = self.series.isEmpty ? "拉不到清单，检查下网络" : "用的是上次的清单"
            } else {
                self.state = "服务器回了 \(lastCode)，先用本机清单"
            }
        }
    }

    /// 同一个系列可能出现在多个站的片单里：按 id 合并集号，谁有就用谁的。
    private static func merge(_ list: [RemoteSeries]) -> [RemoteSeries] {
        var order: [String] = []
        var map: [String: RemoteSeries] = [:]
        for s in list {
            if var cur = map[s.id] {
                var seen = Set(cur.episodes.map { $0.n })
                for e in s.episodes where !seen.contains(e.n) {
                    cur.episodes.append(e)
                    seen.insert(e.n)
                }
                cur.episodes.sort { $0.n < $1.n }
                // 集数多的那版保留画质/标题信息
                map[s.id] = cur
            } else {
                order.append(s.id)
                map[s.id] = s
            }
        }
        return order.compactMap { map[$0] }
    }

    private static func today() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "zh_CN")
        return f.string(from: Date())
    }

    // MARK: 读文件

    private static func loadBundled() -> RemoteIndex? {
        guard let u = Bundle.main.url(forResource: "media_index", withExtension: "json"),
              let d = try? Data(contentsOf: u) else { return nil }
        return try? JSONDecoder().decode(RemoteIndex.self, from: d)
    }

    private static func loadFile(_ u: URL) -> RemoteIndex? {
        guard let d = try? Data(contentsOf: u) else { return nil }
        return try? JSONDecoder().decode(RemoteIndex.self, from: d)
    }
}
