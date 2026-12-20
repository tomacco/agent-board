import SwiftUI
import Observation

// Agent Board: one menu bar pill for working next to local agents: Clawd (hands off), caffeinate,
// localhost. Clicking Clawd toggles hands off; anywhere else opens the glass panel.
// Hands off only flips a flag; enforcement lives in bin/boardd and hooks/hands-off-guard.sh,
// so the switch keeps working when this app is not running.

@main
struct AgentBoardApp: App {
    @NSApplicationDelegateAdaptor(BarItem.self) private var bar
    var body: some Scene { Settings { EmptyView() } }
}

struct Server: Identifiable, Hashable {
    let name: String, port: Int, pid: Int32, cmd: String, cwd: String, title: String
    var id: Int { port }

    static func parse(_ tsv: String) -> [Server] {
        tsv.split(separator: "\n").compactMap { line in
            let f = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard f.count >= 6, let port = Int(f[1]), let pid = Int32(f[2]) else { return nil }
            return Server(name: f[0], port: port, pid: pid, cmd: f[3], cwd: f[4], title: f[5])
        }
    }
}

struct Caffeine {
    let pid: Int32
    let screen: Bool
    let left: Int?  // seconds, nil = until stopped
    let total: Int? // the -t it was started with, to show which preset is on
}

// The aura-distill auto job (distill-auto.py) writes this file on every check; the tile only reads it.
struct DistillStatus: Decodable {
    struct Counts: Decodable { var ready = 0, waiting = 0, trivial = 0, parked = 0, old = 0 }
    struct Pending: Decodable { let total: Counts; let byProfile: [String: Counts] }
    struct Run: Decodable { let started: String?; let ended: String?; let distilled, skipped, failed: Int; let costUsd: Double?; let errors: [String]? }
    struct Current: Decodable { let profile: String; let started: String? }
    struct Stats: Decodable { let n: Int; let total: Double; let mean, median, max: Double? }
    struct Cost: Decodable { let n: Int; let total: Double; let mean, median, max: Double?; let byProfile: [String: Stats]? }
    struct Totals: Decodable { let since: String?; let distilled, skipped, failed: Int; let costUsd: Double; let cost: Cost? }
    let state: String
    let updated: String?
    let nextCheck: String?
    let pending: Pending?
    let lastRun: Run?
    let current: Current?
    let totals: Totals?

    static let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".aura-distill/data/auto")
    static let tool = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".aura-distill/tools/distill-auto.py").path

    static func read() -> DistillStatus? {
        guard let data = try? Data(contentsOf: dir.appendingPathComponent("status.json")) else { return nil }
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return try? d.decode(DistillStatus.self, from: data)
    }

    static func date(_ s: String?) -> Date? { s.flatMap { ISO8601DateFormatter().date(from: $0) } }
}

// The avatar that comes down while an agent speaks. It belongs to a separate tool; the board finds it through one
// link, ~/.agent-board/avatar, and only calls its commands (--list, --settings, --use, --set, --preview, --hide, --cameras).
struct AvatarStatus: Equatable {
    struct Item: Identifiable, Hashable { let id: String; let title: String; let kind: String; let active: Bool }
    var items: [Item] = []
    var enabled = true
    var scale = 1.0
    var tracking = false, look = false, approach = true, calibrated = false

    static let tool = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".agent-board/avatar/dangle").path
    // Optional: a script of the avatar tool that makes the avatar speak a short demo.
    static let talk = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".agent-board/avatar/demo").path
    static var canTalk: Bool { FileManager.default.isExecutableFile(atPath: talk) }
    // Optional: a program of the avatar tool that holds a spoken conversation. `conversation` starts one,
    // `conversation --stop` ends it, and its pid file says whether one is running.
    static let conversation = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".agent-board/avatar/talk").path
    static let conversationPid = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".agent-board/avatar/talk.pid").path
    static var canConverse: Bool { FileManager.default.isExecutableFile(atPath: conversation) }
    // Optional: the cue in which the avatar measures where the person sits, for head tracking.
    static let calibrate = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".agent-board/avatar/calibrate").path
    static var canCalibrate: Bool { FileManager.default.isExecutableFile(atPath: calibrate) }
    struct Camera: Identifiable, Hashable { let name: String; let selected: Bool; var id: String { name } }
    // Asking for the cameras starts the avatar's camera helper for a moment (it turns no camera on), so the
    // panel asks when it opens and after a change, never on the timer.
    static func cameras() -> [Camera] {
        sh(tool, "--cameras").split(separator: "\n").compactMap { line in
            let f = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            return f.count >= 2 ? Camera(name: f[0], selected: f[1] == "selected") : nil
        }
    }
    static var conversing: Bool {
        guard let s = try? String(contentsOfFile: conversationPid, encoding: .utf8), let pid = Int32(s.trimmingCharacters(in: .whitespacesAndNewlines)) else { return false }
        return kill(pid, 0) == 0
    }

    static func read() -> AvatarStatus? {
        guard FileManager.default.isExecutableFile(atPath: tool) else { return nil }
        var st = AvatarStatus()
        for line in sh(tool, "--list").split(separator: "\n") {
            let f = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard f.count >= 4 else { continue }
            st.items.append(Item(id: f[0], title: f[1], kind: f[2], active: f[3] == "active"))
        }
        for pair in sh(tool, "--settings").split(separator: "\t") {
            let kv = pair.split(separator: "=", maxSplits: 1).map(String.init)
            guard kv.count == 2 else { continue }
            if kv[0] == "avatar" { st.enabled = kv[1] != "off" }
            if kv[0] == "scale" { st.scale = Double(kv[1]) ?? 1 }
            if kv[0] == "camera" { st.tracking = kv[1] == "on" }
            if kv[0] == "look" { st.look = kv[1] == "on" }
            if kv[0] == "approach" { st.approach = kv[1] != "off" }
            if kv[0] == "calibrated" { st.calibrated = kv[1] == "yes" }
        }
        return st.items.isEmpty ? nil : st
    }
}

