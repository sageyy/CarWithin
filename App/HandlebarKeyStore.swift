import Foundation
import AVFoundation
import MediaPlayer

/// Physical keys exposed by instrument handlebars. The first four are the CFMOTO layout;
/// the rest are present on dashboards with a full D-pad and a separate confirm key.
enum HandlebarKeyID: String, CaseIterable, Codable, Identifiable {
    case up, down, left, right, back, confirm, set

    var id: String { rawValue }

    var title: String {
        switch self {
        case .up: CWL("上键")
        case .down: CWL("下键")
        case .left: CWL("左键")
        case .right: CWL("右键")
        case .back: CWL("返回键")
        case .confirm: CWL("确认键")
        case .set: CWL("SET 键")
        }
    }

    var symbol: String {
        switch self {
        case .up: "chevron.up"
        case .down: "chevron.down"
        case .left: "chevron.left"
        case .right: "chevron.right"
        case .back: "arrow.uturn.backward"
        case .confirm: "checkmark.circle"
        case .set: "gearshape"
        }
    }
}

/// Actions a handlebar key can trigger. `exitCarPlay` stops the local session instead of
/// sending a CarPlay HID event, because CarPlay has no public "leave app" control.
enum HandlebarKeyAction: String, CaseIterable, Codable {
    case none
    case knobPrevious, knobNext
    case previous, playPause, next
    case select, back, home, siri, hookSwitch
    case volumeUp, volumeDown
    case exitCarPlay

    var title: String {
        switch self {
        case .none: CWL("无动作")
        case .knobPrevious: CWL("上一项")
        case .knobNext: CWL("下一项")
        case .previous: CWL("上一曲")
        case .playPause: CWL("播放/暂停")
        case .next: CWL("下一曲")
        case .select: CWL("选择")
        case .back: CWL("返回")
        case .home: CWL("主页")
        case .siri: "Siri"
        case .hookSwitch: CWL("接听/挂断")
        case .volumeUp: CWL("音量+")
        case .volumeDown: CWL("音量-")
        case .exitCarPlay: CWL("退出 CarPlay")
        }
    }

    var symbol: String {
        switch self {
        case .none: "slash"
        case .knobPrevious: "chevron.up"
        case .knobNext: "chevron.down"
        case .previous: "backward.fill"
        case .playPause: "playpause.fill"
        case .next: "forward.fill"
        case .select: "smallcircle.filled.circle"
        case .back: "chevron.backward"
        case .home: "house.fill"
        case .siri: "mic.fill"
        case .hookSwitch: "phone.fill"
        case .volumeUp: "speaker.wave.2.fill"
        case .volumeDown: "speaker.wave.1.fill"
        case .exitCarPlay: "rectangle.portrait.and.arrow.right"
        }
    }

    var carPlayControl: CarPlayControl? {
        switch self {
        case .knobPrevious: .knobPrevious
        case .knobNext: .knobNext
        case .previous: .previous
        case .playPause: .playPause
        case .next: .next
        case .select: .select
        case .back: .back
        case .home: .home
        case .siri: .siri
        case .hookSwitch: .hookSwitch
        case .volumeUp: .volumeUp
        case .volumeDown: .volumeDown
        case .none, .exitCarPlay: nil
        }
    }
}

/// An unparsed PXC control frame. Key codes are learned from the instrument itself instead of
/// being hard-coded, so different models can reuse the same configuration UI.
struct HandlebarKeyEvent: Equatable {
    let command: UInt32
    let identifier: UInt32
    let payload: Data
}

/// Keys the iPhone handles itself: handlebars that pair over Bluetooth send ordinary media
/// commands (play/pause, next/previous) and volume changes, and those never reach the PXC or
/// iAP2 link. They are captured through the media remote channel instead.
enum HandlebarMediaKey: UInt8, CaseIterable {
    case play = 1
    case pause
    case togglePlayPause
    case nextTrack
    case previousTrack
    case volumeUp
    case volumeDown

    /// "MK" prefix keeps media events apart from real PXC command numbers.
    static let namespace: UInt32 = 0x4D4B_0000

    var command: UInt32 { Self.namespace | UInt32(rawValue) }

    init?(command: UInt32) {
        guard command & 0xFFFF_FF00 == Self.namespace else { return nil }
        self.init(rawValue: UInt8(command & 0xFF))
    }

    var title: String {
        switch self {
        case .play: CWL("播放")
        case .pause: CWL("暂停")
        case .togglePlayPause: CWL("播放/暂停键")
        case .nextTrack: CWL("下一曲键")
        case .previousTrack: CWL("上一曲键")
        case .volumeUp: CWL("音量+键")
        case .volumeDown: CWL("音量-键")
        }
    }

    /// What an unbound key keeps doing, so learning never leaves a key dead.
    var fallbackAction: HandlebarKeyAction? {
        switch self {
        case .play, .pause, .togglePlayPause: .playPause
        case .nextTrack: .next
        case .previousTrack: .previous
        case .volumeUp, .volumeDown: nil
        }
    }

