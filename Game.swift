import AVFoundation
import SpriteKit

// MARK: - Game

final class Game: SKScene {
    enum State { case title, playing, levelUp, paused, dead, won }
    static let runLength: CGFloat = 600, enemyCap = 300

    var state = State.title
    var headless = false, manual = false // manual: the filmer steps the clock
    var keys = Set<UInt16>(), botMove: V?
    var pos = V.zero, hp: CGFloat = 100, t: CGFloat = 0, kills = 0, level = 1, xp = 0, pending = 0
    var levels: [Item: Int] = [:], offers: [Item] = []
    var enemies: [Enemy] = [], shots: [Shot] = [], gems: [Gem] = []
    var warden: Enemy?, elites = 0, pickups: [Pickup] = [], pickupCD: CGFloat = 12, swarmCD: CGFloat = 60
    var coins = 0, perks: [Perk: Int] = [:], music: AVAudioPlayer?
    var saves: Bool { !headless && !manual } // the bot never touches your coins or best time
    func perk(_ p: Perk) -> CGFloat { CGFloat(perks[p] ?? 0) }
    var spawnCD: CGFloat = 0, boltCD: CGFloat = 0, novaCD: CGFloat = 0, auraCD: CGFloat = 0, spin: CGFloat = 0
    var last: TimeInterval = 0

    let world = SKNode(), hud = SKNode(), overlay = SKNode(), cam = SKCameraNode()
    let hero = SKSpriteNode(texture: Tex.hero), auraNode = SKShapeNode(circleOfRadius: 100)
    let hpBar = SKSpriteNode(color: rgb(0xd8434e), size: CGSize(width: 44, height: 5))
    let xpBar = SKSpriteNode(color: rgb(0x6ff0e0), size: CGSize(width: 1, height: 10))
    let clock = SKLabelNode(fontNamed: "Menlo-Bold"), info = SKLabelNode(fontNamed: "Menlo-Bold"), gear = SKLabelNode(fontNamed: "Menlo")
    var tiles: [SKSpriteNode] = [], bladeNodes: [SKSpriteNode] = []