@Observable
final class Board {
    static let shared = Board()
    static let root = Bundle.main.object(forInfoDictionaryKey: "BoardRoot") as? String
        ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("git/github.com/tomacco/agent-board").path
    static let flag = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".agent-board/hands-off")
    // The middle setting: agents may work and use the mouse, but may not speak or play sounds.
    static let quietFlag = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".agent-board/quiet")
    enum Mode { case free, quiet, handsOff }

    var handsOff = false
    var quiet = false
    var mode: Mode { handsOff ? .handsOff : quiet ? .quiet : .free }
    var handsOffSince: Date?
    var enforcerRunning = true
    var caffeine: Caffeine?
    var servers: [Server] = []
    var distill: DistillStatus?
    var distillScanning = false
    var avatar: AvatarStatus?
    private var timer: Timer?
    private var serverTimer: Timer?

    init() {
        refreshFast()
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.refreshFast() }
        refreshServers()
        serverTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in self?.refreshServers() }
    }

    // Cheap state, polled for the menu bar icon.
    func refreshFast() {
        let attrs = try? FileManager.default.attributesOfItem(atPath: Self.flag.path)
        handsOff = attrs != nil
        handsOffSince = attrs?[.creationDate] as? Date
        quiet = FileManager.default.fileExists(atPath: Self.quietFlag.path)
        enforcerRunning = !sh("/usr/bin/pgrep", "-f", "bin/boardd").isEmpty
        caffeine = Self.readCaffeine()
        if avatar != nil { avatarConversing = AvatarStatus.conversing }
    }

    // macOS has no prompt for Full Disk Access, so take the person to the one toggle: the settings pane,
    // and this app selected in Finder, ready to drag into the list.
    func refreshServers() {
        let script = Self.root + "/bin/servers"
        DispatchQueue.global().async {
            let rows = Server.parse(sh(script))
            let distill = DistillStatus.read()
            let avatar = AvatarStatus.read()
            DispatchQueue.main.async { self.servers = rows; self.distill = distill; self.avatar = avatar }
        }
    }

    // Rescan on demand (the job itself rescans every hour). The scan only reads transcripts.
    func rescanDistill() {
        distillScanning = true
        DispatchQueue.global().async {
            _ = sh("/usr/bin/python3", DistillStatus.tool, "scan")
            let distill = DistillStatus.read()
            DispatchQueue.main.async { self.distill = distill; self.distillScanning = false }
        }
    }

    // Every avatar control is one command of the avatar tool, then a fresh read of its state.
    func avatar(_ args: String...) {
        DispatchQueue.global().async {
            switch args.count {
            case 2: sh(AvatarStatus.tool, args[0], args[1])
            case 3: sh(AvatarStatus.tool, args[0], args[1], args[2])
            default: return
            }
            let avatar = AvatarStatus.read()
            DispatchQueue.main.async { self.avatar = avatar }
        }
    }

    var cameras: [AvatarStatus.Camera] = []
    func refreshCameras() {
        DispatchQueue.global().async {
            let list = AvatarStatus.cameras()
            DispatchQueue.main.async { self.cameras = list }
        }
    }
    // Head tracking with one camera: store its name, switch tracking on, then read the list again.
    func useCamera(_ name: String) {
        DispatchQueue.global().async {
            sh(AvatarStatus.tool, "--set", "camera-name", name)
            sh(AvatarStatus.tool, "--set", "camera", "on")
            let avatar = AvatarStatus.read(), list = AvatarStatus.cameras()
            DispatchQueue.main.async { self.avatar = avatar; self.cameras = list }
        }
    }
    // Sends away whatever avatar is on screen now. It only removes something, so it also works under hands off.
    func hideAvatar() {
        DispatchQueue.global().async { sh(AvatarStatus.tool, "--hide") }
    }
    // The avatar asks the person to look at it and measures where they sit. It speaks, so not under quiet.
    func calibrateAvatar() {
        guard !handsOff, !quiet else { return }
        DispatchQueue.global().async {
            sh(AvatarStatus.calibrate)
            let avatar = AvatarStatus.read()
            DispatchQueue.main.async { self.avatar = avatar }
        }
    }

    // A silent look at the active avatar. It draws on screen, so it stays off while hands off is on.
    func demoAvatar() {
        guard !handsOff else { return }
        DispatchQueue.global().async { sh(AvatarStatus.tool, "--preview", "8") }
    }

    // The same with the voice. It speaks, so it also stays off while hands off is on; boardd would cut it anyway.
    var avatarTalking = false
    var avatarConversing = false
    func talkAvatar() {
        guard !handsOff, !avatarTalking else { return }
        avatarTalking = true
        DispatchQueue.global().async {
            sh(AvatarStatus.talk)
            DispatchQueue.main.async { self.avatarTalking = false }
        }
    }

    // Start or end a spoken conversation with the avatar. It listens and speaks, so it cannot start while hands
    // off is on; turning hands off on ends it (the conversation program watches the flag itself).
    func toggleConversation() {
        if avatarConversing {
            DispatchQueue.global().async { sh(AvatarStatus.conversation, "--stop") }
        } else {
            guard !handsOff, !quiet else { return }
            avatarConversing = true
            DispatchQueue.global().async {
                sh(AvatarStatus.conversation)
                DispatchQueue.main.async { self.avatarConversing = AvatarStatus.conversing }
            }
        }
    }

    // One of three settings. Like hands off, the panel only writes or removes flags; boardd and the hook enforce.
    func set(_ m: Mode) {
        if (m == .handsOff) != handsOff { toggleHandsOff() }
        if m == .quiet {
            try? FileManager.default.createDirectory(at: Self.quietFlag.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? "\(ISO8601DateFormatter().string(from: Date())) panel\n".write(to: Self.quietFlag, atomically: true, encoding: .utf8)
            _ = sh("/usr/bin/pkill", "-9", "-U", "\(getuid())", "-x", "say|afplay")     // silence now
        } else {
            try? FileManager.default.removeItem(at: Self.quietFlag)
        }
        refreshFast()
    }

    func toggleHandsOff() {
        if handsOff {
            try? FileManager.default.removeItem(at: Self.flag)
        } else {
            try? FileManager.default.createDirectory(at: Self.flag.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? "\(ISO8601DateFormatter().string(from: Date())) panel\n".write(to: Self.flag, atomically: true, encoding: .utf8)
            // Silence now, even if boardd is not running.
            _ = sh("/usr/bin/pkill", "-9", "-U", "\(getuid())", "-x", "say|afplay|uidriver|cliclick")
        }
        refreshFast()
    }

    // Caffeinate goes through the SwiftBar plugin's start/stop so both agree on what is "ours".
    func caffeinate(_ flags: String?, seconds: Int? = nil) {
        let script = Self.root + "/swiftbar/caffeinate/caffeinate.5s.sh"
        if let flags {
            _ = sh(script, "start", flags, seconds.map(String.init) ?? "")
        } else {
            _ = sh(script, "stop")
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.refreshFast() }
    }

    func kill(_ s: Server) {
        Darwin.kill(s.pid, SIGTERM)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.refreshServers() }
    }

    static func readCaffeine() -> Caffeine? {
        for line in sh("/bin/ps", "-axo", "pid=,etime=,comm=,args=").split(separator: "\n") {
            let f = line.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
            guard f.count >= 3, f[2] == "caffeinate-bar", let pid = Int32(f[0]) else { continue }
            let args = f.dropFirst(3)
            var left: Int?, total: Int?
            if let i = args.firstIndex(of: "-t"), i + 1 < args.endIndex, let t = Int(args[i + 1]) {
                left = max(0, t - seconds(etime: f[1])); total = t
            }
            return Caffeine(pid: pid, screen: args.contains { $0.hasPrefix("-") && $0.contains("d") }, left: left, total: total)
        }
        return nil
    }

    static func seconds(etime: String) -> Int {  // [[dd-]hh:]mm:ss
        var days = 0, t = Substring(etime)
        if let dash = t.firstIndex(of: "-") { days = Int(t[..<dash]) ?? 0; t = t[t.index(after: dash)...] }
        let p = t.split(separator: ":").compactMap { Int($0) }
        let hms = (Array(repeating: 0, count: max(0, 3 - p.count)) + p).suffix(3)
        let a = Array(hms)
        return days * 86400 + a[0] * 3600 + a[1] * 60 + a[2]
    }
}

@discardableResult
func sh(_ path: String, _ args: String...) -> String {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: path)
    p.arguments = args.filter { !$0.isEmpty }
    let out = Pipe()
    p.standardOutput = out
    p.standardError = FileHandle.nullDevice
    guard (try? p.run()) != nil else { return "" }
    let data = out.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
}

func short(_ secs: Int) -> String {
    let m = (secs + 59) / 60
    return m >= 60 ? "\(m / 60)h" + (m % 60 > 0 ? " \(m % 60)m" : "") : "\(m)m"
}
