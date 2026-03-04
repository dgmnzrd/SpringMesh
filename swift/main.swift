import Cocoa
import SpriteKit

private let NX = 35
private let NY = 25
private let SPACING: CGFloat = 25.0

final class PointNode {
    var x: CGFloat
    var y: CGFloat
    var px: CGFloat
    var py: CGFloat
    let pinned: Bool

    init(x: CGFloat, y: CGFloat, pinned: Bool) {
        self.x = x
        self.y = y
        self.px = x
        self.py = y
        self.pinned = pinned
    }
}

final class Spring {
    let a: Int
    let b: Int
    let rest: CGFloat
    var active: Bool = true

    init(a: Int, b: Int, rest: CGFloat) {
        self.a = a
        self.b = b
        self.rest = rest
    }
}

@inline(__always)
private func hypot2(_ dx: CGFloat, _ dy: CGFloat) -> CGFloat {
    sqrt(dx * dx + dy * dy)
}

final class SpringScene: SKScene {
    private var points: [PointNode] = []
    private var springs: [Spring] = []

    private var mouseX: CGFloat = 0
    private var mouseY: CGFloat = 0
    private var leftDown: Bool = false
    private var rightDown: Bool = false

    private var pausedSim: Bool = false

    private let shadowNode = SKShapeNode()
    private let mainNode = SKShapeNode()

    override func didMove(to view: SKView) {
        backgroundColor = SKColor(calibratedRed: 10/255, green: 0, blue: 10/255, alpha: 1)

        shadowNode.strokeColor = SKColor(calibratedRed: 50/255, green: 0, blue: 150/255, alpha: 1)
        shadowNode.lineWidth = 2
        shadowNode.lineCap = .round

        mainNode.strokeColor = SKColor(calibratedRed: 200/255, green: 100/255, blue: 255/255, alpha: 1)
        mainNode.lineWidth = 1
        mainNode.lineCap = .round

        addChild(shadowNode)
        addChild(mainNode)

        resetMesh()
    }

    private func resetMesh() {
        points.removeAll(keepingCapacity: true)
        springs.removeAll(keepingCapacity: true)

        let offsetX = size.width / 4
        let offsetY: CGFloat = 50

        for y in 0..<NY {
            for x in 0..<NX {
                let px = CGFloat(x) * SPACING + offsetX
                let py = size.height - (CGFloat(y) * SPACING + offsetY) // <-- FIX
                points.append(PointNode(x: px, y: py, pinned: y == 0))
            }
        }

        for y in 0..<NY {
            for x in 0..<(NX - 1) {
                let i = y * NX + x
                springs.append(Spring(a: i, b: i + 1, rest: SPACING))
            }
        }

        for y in 0..<(NY - 1) {
            for x in 0..<NX {
                let i = y * NX + x
                springs.append(Spring(a: i, b: i + NX, rest: SPACING))
            }
        }
    }

    override func update(_ currentTime: TimeInterval) {
        if !pausedSim {
            for p in points {
                if p.pinned { continue }

                if leftDown {
                    let dx = p.x - mouseX
                    let dy = p.y - mouseY
                    if hypot2(dx, dy) < 40 {
                        p.x = mouseX
                        p.y = mouseY
                    }
                }

                let vx = (p.x - p.px) * 0.98
                let vy = (p.y - p.py) * 0.98

                p.px = p.x
                p.py = p.y

                p.x += vx
                p.y += vy - 0.3
            }

            for _ in 0..<5 {
                for s in springs where s.active {
                    let p1 = points[s.a]
                    let p2 = points[s.b]

                    let dx = p2.x - p1.x
                    let dy = p2.y - p1.y
                    var d = hypot2(dx, dy)
                    if d < 0.1 { d = 0.1 }

                    let midx = (p1.x + p2.x) * 0.5
                    let midy = (p1.y + p2.y) * 0.5

                    if d > 120 || (rightDown && hypot2(midx - mouseX, midy - mouseY) < 20) {
                        s.active = false
                        continue
                    }

                    let f = (s.rest - d) / d * 0.5

                    if !p1.pinned {
                        p1.x -= dx * f
                        p1.y -= dy * f
                    }
                    if !p2.pinned {
                        p2.x += dx * f
                        p2.y += dy * f
                    }
                }
            }
        }

        redraw()
    }

