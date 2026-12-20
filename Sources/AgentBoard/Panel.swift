import SwiftUI

// Liquid Glass tiles in the style of Control Center: a circular glyph that turns solid when
// the control is on, glass capsules for quick actions.

struct Tile<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: 22))
    }
}

struct Glyph: View {
    let symbol: String
    let on: Bool
    var tint: Color = .accentColor
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(on ? tint : .primary)
            .frame(width: 40, height: 40)
            .glassEffect(on ? .regular.tint(.white) : .regular, in: .circle)
    }
}

struct Panel: View {
    let mc: Board
    var body: some View {
        GlassEffectContainer(spacing: 10) {
            VStack(spacing: 10) {
                HandsOffTile(mc: mc)
                CaffeineTile(mc: mc)
                if let a = mc.avatar { AvatarTile(mc: mc, a: a) }
                if let d = mc.distill { DistillTile(mc: mc, d: d) }
                ServersTile(mc: mc)
            }
        }
        .padding(12)
        .frame(width: 340)
    }
}

struct HandsOffTile: View {
    let mc: Board
    var body: some View {
        Tile {
            VStack(alignment: .leading, spacing: 10) {
                Button { mc.toggleHandsOff() } label: {
                    HStack(spacing: 12) {
                        Glyph(symbol: symbol, on: mc.mode != .free, tint: mc.handsOff ? .red : .orange)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(title).font(.headline)
                            Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                // Three settings, from complete freedom to no voice and no mouse.
                HStack(spacing: 4) {
                    chip("Free", on: mc.mode == .free, tint: .green) { mc.set(.free) }
                    chip("Quiet", on: mc.mode == .quiet, tint: .orange) { mc.set(.quiet) }
                        .help("Agents may work and use the mouse, but not speak or play sounds")
                    chip("Hands off", on: mc.mode == .handsOff, tint: .red) { mc.set(.handsOff) }
                        .help("No voice, no sound, no mouse or keyboard")
                }
            }
        }
    }

    var symbol: String {
        switch mc.mode { case .handsOff: return "hand.raised.fill"; case .quiet: return "speaker.slash.fill"; case .free: return "hand.raised" }
    }
    var title: String {
        switch mc.mode { case .handsOff: return "Hands off"; case .quiet: return "Quiet"; case .free: return "Agents" }
    }
    var subtitle: String {
        if !mc.enforcerRunning { return "Enforcer not running (run install.sh)" }
        switch mc.mode {
        case .free: return "May talk and use the mouse"
        case .quiet: return "May work and use the mouse · no voice or sound"
        case .handsOff:
            let since = mc.handsOffSince.map { $0.formatted(date: .omitted, time: .shortened) } ?? ""
            return "No voice, sound or mouse · since \(since)"
        }
    }

    func chip(_ label: String, on: Bool, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.caption.weight(on ? .bold : .medium))
                .foregroundStyle(on ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Capsule().fill(on ? tint.opacity(0.85) : .clear))
                .glassEffect(.regular.interactive(), in: .capsule)
        }
        .buttonStyle(.plain)
    }
}

struct CaffeineTile: View {
    let mc: Board
    var body: some View {
        let c = mc.caffeine
        Tile {
            VStack(alignment: .leading, spacing: 10) {
                Button { c == nil ? start(nil) : mc.caffeinate(nil) } label: {
                    HStack(spacing: 12) {
                        Mug(size: 26, color: c == nil ? .primary : .white, steaming: c != nil).offset(y: -1)
                            .frame(width: 40, height: 40)
                            .background(Circle().fill(c == nil ? .clear : (c!.screen ? Art.amber : Art.roast)))
                            .glassEffect(.regular, in: .circle)
                            .overlay(alignment: .top) { if c != nil { Vapor(tint: c!.screen ? Art.amber : Art.roast) } }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Caffeinate").font(.headline)
                            Text(subtitle).font(.subheadline.weight(c == nil ? .regular : .semibold))
                                .foregroundStyle(c == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary))
                        }
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                GlassEffectContainer(spacing: 2) { HStack(spacing: 6) {
                    duration("∞", nil); duration("30m", 1800); duration("1h", 3600); duration("2h", 7200)
                    Spacer()
                    screenChip
                } }
            }
        }
    }

