import SpriteKit

// MARK: - Self-check

func check() {
    setvbuf(stdout, nil, _IONBF, 0)
    func run(seed: UInt64, move: Bool) -> Game {
        rng = SplitMix(s: seed)
        let g = Game(size: CGSize(width: 1280, height: 800)); g.headless = true; g.reset(); g.botMove = .zero
        while g.state != .dead, g.state != .won, g.t < 900 {
            if move { g.bot() } else if g.state == .levelUp { g.pick(0) }
            if g.state == .playing { g.step(1 / 60) }
            precondition(g.hp <= g.maxHP + 0.01 && g.enemies.count <= Game.enemyCap + 6, "bounds")
            precondition(g.levels.allSatisfy { $0.value <= 5 || ($0.value == 6 && g.lv($0.key.partner!) > 0) }, "evolved without partner")
        }
        print(move ? "bot " : "idle", "seed \(seed): \(g.state) at \(g.stamp(g.t)), level \(g.level), \(g.kills) kills,", g.levels.map { "\($0.key.rawValue) \($0.value)" }.sorted().joined(separator: ", "))
        return g
    }
    for s in 1...3 as ClosedRange<UInt64> { let g = run(seed: s, move: false); precondition(g.state == .dead && g.t < 300, "standing still should lose") }
    let bots = (1...6).map { run(seed: UInt64($0), move: true) }
    precondition(bots.allSatisfy { $0.level > 5 }, "bot should level up")
    let g = Game(size: CGSize(width: 1280, height: 800)); g.headless = true; g.reset()
    g.t = Game.runLength; g.step(1 / 60); g.warden!.hp = 0; g.hp = -1; g.step(1 / 60)
    precondition(g.state == .won, "killing the Warden should win")
    func replay() -> String { let g = run(seed: 9, move: true); return "\(g.t) \(g.kills) \(g.level)" }
    precondition(replay() == replay(), "same seed, same run")
    g.reset(); g.gems = [Gem(V(x: 900, y: 0), 1)]; g.take(.magnet); precondition(g.gems[0].pulled, "magnet")
    _ = g.add(.ghoul); g.enemies[0].pos = V(x: 50, y: 0); g.take(.bomb); g.reap(); precondition(g.enemies.isEmpty, "bomb")
    g.take(.chest); precondition(g.pending > 0, "chest")
    let k = Game(size: CGSize(width: 1280, height: 800)); k.headless = true
    func key(_ c: UInt16, _ down: Bool = true) {
        let e = NSEvent.keyEvent(with: down ? .keyDown : .keyUp, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: c)!
        if down { k.keyDown(with: e) } else { k.keyUp(with: e) }
    }
    key(49); precondition(k.state == .playing, "space starts")
    key(2); k.step(0.05); precondition(k.pos.x > 0, "D moves right"); key(2, false)
    key(126); k.step(0.05); precondition(k.pos.y > 0, "up arrow moves up"); key(126, false)
    let still = k.pos; k.step(0.05); precondition(k.pos == still, "letting go stops")
    key(35); precondition(k.state == .paused, "P pauses"); key(53); precondition(k.state == .playing, "Esc resumes")
    k.pending = 1; k.step(0.01); let first = k.offers[0], was = k.lv(first); key(18)
    precondition(k.lv(first) == was + 1 && k.state == .playing, "1 picks the first card")
    print("ok")
}

// MARK: - Film

struct Cut { let from, secs: CGFloat; let caption: String }

func filmGame(_ seed: UInt64) -> Game {
    _ = Tex.ground // built from the same random stream, so make it before seeding
    rng = SplitMix(s: seed)
    let g = Game(size: CGSize(width: 960, height: 540)); g.scaleMode = .aspectFit; g.manual = true; g.headless = true; g.reset(); g.botMove = .zero
    return g
}

