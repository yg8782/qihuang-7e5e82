import SwiftUI
import UIKit

/// 内核 → 界面的桥。
/// 内核在后台线程回调状态，这里统一转回主线程再改，SwiftUI 才不会乱。
final class PlayerBridge: ObservableObject {
    @Published var state = PlayerState()
    weak var controller: MPVPlayerController?
}

/// 把 mpv 渲染层塞进 SwiftUI
struct MPVHost: UIViewControllerRepresentable {
    let bridge: PlayerBridge
    let url: URL
    let startAt: Double
    let hardware: Bool

    func makeUIViewController(context: Context) -> MPVPlayerController {
        let vc = MPVPlayerController()
        vc.onState = { [weak bridge] st in
            guard let bridge else { return }
            if Thread.isMainThread {
                bridge.state = st
            } else {
                DispatchQueue.main.async { bridge.state = st }
            }
        }
        bridge.controller = vc
        vc.prepare(url: url, startAt: startAt, headers: nil,
                   mode: hardware ? .hardware : .software)
        return vc
    }

    func updateUIViewController(_ uiViewController: MPVPlayerController, context: Context) {}
}

// MARK: - 播放页

/// 播的是本地文件，还是在线流
enum QHSource: Hashable {
    case local(LocalClip)
    case remote(RemotePlay)
}

