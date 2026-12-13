import Foundation

/// 起播保护：上一次是不是死在「点播放 → 出来画面」这一段。
///
/// 为什么留这一条：视频内核建立（MoltenVK 上下文 + 解码器）是整条路上最重的一下，
/// 老机器上如果上一轮就死在这一段，这一轮起播就先收着来（省内存缓存档），
/// 等真出了画面再解除。宁可引起慢两秒，也不要连着两次点开就闪退。
enum PlayGuard {
    private static let slimKey = "qh.play.slim"
    private static let enteredKey = "qh.play.entered"
    private static let safeKey = "qh.play.safe"

    /// 上一轮死在这一段 → 这一轮起播按省内存档
    static var slim: Bool { UserDefaults.standard.bool(forKey: slimKey) }

    static func arm(_ on: Bool) { UserDefaults.standard.set(on, forKey: slimKey) }

    static var safe: Bool { UserDefaults.standard.bool(forKey: safeKey) }

    static func armSafe(_ on: Bool) { UserDefaults.standard.set(on, forKey: safeKey) }

    /// 进播放页立旗，正常退出收旗。下次启动看到旗还立着 = 上一轮没好好出来。
    static func enterPlayer() { UserDefaults.standard.set(true, forKey: enteredKey) }
    static func leavePlayer() { UserDefaults.standard.set(false, forKey: enteredKey) }
    static var diedInPlayer: Bool { UserDefaults.standard.bool(forKey: enteredKey) }

    /// 启动时对一次账：上一轮死在播放页 → 这一轮起播收着来
    static func evaluateOnBoot() {
        if diedInPlayer {
            arm(true)
            armSafe(true)
        }
        leavePlayer()
    }
}

/// 送给内核的 UA。
/// mpv 的 http-header-fields 用逗号切分多个头，UA 里那个
/// `(KHTML, like Gecko)` 带逗号会把头切坏，所以这里把它去掉。
enum PlaybackTuning {
    static let noCommaUA =
        "Mozilla/5.0 (iPad; CPU OS 16_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML like Gecko) Version/16.5 Mobile/15E148 Safari/604.1"
}

/// 播放相关的开关
enum Defaults {
    /// 片子里已经有中文轨时，默认不再挂外挂字幕（本机有中文字幕文件时以外挂优先）
    static var skipExternalWhenEmbedded: Bool {
        get {
            let d = UserDefaults.standard
            if d.object(forKey: "qh.skipExternalWhenEmbedded") == nil { return true }
            return d.bool(forKey: "qh.skipExternalWhenEmbedded")
        }
        set { UserDefaults.standard.set(newValue, forKey: "qh.skipExternalWhenEmbedded") }
    }
}
