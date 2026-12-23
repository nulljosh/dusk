import AVFoundation
import SpriteKit

// MARK: - App

final class Delegate: NSObject, NSApplicationDelegate {
    let game = Game(size: CGSize(width: 1280, height: 800))
    var window: NSWindow!
    func applicationDidFinishLaunching(_: Notification) {
        let v = SKView(frame: CGRect(x: 0, y: 0, width: 1280, height: 800))
        v.ignoresSiblingOrder = true
        if let u = Bundle.main.url(forResource: "music", withExtension: "m4a"), let m = try? AVAudioPlayer(contentsOf: u) {
            m.numberOfLoops = -1; m.volume = UserDefaults.standard.bool(forKey: "muted") ? 0 : 0.5; m.play(); game.music = m
        }
        v.presentScene(game)
        window = NSWindow(contentRect: v.frame, styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.title = "Dusk"; window.contentView = v; window.contentMinSize = CGSize(width: 800, height: 520)
        window.collectionBehavior = .fullScreenPrimary
        window.center(); window.makeKeyAndOrderFront(nil); window.makeFirstResponder(v)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationDidResignActive(_: Notification) { game.keys = []; game.pause() }
    func applicationShouldTerminateAfterLastWindowClosed(_: NSApplication) -> Bool { true }
}

let app = NSApplication.shared
let args = CommandLine.arguments
if args.contains("--check") { check(); exit(0) }
if let i = args.firstIndex(of: "--film"), args.count > i + 1 { film(args[i + 1], trailer: args.contains("trailer")); exit(0) }
let delegate = Delegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
let menu = NSMenu(), appItem = NSMenuItem(), sub = NSMenu()
sub.addItem(withTitle: "Enter Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f").keyEquivalentModifierMask = [.command, .control]
sub.addItem(withTitle: "Quit Dusk", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
appItem.submenu = sub; menu.addItem(appItem); app.mainMenu = menu
app.run()