    var event: HandlebarKeyEvent {
        HandlebarKeyEvent(command: command, identifier: UInt32(rawValue), payload: Data([rawValue]))
    }
}

struct HandlebarKeySignature: Codable, Equatable {
    var command: UInt32
    var payloadPrefix: Data
    /// Some dashboards vary a counter in the payload; turning this off matches by command only.
    var matchPayload: Bool

    var mediaKey: HandlebarMediaKey? { HandlebarMediaKey(command: command) }

    var display: String {
        if let mediaKey { return CWL("媒体按键 · {1}", [mediaKey.title]) }
        let bytes = payloadPrefix.prefix(12).map { String(format: "%02x", $0) }.joined()
        let commandText = String(format: "0x%08x", command)
        guard matchPayload, !bytes.isEmpty else { return commandText }
        return commandText + " · " + bytes
    }

    func matches(_ event: HandlebarKeyEvent) -> Bool {
        guard command == event.command else { return false }
        guard matchPayload, !payloadPrefix.isEmpty else { return true }
        let count = min(payloadPrefix.count, event.payload.count)
        return payloadPrefix.prefix(count) == event.payload.prefix(count)
    }
}

struct HandlebarBinding: Codable, Equatable, Identifiable {
    var id: HandlebarKeyID
    var action: HandlebarKeyAction
    var signature: HandlebarKeySignature? = nil
    var updatedAt: Date? = nil

    var isLearned: Bool { signature != nil }
}

/// Persists per-key signatures and actions. Bindings without a learned signature are inert,
/// so the app never guesses a handlebar command and never reacts to unrelated PXC traffic.
final class HandlebarKeyStore {
    static let shared = HandlebarKeyStore()

    /// Events generated by the CarPlay session itself must never be learned as handlebar keys.
    private static let rejectedCommands: Set<UInt32> = [
        0xA000_0000,
        0x9000_AA00, 0x9000_AA02, 0x9000_AA05,
        0x9000_1D00, 0x9000_1D02, 0x9000_4300
    ]

    private let defaultsKey = "handlebarBindings_v1"
    private(set) var bindings: [HandlebarBinding] = []

    private init() {
        guard let data = UserDefaults.standard.data(forKey: defaultsKey),
              let saved = try? JSONDecoder().decode([HandlebarBinding].self, from: data),
              !saved.isEmpty else {
            bindings = Self.defaultBindings()
            return
        }
        var byID: [HandlebarKeyID: HandlebarBinding] = [:]
        for binding in saved where byID[binding.id] == nil { byID[binding.id] = binding }
        for binding in Self.defaultBindings() where byID[binding.id] == nil { byID[binding.id] = binding }
        var cleaned = false
        for id in HandlebarKeyID.allCases {
            guard let binding = byID[id], let command = binding.signature?.command,
                  Self.rejectedCommands.contains(command) else { continue }
            byID[id] = HandlebarBinding(id: id, action: binding.action, signature: nil, updatedAt: nil)
            cleaned = true
        }
        bindings = HandlebarKeyID.allCases.compactMap { byID[$0] }
        if cleaned { persist() }
    }

    static func isSessionEvent(_ event: HandlebarKeyEvent) -> Bool {
        rejectedCommands.contains(event.command)
    }

    static func defaultBindings() -> [HandlebarBinding] {
        let actions: [HandlebarKeyID: HandlebarKeyAction] = [
            .up: .knobPrevious, .down: .knobNext,
            .left: .previous, .right: .next,
            .back: .back, .confirm: .select, .set: .select
        ]
        return HandlebarKeyID.allCases.map { HandlebarBinding(id: $0, action: actions[$0] ?? .none, signature: nil, updatedAt: nil) }
    }

    var learnedCount: Int { bindings.filter(\.isLearned).count }

    /// Media capture is only switched on while something needs it (learning, or a learned media
    /// key), so users who never learn media keys keep their normal now-playing app.
    var hasMediaBinding: Bool {
        bindings.contains { $0.signature?.mediaKey != nil }
    }

    func binding(_ id: HandlebarKeyID) -> HandlebarBinding {
        bindings.first { $0.id == id } ?? HandlebarBinding(id: id, action: .none)
    }

    func setAction(_ id: HandlebarKeyID, action: HandlebarKeyAction) {
        update(id) { $0.action = action }
    }

    func setMatchPayload(_ id: HandlebarKeyID, enabled: Bool) {
        update(id) { $0.signature?.matchPayload = enabled }
    }

    func learn(_ id: HandlebarKeyID, event: HandlebarKeyEvent) {
        let signature = HandlebarKeySignature(command: event.command,
                                              payloadPrefix: Data(event.payload.prefix(16)),
                                              matchPayload: true)
        update(id) { $0.signature = signature; $0.updatedAt = Date() }
    }

    func clear(_ id: HandlebarKeyID) {
        update(id) { $0.signature = nil; $0.updatedAt = nil }
    }

    func resetAll() {
        bindings = Self.defaultBindings()
        persist()
    }