    func lv(_ i: Item) -> Int { levels[i] ?? 0 }
    var maxHP: CGFloat { 100 + 20 * CGFloat(lv(.heart)) + 10 * perk(.health) }
    var might: CGFloat { (1 + 0.15 * CGFloat(lv(.might))) * (1 + 0.05 * perk(.damage)) }
    var haste: CGFloat { pow(0.92, CGFloat(lv(.haste))) }
    var walk: CGFloat { 165 * (1 + 0.08 * CGFloat(lv(.boots)) + 0.03 * perk(.speed)) }
    var reach: CGFloat { 70 * (1 + 0.4 * CGFloat(lv(.magnet))) }
    var xpNeeded: Int { 5 + (level - 1) * 9 }
    var auraRadius: CGFloat { lv(.aura) == 6 ? 180 : 60 + 12 * CGFloat(lv(.aura)) }
    var spawnRadius: CGFloat { V(x: size.width, y: size.height).len / 2 + 60 }

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill
        anchorPoint = V(x: 0.5, y: 0.5)
        backgroundColor = rgb(0x1f2a2e)
        addChild(world); addChild(cam); camera = cam
        cam.addChild(hud); cam.addChild(overlay)
        hud.zPosition = 100; overlay.zPosition = 200
        hero.setScale(4); hero.zPosition = 15
        auraNode.fillColor = rgb(0x6fbf5a).withAlphaComponent(0.13); auraNode.strokeColor = rgb(0x6fbf5a).withAlphaComponent(0.45); auraNode.zPosition = 2
        hpBar.zPosition = 30
        xpBar.anchorPoint = V(x: 0, y: 1)
        clock.fontSize = 26; info.fontSize = 14; gear.fontSize = 12
        info.horizontalAlignmentMode = .right; gear.horizontalAlignmentMode = .left
        gear.numberOfLines = 0; gear.verticalAlignmentMode = .top
        for n in [xpBar, clock, info, gear] as [SKNode] { hud.addChild(n) }
        reset(); state = .title; showOverlay()
    }
    required init?(coder: NSCoder) { fatalError() }

    func reset() {
        world.removeAllChildren()
        tiles = []; bladeNodes = []; enemies = []; shots = []; gems = []
        pos = .zero; t = 0; kills = 0; level = 1; xp = 0; pending = 0; elites = 0; warden = nil
        spawnCD = 0; boltCD = 0; novaCD = 0; auraCD = 0; offers = []
        pickups = []; pickupCD = 12; swarmCD = 60; coins = 0
        perks = saves ? Dictionary(uniqueKeysWithValues: Perk.allCases.map { ($0, $0.level) }) : [:]
        levels = [saves ? heroes[UserDefaults.standard.integer(forKey: "hero") % heroes.count].item : .bolt: 1]; hp = maxHP
        for n in [hero, auraNode, hpBar] as [SKNode] { world.addChild(n) }
        state = .playing; showOverlay(); draw()
    }

    override func didChangeSize(_ old: CGSize) { if clock.parent != nil { draw(); showOverlay() } }

    override func update(_ now: TimeInterval) {
        let dt = min(CGFloat(now - last), 1 / 20); last = now
        if state == .playing, !manual { step(dt); draw() }
    }

    // MARK: Simulation

    func inputDir() -> V {
        if let b = botMove { return b }
        func on(_ a: UInt16, _ b: UInt16) -> CGFloat { keys.contains(a) || keys.contains(b) ? 1 : 0 }
        return V(x: on(2, 124) - on(0, 123), y: on(13, 126) - on(1, 125)).unit
    }

    func step(_ dt: CGFloat) {
        t += dt
        let dir = inputDir()
        pos = pos + dir * (walk * dt)
        if dir.x != 0 { hero.xScale = dir.x < 0 ? -4 : 4 }
        hero.zRotation = dir == .zero ? 0 : sin(t * 14) * 0.09
        hp = min(maxHP, hp + 0.35 * CGFloat(lv(.heart)) * dt)
        spawn(dt); moveEnemies(dt); fire(dt); moveShots(dt); reap(); collect(dt)
        guard state == .playing else { return } // the Warden fell this frame, a win stands even at 0 health
        if hp <= 0 { end(.dead) } else if pending > 0 { offer() }
    }

    func add(_ k: Kind) -> Enemy {
        let e = Enemy(k, pos + .polar(rnd(0...(2 * .pi)), spawnRadius), hpScale: 1 + t / 150 + t * t / 90000)
        enemies.append(e); world.addChild(e.node); return e
    }

    // Keeps a minimum crowd on screen that rises with the clock, so a strong build earns more XP, not a quiet field.
    func spawn(_ dt: CGFloat) {
        if warden == nil, t >= Self.runLength { warden = add(.warden) }
        if elites < Int(t / 120), t < Self.runLength { elites += 1; _ = add(.elite) }
        pickupCD -= dt; swarmCD -= dt
        if pickupCD <= 0, pickups.count < 6 {
            pickupCD = 20
            drop([.heart, .magnet, .bomb][Int.random(in: 0..<3, using: &rng)], pos + .polar(rnd(0...(2 * .pi)), rnd(220...380)))
        }
        let flock = 16 + Int(t / 25)
        if swarmCD <= 0, enemies.count + flock <= Self.enemyCap {
            swarmCD = 35
            let a = rnd(0...(2 * .pi))
            for _ in 0..<flock {
                let e = add(.bat)
                e.pos = pos + .polar(a, spawnRadius) + .polar(rnd(0...(2 * .pi)), rnd(0...130)); e.node.position = e.pos
                e.drift = .polar(a + .pi, 240)
            }
        }
        spawnCD -= dt
        guard spawnCD <= 0 else { return }
        spawnCD = 0.3
        let want = min(Self.enemyCap, 10 + Int(t * 0.42))
        for _ in 0..<min(max(0, want - enemies.count), 2 + Int(t / 45)) {
            let r = rnd(0...1), m = t / 60
            let k: Kind = m > 4 && r < 0.12 ? .brute : m > 2.5 && r < 0.45 ? .bones : m > 0.8 && r < 0.75 ? .ghoul : .bat
            _ = add(k)
        }
    }

    func drop(_ k: Pickup.Kind, _ p: V) { let d = Pickup(k, p); pickups.append(d); world.addChild(d.node) }
    func take(_ k: Pickup.Kind) {
        switch k {
        case .heart: hp = min(maxHP, hp + 30)
        case .magnet: for g in gems { g.pulled = true }
        case .bomb:
            for e in enemies where (e.pos - pos).len < spawnRadius { e.hp -= e.kind.hp >= 500 ? 400 : e.hp; e.flash = 0.1 }
            if !headless {
                let f = SKSpriteNode(color: .white, size: size); f.alpha = 0.5; hud.addChild(f)
                f.run(.sequence([.fadeOut(withDuration: 0.3), .removeFromParent()]))
            }
        case .chest: pending += rnd(0...1) < 0.25 ? 3 : 1; coins += 10
        }
    }

    func moveEnemies(_ dt: CGFloat) {
        // ponytail: O(n²) separation, fine at the 300 cap; use a grid if the cap goes up
        for i in enemies.indices {
            let a = enemies[i]
            for j in 0..<i {
                let b = enemies[j], dx = a.pos.x - b.pos.x, r = (a.kind.radius + b.kind.radius) * 0.8
                if abs(dx) > r { continue }
                let dy = a.pos.y - b.pos.y
                if abs(dy) > r { continue }
                let d = (dx * dx + dy * dy).squareRoot()
                if d < r, d > 0.01 {
                    let k = (r - d) * 0.25 / d, share = a.kind.radius / (a.kind.radius + b.kind.radius)
                    a.pos.x += dx * k * (1 - share); a.pos.y += dy * k * (1 - share)
                    b.pos.x -= dx * k * share; b.pos.y -= dy * k * share
                }
            }
            let to = pos - a.pos, d = to.len
            if d > spawnRadius * 1.35 { a.pos = pos + .polar(rnd(0...(2 * .pi)), spawnRadius); a.drift = nil; continue }
            a.pos = a.pos + (a.drift ?? to.unit * (a.kind.speed * (1 + t / 1500))) * dt + a.push * dt
            a.push = a.push * max(0, 1 - 9 * dt)
            a.bite -= dt; a.bladeCD -= dt; a.flash -= dt
            if d < a.kind.radius + 12, a.bite <= 0 {
                a.bite = 0.6; hp -= a.kind.dmg
                if !headless { hero.run(.sequence([.colorize(with: .red, colorBlendFactor: 0.8, duration: 0), .colorize(withColorBlendFactor: 0, duration: 0.2)])) }
            }
        }
    }

    func hurt(_ e: Enemy, _ d: CGFloat, from p: V, push: CGFloat) {
        e.hp -= d * might; e.flash = 0.08
        e.push = e.push + (e.pos - p).unit * (push * 14 / e.kind.radius)
    }
    func shoot(_ tex: SKTexture, _ v: V, _ d: CGFloat, _ pierce: Int) {
        let s = Shot(tex, pos, v, d, pierce); shots.append(s); world.addChild(s.node)
    }

    func fire(_ dt: CGFloat) {
        boltCD -= dt; novaCD -= dt; auraCD -= dt
        let b = lv(.bolt), n = lv(.nova), a = lv(.aura), o = lv(.blades)
        if b > 0, boltCD <= 0, !enemies.isEmpty {
            boltCD = (b == 6 ? 0.4 : 0.75) * haste
            let count = b == 6 ? 5 : (b + 1) / 2
            let near = enemies.map { ($0, ($0.pos - pos).len) }.filter { $0.1 < spawnRadius }.sorted { $0.1 < $1.1 }.prefix(count)
            for (e, _) in near { shoot(Tex.bolt, (e.pos - pos).unit * 480, 9 + 4 * CGFloat(b), b == 6 ? 8 : b / 2) }
        }
        if n > 0, novaCD <= 0 {
            novaCD = 2.4 * haste
            let count = n == 6 ? 30 : 6 + 2 * n, off = rnd(0...1)
            for i in 0..<count { shoot(Tex.spark, .polar((CGFloat(i) + off) / CGFloat(count) * 2 * .pi, 300), 8 + 4 * CGFloat(n), n == 6 ? 6 : 1) }
        }
        if a > 0, auraCD <= 0 {
            auraCD = 0.4 * haste
            for e in enemies where (e.pos - pos).len < auraRadius + e.kind.radius {
                hurt(e, 2 + 2 * CGFloat(a), from: pos, push: 25)
                if a == 6, e.hp <= 0 { hp = min(maxHP, hp + 0.4) }
            }
        }
        if o > 0 {
            spin += 3.2 / haste * dt
            for i in 0..<bladeCount {
                let p = bladePos(i)
                for e in enemies where e.bladeCD <= 0 && (e.pos - p).len < e.kind.radius + 14 {
                    e.bladeCD = 0.35; hurt(e, 8 + 4 * CGFloat(o), from: pos, push: 130)
                }
            }
        }
    }
    var bladeCount: Int { let o = lv(.blades); return o == 0 ? 0 : o == 6 ? 10 : o + 1 }
    func bladePos(_ i: Int) -> V { pos + .polar(spin + CGFloat(i) / CGFloat(bladeCount) * 2 * .pi, lv(.blades) == 6 ? 125 : 85) }

    func moveShots(_ dt: CGFloat) {
        for s in shots {
            s.pos = s.pos + s.vel * dt; s.life -= dt
            for e in enemies where e.hp > 0 && abs(e.pos.x - s.pos.x) < 80 && (e.pos - s.pos).len < e.kind.radius + 7 && s.hit.insert(e.id).inserted {
                hurt(e, s.dmg, from: s.pos - s.vel * 0.05, push: 90)
                s.pierce -= 1
                if s.pierce < 0 { s.life = 0; break }
            }
        }
        shots.removeAll { if $0.life <= 0 { $0.node.removeFromParent(); return true }; return false }
    }

    func reap() {
        let dead = enemies.filter { $0.hp <= 0 }
        guard !dead.isEmpty else { return }
        enemies.removeAll { $0.hp <= 0 }
        for e in dead {
            kills += 1
            if headless { e.node.removeFromParent() }
            else { e.node.run(.sequence([.group([.fadeOut(withDuration: 0.18), .scaleY(to: 0.5, duration: 0.18)]), .removeFromParent()])) }
            if e === warden { end(.won); return }
            if e.kind.xp == Kind.elite.xp { drop(.chest, e.pos) }
            // ponytail: past 400 gems on the ground, new XP folds into the last one
            if gems.count > 400 { gems[gems.count - 1].xp += e.kind.xp }
            else { let g = Gem(e.pos, e.kind.xp); gems.append(g); world.addChild(g.node) }
        }
    }

    func collect(_ dt: CGFloat) {
        gems.removeAll { g in
            let to = pos - g.pos, d = to.len
            if d < reach { g.pulled = true }
            if g.pulled { g.pos = g.pos + to.unit * min(d, 460 * dt) }
            guard d < 18 else { return false }
            xp += g.xp; g.node.removeFromParent(); return true
        }
        pickups.removeAll { p in
            guard (p.pos - pos).len < 34 else { return false }
            take(p.kind); p.node.removeFromParent(); return true
        }
        while xp >= xpNeeded { xp -= xpNeeded; level += 1; pending += 1 }
    }

    func canTake(_ i: Item) -> Bool {
        let l = lv(i)
        return l < 5 || (l == 5 && i.partner.map { lv($0) > 0 } ?? false)
    }
    func offer() {
        let pool = Item.allCases.filter(canTake).shuffled(using: &rng)
        // An evolution always makes the list once it's earned.
        offers = Array((pool.filter { lv($0) == 5 } + pool.filter { lv($0) < 5 }).prefix(3))
        if offers.isEmpty { pending = 0; hp = min(maxHP, hp + 30); return }
        state = .levelUp; showOverlay()
    }
    func pick(_ n: Int) {
        guard state == .levelUp, offers.indices.contains(n) else { return }
        let i = offers[n]
        levels[i] = lv(i) + 1; pending -= 1
        if i == .heart { hp += 20 }
        state = .playing
        if pending > 0 { offer() }
        if state == .playing { showOverlay() }
    }
    func end(_ s: State) {
        state = s
        if saves {
            let d = UserDefaults.standard
            coins = Int(CGFloat(coins + kills / 10 + (s == .won ? 100 : 0)) * (1 + 0.2 * perk(.greed)))
            d.set(max(Double(t), d.double(forKey: "best")), forKey: "best"); d.set(d.integer(forKey: "coins") + coins, forKey: "coins")
        }
        showOverlay()
    }

    // MARK: Input

    override func keyDown(with e: NSEvent) {
        if e.isARepeat { return }
        keys.insert(e.keyCode)
        let d = UserDefaults.standard
        if e.keyCode == 46 { d.set(!d.bool(forKey: "muted"), forKey: "muted"); music?.volume = d.bool(forKey: "muted") ? 0 : 0.5; showOverlay() }
        if [.title, .dead, .won].contains(state), let n = [18, 19, 20, 21, 23, 22, 26].firstIndex(of: e.keyCode) {
            if n < 3 { d.set(n, forKey: "hero") } else { Perk.allCases[n - 3].buy() }
            showOverlay()
        }
        switch (state, e.keyCode) {
        case (.levelUp, 18): pick(0)
        case (.levelUp, 19): pick(1)
        case (.levelUp, 20): pick(2)
        case (.title, 49), (.dead, 49), (.won, 49): reset()
        case (.playing, 35), (.playing, 53): pause()
        case (.paused, 35), (.paused, 53), (.paused, 49): state = .playing; showOverlay()
        default: break
        }
    }
    override func keyUp(with e: NSEvent) { keys.remove(e.keyCode) }
    override func mouseDown(with e: NSEvent) {
        guard state == .levelUp else { return }
        let p = e.location(in: overlay)
        for n in offers.indices where abs(p.x - CGFloat(n * 2 - offers.count + 1) * 120) < 112 && abs(p.y) < 85 { pick(n); return }
    }
    func pause() { if state == .playing { state = .paused; showOverlay() } }

    // MARK: Bot, for the self-check

    func bot() {
        if state == .levelUp { pick(offers.firstIndex { lv($0) == 5 } ?? offers.firstIndex { $0.isWeapon } ?? 0) }
        var v = V.zero
        for e in enemies {
            let d = pos - e.pos, l = d.len - e.kind.radius
            if l < 150 { v = v + d.unit * (e.kind.dmg * 40 / max(l, 8)) }
        }
        if let g = gems.min(by: { ($0.pos - pos).len < ($1.pos - pos).len }) { v = v + (g.pos - pos).unit * 14 }
        if let p = pickups.min(by: { ($0.pos - pos).len < ($1.pos - pos).len }) { v = v + (p.pos - pos).unit * 16 }
        let o = botMove ?? .zero
        botMove = manual ? (o * 0.88 + v.unit * 0.12) : v.unit // steadier hand on film
    }
}
