import Foundation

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

struct HandlebarKeySignature: Codable, Equatable {
    var command: UInt32
    var payloadPrefix: Data
    /// Some dashboards vary a counter in the payload; turning this off matches by command only.
    var matchPayload: Bool

    var display: String {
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
        bindings = HandlebarKeyID.allCases.compactMap { byID[$0] }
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