struct QHPlayerScreen: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    let source: QHSource

    init(clip: LocalClip) { self.source = .local(clip) }
    init(remote: RemotePlay) { self.source = .remote(remote) }

    /// 要播的地址：本地文件或在线直链
    private var playURL: URL {
        switch source {
        case .local(let c): return store.clipURL(c)
        case .remote(let r): return r.url
        }
    }

    /// 进度存在哪个键下
    private var progressKey: String {
        switch source {
        case .local(let c): return c.rel
        case .remote(let r): return r.key
        }
    }

    private var titleText: String {
        switch source {
        case .local(let c): return c.title
        case .remote(let r): return r.title
        }
    }

    private var subText: String {
        switch source {
        case .local(let c): return c.folder
        case .remote(let r): return r.subtitle
        }
    }

    @StateObject private var bridge = PlayerBridge()
    @State private var controlsOn = true
    @State private var dragging = false
    @State private var dragValue: Double = 0
    @State private var hideTask: DispatchWorkItem?
    @State private var speed: Double = 1.0
    @State private var showPanel = false
    @State private var panelKind: PanelKind = .speed
    @State private var subFiles: [URL] = []
    @State private var hardDecode = KernelSettings.hardwareDecoding
    @State private var toast: String?
    @State private var didLoadPos = false

    enum PanelKind { case speed, audio, subtitle, picture }

    private var st: PlayerState { bridge.state }
    private var duration: Double { st.duration > 0 ? st.duration : 0 }
    private var position: Double { dragging ? dragValue : st.time }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            MPVHost(bridge: bridge,
                    url: playURL,
                    startAt: resumePoint,
                    hardware: hardDecode)
                .ignoresSafeArea()
                .onTapGesture { toggleControls() }

            if st.failed != nil {
                failedOverlay
            }

            if controlsOn {
                controls
                    .transition(.opacity)
            }

            if let toast {
                VStack {
                    Spacer()
                    Text(toast)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Theme.text)
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(Color.black.opacity(0.75))
                        .clipShape(Capsule())
                        .padding(.bottom, 120)
                }
                .allowsHitTesting(false)
            }
        }
        .statusBarHidden(true)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            PlayGuard.enterPlayer()
            QHTrace.mark("player-open", progressKey)
            findSubtitles()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            savePosition()
            bridge.controller?.shutdown()
            PlayGuard.leavePlayer()
        }
        .onReceive(Timer.publish(every: 5, on: .main, in: .common).autoconnect()) { _ in
            if !st.paused { savePosition() }
        }
        .onChange(of: st.paused) { paused in
            if paused { savePosition() }
        }
    }

    // MARK: 控制层

    private var controls: some View {
        VStack {
            topBar
            Spacer()
            centerButton
            Spacer()
            bottomBar
        }
        .background(
            LinearGradient(colors: [.black.opacity(0.55), .clear],
                           startPoint: .top, endPoint: .center)
            .overlay(
                LinearGradient(colors: [.clear, .black.opacity(0.75)],
                               startPoint: .center, endPoint: .bottom)
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)
        )
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Button { savePosition(); dismiss() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(Theme.text)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(titleText)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.text)
                    .lineLimit(1)
                if !subText.isEmpty {
                    Text(subText)
                        .font(.system(size: 11))
                        .foregroundColor(Theme.dim)
                        .lineLimit(1)
                }
            }
            Spacer()
            if st.buffering {
                ProgressView().tint(Theme.gold).scaleEffect(0.8)
            } else {
                if st.videoWidth > 0 {
                    Text("\(st.videoWidth)×\(st.videoHeight)")
                        .font(.system(size: 11))
                        .foregroundColor(Theme.dim)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    /// 播放键就在画面正中——不看控制条，抬手点中间就行
    private var centerButton: some View {
        Button { tapCenter() } label: {
            ZStack {
                Circle()
                    .fill(Color.black.opacity(0.42))
                    .frame(width: 74, height: 74)
                    .overlay(Circle().stroke(Theme.gold.opacity(0.45), lineWidth: 1))
                Image(systemName: st.paused ? "play.fill" : "pause.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundColor(Theme.gold)
                    .offset(x: st.paused ? 2 : 0)
            }
        }
        .buttonStyle(.plain)
    }

    private var bottomBar: some View {
        VStack(spacing: 10) {
            // 进度条
            VStack(spacing: 4) {
                Slider(value: Binding(
                    get: { position },
                    set: { v in
                        dragging = true
                        dragValue = v
                    }
                ), in: 0...max(duration, 1), onEditingChanged: { editing in
                    if editing {
                        dragging = true
                    } else {
                        bridge.controller?.seek(to: dragValue)
                        dragging = false
                        armHide()
                    }
                })
                .tint(Theme.gold)

                HStack {
                    Text(format(position))
                    Spacer()
                    Text(format(duration))
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(Theme.sub)
            }

            // 功能行
            HStack(spacing: 22) {
                iconButton("gobackward.15") { bridge.controller?.skip(-15); armHide() }
                iconButton("gobackward.5") { bridge.controller?.skip(-5); armHide() }
                iconButton("goforward.5") { bridge.controller?.skip(5); armHide() }
                iconButton("goforward.15") { bridge.controller?.skip(15); armHide() }

                Spacer()

                Button { openPanel(.speed) } label: {
                    Text(speedText(speed))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(speed == 1.0 ? Theme.text : Theme.gold)
                        .frame(minWidth: 42)
                }
                .buttonStyle(.plain)

                iconButton("captions.bubble") { openPanel(.subtitle) }
                iconButton("waveform") { openPanel(.audio) }
                iconButton("slider.horizontal.3") { openPanel(.picture) }
            }
            .padding(.bottom, 6)

            if showPanel { panel }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
    }

    private func iconButton(_ name: String, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            Image(systemName: name)
                .font(.system(size: 17, weight: .medium))
                .foregroundColor(Theme.text)
                .frame(width: 34, height: 34)
        }
        .buttonStyle(.plain)
    }

    // MARK: 面板

    private var panel: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(panelTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.gold)
                Spacer()
                Button { showPanel = false } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Theme.dim)
                }
                .buttonStyle(.plain)
            }

            switch panelKind {
            case .speed: speedPanel
            case .audio: audioPanel
            case .subtitle: subtitlePanel
            case .picture: picturePanel
            }
        }
        .padding(14)
        .background(Theme.card.opacity(0.97))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var panelTitle: String {
        switch panelKind {
        case .speed: return "播放速度"
        case .audio: return "音轨"
        case .subtitle: return "字幕"
        case .picture: return "画质"
        }
    }

    private var speedPanel: some View {
        HStack(spacing: 8) {
            ForEach([0.75, 1.0, 1.25, 1.5, 1.75, 2.0], id: \.self) { v in
                Button {
                    speed = v
                    bridge.controller?.setSpeed(v)
                    armHide()
                } label: {
                    Text(speedText(v))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(speed == v ? Theme.bg : Theme.text)
                        .padding(.horizontal, 10).padding(.vertical, 7)
                        .background(speed == v ? Theme.gold : Theme.line)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            Spacer()
        }
    }

    private var audioPanel: some View {
        let tracks = bridge.controller?.trackList().filter { $0.kind == "audio" } ?? []
        return ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                if tracks.isEmpty {
                    Text("这部片子只有一条音轨").font(.system(size: 12)).foregroundColor(Theme.dim)
                }
                ForEach(tracks) { t in
                    row(t.selected, t.displayName) {
                        bridge.controller?.selectAudio(t.id)
                        showPanel = false
                    }
                }
            }
        }
        .frame(maxHeight: 150)
    }

    private var subtitlePanel: some View {
        let tracks = bridge.controller?.trackList().filter { $0.kind == "sub" } ?? []
        return ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                if st.embeddedChineseSub {
                    Text("这部片子自带中文字幕")
                        .font(.system(size: 11)).foregroundColor(Theme.gold)
                }
                row(!st.subVisible, "关掉字幕") {
                    bridge.controller?.setSubVisible(false)
                    showPanel = false
                }
                ForEach(tracks) { t in
                    row(t.selected, t.displayName) {
                        bridge.controller?.selectSubtitle(t.id)
                        bridge.controller?.setSubVisible(true)
                        showPanel = false
                    }
                }
                if subFiles.isEmpty {
                    Text("同目录没找到外挂字幕（.srt / .ass / .vtt）")
                        .font(.system(size: 11)).foregroundColor(Theme.dim).padding(.top, 4)
                } else {
                    Text("同目录的字幕文件").font(.system(size: 11)).foregroundColor(Theme.dim).padding(.top, 4)
                    ForEach(subFiles, id: \.path) { u in
                        row(false, u.lastPathComponent) {
                            bridge.controller?.addSubtitle(path: u.path, replace: true)
                            bridge.controller?.setSubVisible(true)
                            showPanel = false
                        }
                    }
                }
                HStack(spacing: 14) {
                    Button("字幕小一点") { bridge.controller?.setSubFontSize(max(20, KernelSettings.subFontSize - 4)) }
                    Button("大一点") { bridge.controller?.setSubFontSize(min(72, KernelSettings.subFontSize + 4)) }
                }
                .font(.system(size: 12))
                .foregroundColor(Theme.gold)
                .padding(.top, 6)
                HStack(spacing: 14) {
                    Button("字幕上移") { bridge.controller?.setSubPosition(min(150, KernelSettings.subPos + 6)) }
                    Button("下移") { bridge.controller?.setSubPosition(max(80, KernelSettings.subPos - 6)) }
                    Button("延后 0.5s") { bridge.controller?.setSubDelay(0.5) }
                    Button("对齐") { bridge.controller?.setSubDelay(0) }
                }
                .font(.system(size: 12))
                .foregroundColor(Theme.sub)
            }
        }
        .frame(maxHeight: 210)
    }

    private var picturePanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("硬解（4K 全靠它）")
                    .font(.system(size: 13)).foregroundColor(Theme.text)
                Spacer()
                Toggle("", isOn: $hardDecode)
                    .labelsHidden()
                    .tint(Theme.gold)
                    .onChange(of: hardDecode) { v in
                        KernelSettings.hardwareDecoding = v
                        toast = "下一部片起用\(v ? "硬解" : "软解")"
                    }
            }
            Text("硬解跟不上会自动转软解，一般不用管。改这一项要退出去重进才生效。")
                .font(.system(size: 11)).foregroundColor(Theme.dim)
            HStack {
                Text("当前解码").font(.system(size: 12)).foregroundColor(Theme.sub)
                Spacer()
                Text(st.videoWidth > 0 ? "\(st.videoWidth)×\(st.videoHeight)" : "还没出画面")
                    .font(.system(size: 12)).foregroundColor(Theme.text)
            }
            if st.dropFrames > 0 {
                Text("丢帧 \(st.dropFrames) —— 这台机器有点吃力了")
                    .font(.system(size: 11)).foregroundColor(Theme.dim)
            }
        }
    }

    private func row(_ on: Bool, _ text: String, _ act: @escaping () -> Void) -> some View {
        Button(action: act) {
            HStack(spacing: 8) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 13))
                    .foregroundColor(on ? Theme.gold : Theme.dim)
                Text(text)
                    .font(.system(size: 12))
                    .foregroundColor(on ? Theme.gold : Theme.text)
                    .lineLimit(1)
                Spacer()
            }
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var failedOverlay: some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 30))
                .foregroundColor(Theme.gold)
            Text("这部打不开")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(Theme.text)
            Text(st.failed ?? "")
                .font(.system(size: 12))
                .foregroundColor(Theme.sub)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 30)
            Button("返回") { savePosition(); dismiss() }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Theme.bg)
                .padding(.horizontal, 22).padding(.vertical, 9)
                .background(Theme.gold)
                .clipShape(Capsule())
                .padding(.top, 6)
        }
        .padding(24)
        .background(Theme.card.opacity(0.95))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    // MARK: 行为

    /// 上次看到哪：看完的（离结尾不到 30 秒）从头上重来
    private var resumePoint: Double {
        let p = store.posFor(progressKey)
        if duration > 60, p > duration - 30 { return 0 }
        return p > 3 ? p : 0
    }

    private func toggleControls() {
        withAnimation(.easeInOut(duration: 0.18)) { controlsOn.toggle() }
        if controlsOn { armHide() }
    }

    private func tapCenter() {
        bridge.controller?.togglePause()
        armHide()
    }

    private func openPanel(_ kind: PanelKind) {
        panelKind = kind
        withAnimation(.easeInOut(duration: 0.15)) { showPanel = true }
        hideTask?.cancel()
    }

    private func armHide() {
        hideTask?.cancel()
        let t = DispatchWorkItem {
            withAnimation(.easeInOut(duration: 0.2)) {
                if !showPanel { controlsOn = false }
            }
        }
        hideTask = t
        DispatchQueue.main.asyncAfter(deadline: .now() + 4, execute: t)
    }

    private func savePosition() {
        guard duration > 1, st.time > 1 else { return }
        store.savePos(progressKey, st.time)
    }

    /// 同目录里跟这个文件同名的字幕
    private func findSubtitles() {
        guard case .local(let c) = source else { subFiles = []; return }
        let dir = store.clipURL(c).deletingLastPathComponent()
        let base = c.title
        let exts: Set<String> = ["srt", "ass", "ssa", "vtt", "sub", "idx"]
        let list = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        subFiles = list.filter { exts.contains($0.pathExtension.lowercased()) }
            .filter { u in
                let n = u.deletingPathExtension().lastPathComponent
                return n == base || n.hasPrefix(base) || base.hasPrefix(n)
            }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        if let first = subFiles.first {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                bridge.controller?.addSubtitle(path: first.path, replace: false)
            }
        }
    }

    private func format(_ t: Double) -> String {
        guard t.isFinite, t >= 0 else { return "00:00" }
        let s = Int(t.rounded())
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, sec) : String(format: "%02d:%02d", m, sec)
    }

    private func speedText(_ v: Double) -> String {
        let n = Int((v * 100).rounded())
        if n % 100 == 0 { return "\(n / 100).0×" }
        if n % 10 == 0 { return String(format: "%.1f×", v) }
        return String(format: "%.2f×", v)
    }
}