// Lets the bot play one winning run and pipes the cuts to ffmpeg at 1080p60. No screen recording needed.
func film(_ path: String, trailer: Bool) {
    var seed: UInt64 = 0, most = 0
    for s in 1...10 as ClosedRange<UInt64> {
        let g = filmGame(s)
        while g.state != .dead, g.state != .won, g.t < 760 { g.bot(); if g.state == .playing { g.step(1 / 60) } }
        print("seed \(s): \(g.state) at \(g.stamp(g.t)), level \(g.level), \(g.kills) kills")
        if g.state == .won, g.kills > most { most = g.kills; seed = s; winAt = g.t }
    }
    guard most > 0 else { print("no winning run"); return }
    let cuts = trailer
        ? [Cut(from: 4, secs: 3, caption: "One of you."), Cut(from: 75, secs: 3, caption: "More of them."), Cut(from: 200, secs: 3, caption: "You move. Your weapons do the rest."),
           Cut(from: 330, secs: 3, caption: "Pick. Stack. Evolve."), Cut(from: 480, secs: 3.5, caption: "Last ten minutes."), Cut(from: winAt - 4, secs: 5.5, caption: "Then kill the Warden.")]
        : [Cut(from: 0, secs: 30, caption: ""), Cut(from: 120, secs: 20, caption: ""), Cut(from: 300, secs: 20, caption: ""), Cut(from: 480, secs: 15, caption: ""), Cut(from: winAt - 15, secs: 18, caption: "")]

    let w = 1920, h = 1080, dev = MTLCreateSystemDefaultDevice()!, q = dev.makeCommandQueue()!, ren = SKRenderer(device: dev)
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: w, height: h, mipmapped: false)
    d.usage = [.renderTarget, .shaderRead]; d.storageMode = .shared
    let tex = dev.makeTexture(descriptor: d)!
    let ff = Process(), pipe = Pipe()
    ff.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    ff.arguments = ["ffmpeg", "-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "bgra", "-s", "\(w)x\(h)", "-r", "60", "-i", "-", "-c:v", "libx264", "-preset", "veryfast", "-crf", "18", "-pix_fmt", "yuv420p", path]
    ff.standardInput = pipe; try! ff.run()
    var clock = 0.0, buf = Data(count: w * h * 4)
    func frame(_ g: Game) {
        clock += 1 / 60
        ren.scene = g; ren.update(atTime: clock)
        let p = MTLRenderPassDescriptor(), cb = q.makeCommandBuffer()!
        p.colorAttachments[0].texture = tex; p.colorAttachments[0].loadAction = .clear; p.colorAttachments[0].storeAction = .store
        ren.render(withViewport: CGRect(x: 0, y: 0, width: w, height: h), commandBuffer: cb, renderPassDescriptor: p)
        cb.commit(); cb.waitUntilCompleted()
        buf.withUnsafeMutableBytes { tex.getBytes($0.baseAddress!, bytesPerRow: w * 4, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0) }
        pipe.fileHandleForWriting.write(buf)
    }
    func title(_ secs: Int) {
        let g = Game(size: CGSize(width: 960, height: 540)); g.scaleMode = .aspectFit; g.manual = trailer; g.showOverlay()
        for _ in 0..<secs * 60 { frame(g) }
    }
    if !trailer { title(2) }
    let g = filmGame(seed)
    let cap = SKLabelNode(fontNamed: "Menlo-Bold"); cap.fontSize = 30; cap.position = V(x: 0, y: -190); cap.zPosition = 300; g.cam.addChild(cap)
    var slowest = 0.0
    for c in cuts {
        g.headless = true
        while g.t < c.from, g.state != .dead, g.state != .won { g.bot(); if g.state == .playing { g.step(1 / 60) } }
        g.headless = false; cap.text = c.caption
        var hold = 0
        for _ in 0..<Int(c.secs * 60) {
            hold = g.state == .levelUp ? hold + 1 : 0
            if hold == 1 { g.showOverlay() }
            // Same order as the search run above, so the replay is exact.
            if hold == 0 || hold > (trailer ? 22 : 60) {
                hold = 0; g.bot()
                let a = Date()
                if g.state == .playing { g.step(1 / 60); g.draw() }
                slowest = max(slowest, -a.timeIntervalSinceNow)
            }
            frame(g)
        }
        print("cut \(g.stamp(c.from)): \(g.state), \(g.enemies.count) enemies")
    }
    if trailer { title(3) }
    try! pipe.fileHandleForWriting.close(); ff.waitUntilExit()
    print(String(format: "slowest game step %.1f ms", slowest * 1000))
}
var winAt: CGFloat = 0
