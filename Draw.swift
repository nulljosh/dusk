import SpriteKit

extension Game {
    // MARK: Drawing

    func stamp(_ s: CGFloat) -> String { String(format: "%d:%02d", Int(s) / 60, Int(s) % 60) }

    func draw() {
        if headless { return }
        cam.position = pos; hero.position = pos
        let side: CGFloat = 512, nx = Int(size.width / side) + 3, ny = Int(size.height / side) + 3
        while tiles.count < nx * ny {
            let n = SKSpriteNode(texture: Tex.ground, size: CGSize(width: side, height: side)); tiles.append(n); world.addChild(n)
        }
        for (i, n) in tiles.enumerated() {
            n.isHidden = i >= nx * ny
            n.position = V(x: ((pos.x / side).rounded() + CGFloat(i % nx - nx / 2)) * side, y: ((pos.y / side).rounded() + CGFloat(i / nx - ny / 2)) * side)
        }
        for e in enemies {
            e.node.position = e.pos
            e.node.xScale = e.pos.x > pos.x ? -e.kind.scale : e.kind.scale
            e.node.colorBlendFactor = e.flash > 0 ? 0.8 : 0
        }
        for s in shots { s.node.position = s.pos }
        for g in gems { g.node.position = g.pos }
        while bladeNodes.count < bladeCount {
            let n = SKSpriteNode(texture: Tex.blade); n.setScale(4); n.zPosition = 16; bladeNodes.append(n); world.addChild(n)
        }
        for (i, n) in bladeNodes.enumerated() { n.position = bladePos(i); n.zRotation = spin * 3 }
        auraNode.isHidden = lv(.aura) == 0
        auraNode.position = pos; auraNode.setScale(auraRadius / 100)
        hpBar.position = pos - V(x: 0, y: 30); hpBar.xScale = max(0, hp / maxHP)

        let w = size.width / 2, h = size.height / 2
        xpBar.position = V(x: -w, y: h); xpBar.size.width = size.width * CGFloat(xp) / CGFloat(xpNeeded)
        clock.position = V(x: 0, y: h - 46); clock.text = warden == nil ? stamp(t) : "KILL THE WARDEN"
        info.position = V(x: w - 16, y: h - 36); info.text = "LV \(level)   \(kills) kills"
        gear.position = V(x: -w + 16, y: h - 22)
        gear.text = Item.allCases.filter { lv($0) > 0 }.map { lv($0) == 6 ? "\($0.evolved) *" : "\($0.rawValue) \(lv($0))" }.joined(separator: "\n")
    }

    func text(_ s: String, _ size: CGFloat, _ p: V, _ c: NSColor = rgb(0xf4f0e6), in n: SKNode) {
        let l = SKLabelNode(fontNamed: size > 15 ? "Menlo-Bold" : "Menlo")
        l.text = s; l.fontSize = size; l.fontColor = c; l.position = p; l.zPosition = 2; n.addChild(l)
    }
    func showOverlay() {
        overlay.removeAllChildren()
        hud.isHidden = state == .title; hero.isHidden = hud.isHidden; hpBar.isHidden = hud.isHidden
        if state == .paused { music?.pause() } else { music?.play() }
        guard state != .playing, !headless else { return }
        overlay.addChild(SKSpriteNode(color: NSColor.black.withAlphaComponent(0.62), size: size))
        let dim = rgb(0xb4b8c6)
        switch state {
        case .title:
            text("DUSK", 76, V(x: 0, y: 120), rgb(0xf7c948), in: overlay)
            text("Survive ten minutes. Then kill the Warden.", 15, V(x: 0, y: 80), in: overlay)
            if !manual { text("WASD or arrows to move. You attack on your own.", 13, V(x: 0, y: 55), dim, in: overlay); menu() }
        case .paused:
            text("Paused", 44, .zero, in: overlay); text("P to go on", 14, V(x: 0, y: -36), dim, in: overlay)
        case .dead, .won:
            text(state == .won ? "You made it to dawn" : "You died", 44, V(x: 0, y: 125), state == .won ? rgb(0xf7c948) : rgb(0xd8434e), in: overlay)
            text("\(stamp(t))   level \(level)   \(kills) kills" + (saves ? "   +\(coins) coins" : ""), 16, V(x: 0, y: 80), in: overlay)
            if !manual { menu() }
        case .levelUp:
            text("Level \(level)", 34, V(x: 0, y: 130), rgb(0x6ff0e0), in: overlay)
            for (n, i) in offers.enumerated() {
                let l = lv(i), evo = l == 5 && i.isWeapon
                let card = SKShapeNode(rectOf: CGSize(width: 224, height: 170), cornerRadius: 8)
                card.position = V(x: CGFloat(n * 2 - offers.count + 1) * 120, y: 0); card.zPosition = 1
                card.fillColor = rgb(0x1b1a2b); card.strokeColor = evo ? rgb(0xf7c948) : i.color; card.lineWidth = evo ? 4 : 2
                text(evo ? i.evolved : i.rawValue, 22, V(x: 0, y: 40), i.color, in: card)
                text(evo ? "Evolves \(i.rawValue)" : l == 0 ? "New" : "Level \(l + 1)", 13, V(x: 0, y: 14), in: card)
                text(i.blurb, 12, V(x: 0, y: -14), dim, in: card)
                if let p = i.partner, !evo { text("Evolves with \(p.rawValue)", 11, V(x: 0, y: -34), dim, in: card) }
                text("\(n + 1)", 18, V(x: 0, y: -68), in: card)
                overlay.addChild(card)
            }
        case .playing: break
        }
    }

    // Pick a hero, spend coins, start. Shared by the title and the end screens.
    func menu() {
        let d = UserDefaults.standard, on = d.integer(forKey: "hero") % heroes.count, dim = rgb(0xb4b8c6)
        for (n, h) in heroes.enumerated() {
            text("\(n + 1) \(h.name)", 18, V(x: CGFloat(n - 1) * 150, y: 10), n == on ? rgb(0xf7c948) : dim, in: overlay)
            text(h.item.rawValue, 12, V(x: CGFloat(n - 1) * 150, y: -8), n == on ? rgb(0xf4f0e6) : dim, in: overlay)
        }
        let c = d.integer(forKey: "coins"), best = d.double(forKey: "best")
        text("\(c) coins" + (best > 0 ? "   best \(stamp(best))" : ""), 14, V(x: 0, y: -48), rgb(0xf7c948), in: overlay)
        for (n, p) in Perk.allCases.enumerated() {
            let full = p.level >= Perk.top
            text("\(n + 4) \(p.rawValue)   \(p.level)/\(Perk.top)   \(full ? "full" : "\(p.cost) coins")", 13, V(x: 0, y: -74 - CGFloat(n) * 21), !full && c >= p.cost ? rgb(0xf4f0e6) : dim, in: overlay)
        }
        text("Space to start", 20, V(x: 0, y: -185), in: overlay)
        text("M turns the music \(d.bool(forKey: "muted") ? "on" : "off")", 12, V(x: 0, y: -210), dim, in: overlay)
    }
}