    var subtitle: String {
        guard let c = mc.caffeine else { return "Off" }
        let mode = c.screen ? "Screen on" : "Awake"
        return c.left.map { "\(mode) · \(short($0)) left" } ?? "\(mode) · until stopped"
    }

    // A duration chip is lit while that preset runs; clicking a lit chip stops caffeinate.
    func duration(_ label: String, _ secs: Int?) -> some View {
        let on = mc.caffeine.map { $0.total == secs } ?? false
        return chip(Text(label), on: on) { on ? mc.caffeinate(nil) : start(secs) }
    }

    // Screen is a modifier: it keeps the current duration and switches the display on or off.
    var screenChip: some View {
        let c = mc.caffeine, on = c?.screen ?? false
        return chip(Label("Screen", systemImage: "display"), on: on, tint: Art.amber) {
            mc.caffeinate(on ? "-i" : "-di", seconds: c?.left)
        }
    }

    func start(_ secs: Int?) { mc.caffeinate(mc.caffeine?.screen == true ? "-di" : "-i", seconds: secs) }

    func chip<L: View>(_ label: L, on: Bool, tint: Color = Art.roast, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            label
                .font(.caption.weight(on ? .bold : .medium))
                .foregroundStyle(on ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Capsule().fill(on ? tint : .clear))
                .glassEffect(.regular.interactive(), in: .capsule)
        }
        .buttonStyle(.plain)
    }
}

// The avatar shown while an agent speaks: on or off, which one, how big, and a silent demo.
struct AvatarTile: View {
    let mc: Board
    let a: AvatarStatus
    static let sizes: [(label: String, scale: Double)] = [("S", 0.75), ("M", 1.0), ("L", 1.3)]

