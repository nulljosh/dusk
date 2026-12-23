import SpriteKit

// MARK: - Helpers

struct SplitMix: RandomNumberGenerator {
    var s: UInt64
    mutating func next() -> UInt64 {
        s &+= 0x9E3779B97F4A7C15
        var z = s
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
var rng = SplitMix(s: UInt64(Date().timeIntervalSince1970 * 1000))
func rnd(_ r: ClosedRange<CGFloat>) -> CGFloat { CGFloat.random(in: r, using: &rng) }

typealias V = CGPoint
func + (a: V, b: V) -> V { V(x: a.x + b.x, y: a.y + b.y) }
func - (a: V, b: V) -> V { V(x: a.x - b.x, y: a.y - b.y) }
func * (a: V, k: CGFloat) -> V { V(x: a.x * k, y: a.y * k) }
extension CGPoint {
    var len: CGFloat { (x * x + y * y).squareRoot() }
    var unit: V { let l = len; return l > 0 ? self * (1 / l) : .zero }
    static func polar(_ a: CGFloat, _ r: CGFloat) -> V { V(x: cos(a) * r, y: sin(a) * r) }
}
func rgb(_ h: UInt32) -> NSColor {
    NSColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: 1)
}

// MARK: - Pixel art

let palette: [Character: UInt32] = [
    "k": 0x14101f, "w": 0xf4f0e6, "s": 0xe8b48c, "r": 0xd8434e, "R": 0x8c2438, "b": 0x4f7bd9, "B": 0x2d4488,
    "y": 0xf7c948, "o": 0xd98232, "g": 0x6fbf5a, "G": 0x39703f, "p": 0x9a62d0, "P": 0x553080, "c": 0x6ff0e0, "n": 0x7a5238, "a": 0x9aa0b4,
]
func bitmap(_ w: Int, _ h: Int, _ draw: (CGContext) -> Void) -> SKTexture {
    let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    draw(c)
    let t = SKTexture(cgImage: c.makeImage()!)
    t.filteringMode = .nearest
    return t
}
func art(_ rows: String) -> SKTexture {
    let r = rows.split(separator: "/").map(Array.init)
    return bitmap(r[0].count, r.count) { c in
        for (y, row) in r.enumerated() {
            for (x, ch) in row.enumerated() {
                guard let h = palette[ch] else { continue }
                c.setFillColor(rgb(h).cgColor)
                c.fill(CGRect(x: x, y: r.count - 1 - y, width: 1, height: 1))
            }
        }
    }
}
enum Tex {
    static let hero = art("..BBBB..../.BbbbbB.../BbbbbbbB../.BskskB.../.BssssB.../.rBssBr.../rbbBBbbr../sbbyybbs../.bbbbbb.../.nn..nn...")
    static let bat = art("P..kk..P/PPkppkPP/PpryyrpP/PP.pp.PP/P..PP..P")
    static let ghoul = art(".GGGG./GggggG/GrggrG/GggggG/.GkkG./gGggGg/g.gg.g/..GG../.G..G.")
    static let bones = art(".wwww./wwwwww/wkwwkw/wwkkww/.wkkw./a.ww.a/.aaaa./..ww../.a..a.")
    static let brute = art(".RRRRRR./RrrrrrrR/RryrryrR/RrrrrrrR/RrkwwkrR/.RrrrrR./rRrrrrRr/rRRrrRRr/r.RRRR.r/..R..R..")
    static let warden = art("y..y..y..y/yyyyyyyyyy/.PPPPPPPP./PppppppppP/PprrpprrpP/PpprpprppP/PppppppppP/PpwkwkwkpP/.PppppppP./pPPppppPPp/pPPPPPPPPp/p.PPPPPP.p/..PP..PP..")
    static let gem = art("..c../.cwc./ccccc/.ccc./..c..")
    static let bigGem = art("..y../.ywy./yyyyy/.yyy./..y..")
    static let heart = art(".rr.rr./rwrrrrr/rrrrrrr/.rrrrr./..rrr../...r...")
    static let magnet = art("rr..rr/rr..rr/rr..rr/rr..rr/rrrrrr/.rrrr.".replacingOccurrences(of: "rr..rr/rr..rr/rr", with: "ww..ww/rr..rr/rr"))
    static let bomb = art("....oy./...n.../.kkkk../kaakkk./kakkkk./kkkkkk./.kkkk..")
    static let chest = art(".nnnnnnn./nooooooon/nnnnynnnn/nooyyyoon/nooooooon/nnnnnnnnn")
    static let bolt = art(".yy./ywwy/ywwy/.yy.")
    static let spark = art(".oo./orro/orro/.oo.")
    static let blade = art("..w../.waw./wawaw/.waw./..w..")
    static let ground = bitmap(128, 128) { c in
        c.setFillColor(rgb(0x1f2a2e).cgColor); c.fill(CGRect(x: 0, y: 0, width: 128, height: 128))
        for i in 0..<170 {
            c.setFillColor(rgb(i % 3 == 0 ? 0x2c3d3a : i % 3 == 1 ? 0x19222a : 0x26363a).cgColor)
            c.fill(CGRect(x: Int(rnd(0...126)), y: Int(rnd(0...126)), width: i % 5 == 0 ? 2 : 1, height: i % 4 == 0 ? 2 : 1))
        }
    }
}

// MARK: - Rules

enum Item: String, CaseIterable {
    case bolt = "Bolt", blades = "Blades", aura = "Aura", nova = "Nova"
    case might = "Might", haste = "Haste", boots = "Boots", heart = "Heart", magnet = "Magnet"
    var isWeapon: Bool { partner != nil }
    var partner: Item? {
        switch self { case .bolt: .haste; case .blades: .boots; case .aura: .heart; case .nova: .might; default: nil }
    }
    var evolved: String {
        switch self { case .bolt: "Storm"; case .blades: "Halo"; case .aura: "Blight"; case .nova: "Sunburst"; default: rawValue }
    }
    var blurb: String {
        switch self {
        case .bolt: "Fires at the closest enemy"
        case .blades: "Blades circle around you"
        case .aura: "Burns anything near you"
        case .nova: "Bursts in every direction"
        case .might: "+15% damage"
        case .haste: "Weapons fire 8% faster"
        case .boots: "Move 8% faster"
        case .heart: "+20 health, slow healing"
        case .magnet: "Pick up gems from further"
        }
    }
    var color: NSColor {
        switch self { case .bolt: rgb(0xf7c948); case .blades: rgb(0xf4f0e6); case .aura: rgb(0x6fbf5a); case .nova: rgb(0xd98232); default: rgb(0x6f9bff) }
    }
}

struct Kind {
    let tex: SKTexture; let hp, speed, dmg, radius: CGFloat; let xp: Int; let scale: CGFloat
    static let bat = Kind(tex: Tex.bat, hp: 8, speed: 95, dmg: 5, radius: 13, xp: 1, scale: 4)
    static let ghoul = Kind(tex: Tex.ghoul, hp: 18, speed: 62, dmg: 8, radius: 15, xp: 1, scale: 4)
    static let bones = Kind(tex: Tex.bones, hp: 32, speed: 80, dmg: 10, radius: 15, xp: 2, scale: 4)
    static let brute = Kind(tex: Tex.brute, hp: 110, speed: 58, dmg: 18, radius: 24, xp: 6, scale: 5)
    static let elite = Kind(tex: Tex.brute, hp: 700, speed: 78, dmg: 25, radius: 44, xp: 30, scale: 10)
    static let warden = Kind(tex: Tex.warden, hp: 2000, speed: 115, dmg: 35, radius: 62, xp: 0, scale: 13)
}

final class Enemy {
    static var made = 0
    let id: Int
    var drift: V? // swarm bats fly straight through instead of chasing
    let kind: Kind, node: SKSpriteNode
    var pos: V, hp: CGFloat, push = V.zero, bite: CGFloat = 0, bladeCD: CGFloat = 0, flash: CGFloat = 0
    init(_ k: Kind, _ p: V, hpScale: CGFloat) {
        Self.made += 1; id = Self.made
        kind = k; pos = p; hp = k.hp * hpScale
        node = SKSpriteNode(texture: k.tex); node.setScale(k.scale); node.position = p; node.zPosition = 10
        node.color = .white
    }
}
final class Shot {
    let node: SKSpriteNode, vel: V, dmg: CGFloat
    var pos: V, life: CGFloat = 1.6, pierce: Int, hit = Set<Int>()
    init(_ t: SKTexture, _ p: V, _ v: V, _ d: CGFloat, _ n: Int) {
        node = SKSpriteNode(texture: t); node.setScale(3); node.position = p; node.zPosition = 20
        pos = p; vel = v; dmg = d; pierce = n
    }
}
final class Gem {
    let node: SKSpriteNode; var pos: V, xp: Int, pulled = false
    init(_ p: V, _ x: Int) {
        node = SKSpriteNode(texture: x >= 6 ? Tex.bigGem : Tex.gem); node.setScale(x >= 30 ? 5 : 3); node.position = p; node.zPosition = 5
        pos = p; xp = x
    }
}

final class Pickup {
    enum Kind: CaseIterable { case heart, magnet, bomb, chest }
    let kind: Kind, pos: V, node: SKSpriteNode
    init(_ k: Kind, _ p: V) {
        kind = k; pos = p
        node = SKSpriteNode(texture: k == .heart ? Tex.heart : k == .magnet ? Tex.magnet : k == .bomb ? Tex.bomb : Tex.chest)
        node.setScale(4); node.position = p; node.zPosition = 6
        node.run(.repeatForever(.sequence([.moveBy(x: 0, y: 6, duration: 0.5), .moveBy(x: 0, y: -6, duration: 0.5)])))
    }
}

// Bought with coins between runs and kept for good.
enum Perk: String, CaseIterable {
    case health = "Health +10", damage = "Damage +5%", speed = "Speed +3%", greed = "Coins +20%"
    static let top = 5
    var level: Int { UserDefaults.standard.integer(forKey: "perk.\(self)") }
    var cost: Int { 40 * (level + 1) }
    func buy() {
        let d = UserDefaults.standard, c = d.integer(forKey: "coins")
        guard level < Self.top, c >= cost else { return }
        d.set(c - cost, forKey: "coins"); d.set(level + 1, forKey: "perk.\(self)")
    }
}
let heroes: [(name: String, item: Item)] = [("Mage", .bolt), ("Knight", .blades), ("Witch", .aura)]