    private func redraw() {
        let shadow = CGMutablePath()
        let main = CGMutablePath()

        for s in springs where s.active {
            let p1 = points[s.a]
            let p2 = points[s.b]

            shadow.move(to: CGPoint(x: p1.x + 4, y: p1.y + 4))
            shadow.addLine(to: CGPoint(x: p2.x + 4, y: p2.y + 4))

            main.move(to: CGPoint(x: p1.x, y: p1.y))
            main.addLine(to: CGPoint(x: p2.x, y: p2.y))
        }

        shadowNode.path = shadow
        mainNode.path = main
    }

    override func mouseMoved(with event: NSEvent) {
        let p = convertPoint(fromView: event.locationInWindow)
        mouseX = p.x
        mouseY = p.y
    }

    override func mouseDragged(with event: NSEvent) {
        let p = convertPoint(fromView: event.locationInWindow)
        mouseX = p.x
        mouseY = p.y
    }

    override func mouseDown(with event: NSEvent) { leftDown = true }
    override func mouseUp(with event: NSEvent) { leftDown = false }

    override func rightMouseDown(with event: NSEvent) { rightDown = true }
    override func rightMouseUp(with event: NSEvent) { rightDown = false }

    override func keyDown(with event: NSEvent) {
        // Fallback local (igual lo capturamos global)
        if event.keyCode == 53 { // ESC
            NSApp.terminate(nil)
        } else if event.charactersIgnoringModifiers == " " {
            pausedSim.toggle()
        } else if event.charactersIgnoringModifiers?.lowercased() == "r" {
            resetMesh()
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    var window: NSWindow!
    var skView: SKView!
    var globalKeyMonitor: Any?
    var localKeyMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Ventana normal (con cerrar/minimizar) para no quedar atrapado
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1280, height: 720),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "SpringMesh (Swift)"
        window.center()
        window.makeKeyAndOrderFront(nil)
        window.delegate = self
        window.acceptsMouseMovedEvents = true

        skView = SKView(frame: window.contentView!.bounds)
        skView.autoresizingMask = [.width, .height]
        window.contentView?.addSubview(skView)

        let scene = SpringScene(size: skView.bounds.size)
        scene.scaleMode = .resizeFill
        skView.presentScene(scene)

        // Asegurar foco a la ventana y escena
        window.makeFirstResponder(scene)
        NSApp.activate(ignoringOtherApps: true)

        // Atajos estándar que siempre deben funcionar:
        // ESC, Cmd+Q, Cmd+W (aunque el scene pierda foco)
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 { // ESC
                NSApp.terminate(nil)
                return nil
            }
            if event.modifierFlags.contains(.command) {
                let c = event.charactersIgnoringModifiers?.lowercased()
                if c == "q" { NSApp.terminate(nil); return nil }
                if c == "w" { NSApp.terminate(nil); return nil }
            }
            return event
        }

        globalKeyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { event in
            // Último recurso: si la app por algo no tiene foco, ESC termina igual
            if event.keyCode == 53 { // ESC
                DispatchQueue.main.async { NSApp.terminate(nil) }
            }
            if event.modifierFlags.contains(.command) {
                let c = event.charactersIgnoringModifiers?.lowercased()
                if c == "q" || c == "w" {
                    DispatchQueue.main.async { NSApp.terminate(nil) }
                }
            }
        }
    }

    func windowWillClose(_ notification: Notification) {
        NSApp.terminate(nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let m = localKeyMonitor { NSEvent.removeMonitor(m) }
        if let m = globalKeyMonitor { NSEvent.removeMonitor(m) }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.activate(ignoringOtherApps: true)
app.run()