    var body: some View {
        Tile {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Button { mc.avatar("--set", "avatar", a.enabled ? "off" : "on") } label: {
                        Glyph(symbol: a.enabled ? "eye.fill" : "eye.slash", on: a.enabled, tint: .mint)
                    }
                    .buttonStyle(.plain)
                    .help(a.enabled ? "Speak without showing the avatar" : "Show the avatar while speaking")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Avatar").font(.headline)
                        Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if AvatarStatus.canConverse {
                        Button { mc.toggleConversation() } label: {
                            Image(systemName: mc.avatarConversing ? "mic.fill" : "mic")
                                .foregroundStyle(mc.avatarConversing ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                                .frame(width: 28, height: 28)
                                .background(Circle().fill(mc.avatarConversing ? Color.mint.opacity(0.85) : .clear))
                                .glassEffect(.regular.interactive(), in: .circle)
                        }
                        .buttonStyle(.plain)
                        .disabled((mc.handsOff || mc.quiet) && !mc.avatarConversing)
                        .help(mc.avatarConversing ? "End the conversation" : mc.handsOff ? "Off while hands off is on" : mc.quiet ? "Off while quiet is on" : "Talk with the avatar")
                    }
                    if AvatarStatus.canTalk {
                        Button { mc.talkAvatar() } label: {
                            Image(systemName: mc.avatarTalking ? "waveform" : "speaker.wave.2.fill")
                                .frame(width: 28, height: 28).glassEffect(.regular.interactive(), in: .circle)
                        }
                        .buttonStyle(.plain)
                        .disabled(mc.handsOff || mc.avatarTalking)
                        .help(mc.handsOff ? "Off while hands off is on" : "Talking demo: the avatar speaks a few lines")
                    }
                    Button { mc.demoAvatar() } label: {
                        Image(systemName: "play.fill").frame(width: 28, height: 28).glassEffect(.regular.interactive(), in: .circle)
                    }
                    .buttonStyle(.plain)
                    .disabled(mc.handsOff)
                    .help(mc.handsOff ? "Off while hands off is on" : "Show the avatar for 8 seconds, no sound")
                    Button { mc.hideAvatar() } label: {
                        Image(systemName: "arrow.up.to.line").frame(width: 28, height: 28).glassEffect(.regular.interactive(), in: .circle)
                    }
                    .buttonStyle(.plain)
                    .help("Send away the avatar that is on screen now")
                }
                WrapLayout(spacing: 4) {
                    ForEach(a.items) { item in
                        chip(Text(item.title), on: item.active) { mc.avatar("--use", item.id) }
                            .help(item.kind == "3D" ? "3D model" : "Flat layers")
                    }
                }
                HStack(spacing: 4) {
                    Text("Size").font(.caption).foregroundStyle(.secondary)
                    ForEach(Self.sizes, id: \.label) { s in
                        chip(Text(s.label), on: abs(a.scale - s.scale) < 0.01) { mc.avatar("--set", "scale", String(s.scale)) }
                    }
                }
                if !mc.cameras.isEmpty {
                    WrapLayout(spacing: 4) {
                        Text("Camera").font(.caption).foregroundStyle(.secondary).padding(.vertical, 5)
                        chip(Text("Off"), on: !a.tracking) { mc.avatar("--set", "camera", "off") }
                            .help("The avatar does not follow your head")
                        ForEach(mc.cameras) { cam in
                            chip(Text(cam.name), on: a.tracking && cam.selected) { mc.useCamera(cam.name) }
                                .help("Follow your head with this camera")
                        }
                    }
                    if a.tracking {
                        WrapLayout(spacing: 4) {
                            chip(Text("Comes closer"), on: a.approach) { mc.avatar("--set", "approach", a.approach ? "off" : "on") }
                                .help("The avatar comes closer when you move away from the screen")
                            chip(Text("Looks when asked"), on: a.look) { mc.avatar("--set", "look", a.look ? "off" : "on") }
                                .help("In a conversation the avatar may take one picture when you ask it to look. The picture goes to the model.")
                            if AvatarStatus.canCalibrate {
                                chip(Text(a.calibrated ? "Calibrate again" : "Calibrate"), on: false) { mc.calibrateAvatar() }
                                    .disabled(mc.handsOff || mc.quiet)
                                    .help("The avatar asks you to look at it and measures where you sit. Do it after a change of camera or seat.")
                            }
                        }
                    }
                }
            }
        }
    }

    var subtitle: String {
        guard a.enabled else { return "Hidden: voice only" }
        return a.items.first(where: \.active).map { "\($0.title) · \($0.kind)" } ?? "None selected"
    }

    func chip<L: View>(_ label: L, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            label
                .font(.caption.weight(on ? .bold : .medium))
                .foregroundStyle(on ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(Capsule().fill(on ? Color.mint.opacity(0.85) : .clear))
                .glassEffect(.regular.interactive(), in: .capsule)
        }
        .buttonStyle(.plain)
    }
}

// Soft vapor puffs that rise off the glass circle while caffeinate runs.
struct Vapor: View {
    let tint: Color
    var body: some View {
        ZStack {
            ForEach(0..<5) { i in Puff(tint: tint, x: [-13, 9, -3, 14, -10][i], delay: Double(i) * 0.5) }
        }
        .frame(width: 40, height: 40)
        .allowsHitTesting(false)
    }
}

struct Puff: View {
    let tint: Color
    let x: CGFloat
    let delay: Double
    @State private var up = false
    var body: some View {
        Circle()
            .fill(RadialGradient(colors: [.white, .white.opacity(0.6), tint.opacity(0)], center: .center, startRadius: 0, endRadius: 9))
            .frame(width: 18, height: 18)
            .blur(radius: 1.5)
            .scaleEffect(up ? 1.7 : 0.6)
            .offset(x: up ? x * 1.4 : x * 0.7, y: up ? -22 : 4)
            .opacity(up ? 0 : 0.95)
            .onAppear { withAnimation(.easeOut(duration: 2.4).repeatForever(autoreverses: false).delay(delay)) { up = true } }
    }
}

// The aura-distill auto job: what it did last and what is waiting. Read-only; the job runs from launchd.
struct DistillTile: View {
    let mc: Board
    let d: DistillStatus