    /// The most recently learned matching signature wins when two keys share a command.
    func match(_ event: HandlebarKeyEvent) -> HandlebarBinding? {
        bindings.filter { $0.signature?.matches(event) == true }
            .max { ($0.updatedAt ?? .distantPast) < ($1.updatedAt ?? .distantPast) }
    }

    private func update(_ id: HandlebarKeyID, _ change: (inout HandlebarBinding) -> Void) {
        guard let index = bindings.firstIndex(where: { $0.id == id }) else { return }
        change(&bindings[index])
        persist()
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(bindings) else { return }
        UserDefaults.standard.set(data, forKey: defaultsKey)
    }
}

/// Second capture channel for handlebars that never touch the PXC/iAP2 link: their keys arrive as
/// iOS media remote commands and hardware volume changes. Receiving them requires CarWithin to be
/// the now-playing app, so the channel only runs while a media key is being learned or already bound.
final class HandlebarMediaCapture: NSObject {
    static let shared = HandlebarMediaCapture()

    private let center = MPRemoteCommandCenter.shared()
    private let volumeKeyPath = "outputVolume"
    private var targets: [(MPRemoteCommand, Any)] = []
    private var observingVolume = false
    private var lastVolume: Float?
    private var lastVolumeAt = DispatchTime(uptimeNanoseconds: 0)
    private(set) var isRunning = false

    var onLog: ((String) -> Void)?
    /// Returns true when the event was used; unbound media keys keep their normal behaviour.
    var onEvent: ((HandlebarKeyEvent) -> Bool)?

    func start() {
        guard !isRunning else { return }
        isRunning = true
        registerCommands()
        startObservingVolume()
        refreshNowPlaying()
        onLog?(CWL("开始接收媒体按键（音量与播放控制）"))
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        for (command, target) in targets { command.removeTarget(target) }
        targets.removeAll()
        center.playCommand.isEnabled = false
        center.pauseCommand.isEnabled = false
        center.togglePlayPauseCommand.isEnabled = false
        center.nextTrackCommand.isEnabled = false
        center.previousTrackCommand.isEnabled = false
        stopObservingVolume()
        let title = MPNowPlayingInfoCenter.default().nowPlayingInfo?[MPMediaItemPropertyTitle] as? String
        if title == "CarWithin" {
            MPNowPlayingInfoCenter.default().playbackState = .stopped
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
        }
        onLog?(CWL("已停止接收媒体按键"))
    }

    /// Re-published when the app returns to the foreground, because media apps claim it back.
    /// Holding now-playing is what makes iOS deliver these keys to CarWithin instead of the music app.
    func refreshNowPlaying() {
        guard isRunning else { return }
        let session = AVAudioSession.sharedInstance()
        var info = MPNowPlayingInfoCenter.default().nowPlayingInfo ?? [:]
        info[MPMediaItemPropertyTitle] = "CarWithin"
        info[MPMediaItemPropertyArtist] = CWL("手把按键接收")
        info[MPNowPlayingInfoPropertyPlaybackRate] = 0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
        MPNowPlayingInfoCenter.default().playbackState = .playing
        onLog?(CWL("媒体按键通道已登记：音频类别 {1}", [session.category.rawValue]))
    }

    private func registerCommands() {
        let pairs: [(MPRemoteCommand, HandlebarMediaKey)] = [
            (center.playCommand, .play),
            (center.pauseCommand, .pause),
            (center.togglePlayPauseCommand, .togglePlayPause),
            (center.nextTrackCommand, .nextTrack),
            (center.previousTrackCommand, .previousTrack)
        ]
        for (command, key) in pairs {
            command.isEnabled = true
            let target = command.addTarget { [weak self] _ in
                guard let self, self.isRunning else { return .commandFailed }
                self.onLog?(CWL("收到媒体键：{1}", [key.title]))
                _ = self.onEvent?(key.event)
                return .success
            }
            targets.append((command, target))
        }
    }

    private func startObservingVolume() {
        guard !observingVolume else { return }
        let session = AVAudioSession.sharedInstance()
        lastVolume = session.outputVolume
        session.addObserver(self, forKeyPath: volumeKeyPath, options: [.new], context: nil)
        observingVolume = true
    }

    private func stopObservingVolume() {
        guard observingVolume else { return }
        observingVolume = false
        AVAudioSession.sharedInstance().removeObserver(self, forKeyPath: volumeKeyPath)
        lastVolume = nil
    }

    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        guard keyPath == volumeKeyPath, let value = change?[.newKey] as? Float else { return }
        emitVolume(value)
    }

    /// Hardware volume keys move the system volume, so they can only be observed, never blocked.
    private func emitVolume(_ value: Float) {
        let previous = lastVolume
        lastVolume = value
        guard isRunning, let previous else { return }
        let delta = value - previous
        guard abs(delta) > 0.004 else { return }
        let now = DispatchTime.now()
        guard now.uptimeNanoseconds &- lastVolumeAt.uptimeNanoseconds > 120_000_000 else { return }
        lastVolumeAt = now
        let key: HandlebarMediaKey = delta > 0 ? .volumeUp : .volumeDown
        onLog?(CWL("收到媒体键：{1}", [key.title]))
        _ = onEvent?(key.event)
    }
}