    var running: Bool {
        // A crashed job can leave "running" behind; past its own time budget it is not running anymore.
        d.state == "running" && (DistillStatus.date(d.updated).map { Date().timeIntervalSince($0) < 3600 } ?? false)
    }
    var trouble: Bool { (d.pending?.total.parked ?? 0) > 0 || (d.lastRun?.failed ?? 0) > 0 }

    var body: some View {
        Tile {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    Glyph(symbol: trouble ? "exclamationmark.triangle" : "books.vertical", on: running || trouble,
                          tint: trouble ? .red : .accentColor)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Distill").font(.headline)
                        Text(subtitle).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Button { mc.rescanDistill() } label: { Image(systemName: "arrow.clockwise") }
                        .buttonStyle(.plain).foregroundStyle(.secondary).disabled(mc.distillScanning)
                        .help("Rescan transcripts")
                }
                .contentShape(Rectangle())
                .onTapGesture { NSWorkspace.shared.open(DistillStatus.dir) }
                .help("Open the job's runs and logs")
                if let p = d.pending {
                    // Pending = will be distilled: ready now, or waiting for the conversation to go quiet.
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(verbatim: "\(p.total.ready + p.total.waiting)").font(.title2.weight(.semibold).monospacedDigit())
                        Text("pending").font(.callout)
                        Spacer(minLength: 4)
                        Text("\(p.total.ready) ready · \(p.total.waiting) still active").font(.caption).foregroundStyle(.secondary)
                    }
                    .help(profiles(p))
                }
                if let c = d.totals?.cost, c.n > 0, let median = c.median, let mean = c.mean {
                    line("dollarsign.circle", "median \(money(median)) · avg \(money(mean)) per run",
                         "\(c.n) runs · \(money(c.total))")
                        .help(costHelp(c))
                }
                if let n = d.pending?.total.parked, n > 0 {
                    line("exclamationmark.octagon", "\(n) parked after repeated failures", "needs a look").foregroundStyle(.red)
                }
                if let e = d.lastRun?.errors?.first, (d.lastRun?.failed ?? 0) > 0 {
                    line("xmark.circle", e, nil).foregroundStyle(.red)
                }
                if let t = d.totals, t.since != nil {
                    line("sum", "\(t.distilled) distilled · \(t.skipped) skipped · \(t.failed) failed",
                         DistillStatus.date(t.since).map { "since " + $0.formatted(.dateTime.day().month()) })
                }
            }
        }
    }

    var subtitle: String {
        if running, let c = d.current {
            return "Distilling a \(c.profile == "se" ? "claude-se" : "claude") conversation"
        }
        var parts: [String] = []
        if let r = d.lastRun, let end = DistillStatus.date(r.ended) {
            parts.append("Last run \(when(end)): \(r.distilled) distilled" + (r.failed > 0 ? ", \(r.failed) failed" : ""))
        } else {
            parts.append("No run yet")
        }
        if let next = DistillStatus.date(d.nextCheck), next > Date() { parts.append("next \(when(next))") }
        return parts.joined(separator: " · ")
    }

    func profiles(_ p: DistillStatus.Pending) -> String {
        func n(_ k: String) -> Int { (p.byProfile[k]?.ready ?? 0) + (p.byProfile[k]?.waiting ?? 0) }
        return "Pending: claude-se \(n("se")) · claude \(n("personal"))"
    }

    // claude-se is gateway spend; claude is the CLI's figure for the Anthropic login, not a bill.
    func costHelp(_ c: DistillStatus.Cost) -> String {
        let rows = [("se", "claude-se"), ("personal", "claude")].compactMap { key, name -> String? in
            guard let s = c.byProfile?[key], s.n > 0, let med = s.median, let avg = s.mean else { return nil }
            return "\(name): \(s.n) runs, median \(money(med)), avg \(money(avg)), max \(money(s.max ?? 0)), total \(money(s.total))"
        }
        return (rows + ["claude is the CLI's cost figure on the Anthropic login, not a bill"]).joined(separator: "\n")
    }

    func line(_ symbol: String, _ text: String, _ detail: String?) -> some View {
        HStack(spacing: 6) {
            Image(systemName: symbol).font(.caption).frame(width: 16)
            Text(text).font(.callout).lineLimit(1)
            Spacer(minLength: 4)
            if let detail { Text(detail).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
        }
    }

    func when(_ date: Date) -> String {
        Calendar.current.isDateInToday(date) ? date.formatted(date: .omitted, time: .shortened)
            : date.formatted(.dateTime.weekday(.abbreviated).hour().minute())
    }

    func money(_ usd: Double) -> String { String(format: "$%.2f", usd) }
}

struct ServersTile: View {
    let mc: Board
    @State private var open: Set<String> = []
    @State private var listHeight: CGFloat = 0

    // One row per project; a project often serves several ports (a deck build spawns many).
    var groups: [(name: String, servers: [Server])] {
        Dictionary(grouping: mc.servers, by: \.name).map { ($0.key, $0.value.sorted { $0.port < $1.port }) }
            .sorted { $0.name < $1.name }
    }

    var body: some View {
        Tile {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Localhost").font(.headline)
                    Spacer()
                    Button { mc.refreshServers() } label: { Image(systemName: "arrow.clockwise") }
                        .buttonStyle(.plain).foregroundStyle(.secondary)
                }
                if mc.servers.isEmpty {
                    Text("Nothing served from ~").font(.subheadline).foregroundStyle(.secondary)
                }
                // Projects start collapsed; past ~360pt the list scrolls instead of growing off screen.
                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(groups, id: \.name) { g in row(g.name, g.servers) }
                    }
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { listHeight = $0 }
                }
                .frame(height: min(listHeight, 360))
                if !mc.servers.isEmpty {
                    Text("Click a port to open · right-click to stop").font(.caption2).foregroundStyle(.tertiary)
                }
            }
        }
    }

    func row(_ name: String, _ servers: [Server]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Button { if open.contains(name) { open.remove(name) } else { open.insert(name) } } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.right").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                        .rotationEffect(.degrees(open.contains(name) ? 90 : 0))
                    Text(name).font(.callout.weight(.medium)).lineLimit(1)
                    if let t = servers.first(where: { !$0.title.isEmpty })?.title {
                        Text(t).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Text(verbatim: "\(servers.count)").font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(servers[0].cwd.replacingOccurrences(of: NSHomeDirectory(), with: "~"))
            if open.contains(name) { FlowRow(servers) { s in
                Button { NSWorkspace.shared.open(URL(string: "http://localhost:\(s.port)")!) } label: {
                    Text(verbatim: ":\(s.port)").font(.system(.caption, design: .monospaced))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .glassEffect(.regular.interactive(), in: .capsule)
                }
                .buttonStyle(.plain)
                .help(s.title.isEmpty ? s.cmd : s.title)
                .contextMenu { Button("Stop \(s.cmd) (pid \(s.pid))") { mc.kill(s) } }
            } }
        }
        .padding(.vertical, 2)
    }
}

// Port chips wrap onto as many lines as they need.
struct FlowRow<Content: View>: View {
    let items: [Server]
    let content: (Server) -> Content
    init(_ items: [Server], @ViewBuilder content: @escaping (Server) -> Content) {
        self.items = items; self.content = content
    }
    var body: some View {
        WrapLayout(spacing: 4) { ForEach(items) { content($0) } }
    }
}

struct WrapLayout: Layout {
    var spacing: CGFloat
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        place(proposal.width ?? .infinity, subviews).size
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (v, p) in zip(subviews, place(bounds.width, subviews).points) {
            v.place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: .unspecified)
        }
    }
    func place(_ width: CGFloat, _ subviews: Subviews) -> (points: [CGPoint], size: CGSize) {
        var pts: [CGPoint] = [], x: CGFloat = 0, y: CGFloat = 0, line: CGFloat = 0, maxX: CGFloat = 0
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0, x + s.width > width { x = 0; y += line + spacing; line = 0 }
            pts.append(CGPoint(x: x, y: y)); x += s.width + spacing; line = max(line, s.height); maxX = max(maxX, x)
        }
        return (pts, CGSize(width: maxX, height: y + line))
    }
}
