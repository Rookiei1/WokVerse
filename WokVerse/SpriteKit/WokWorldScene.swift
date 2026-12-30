import SpriteKit
import UIKit

/// Interactive 2D flat side-scrolling SpriteKit world for WokVerse.
/// Supports tap-to-walk, tap-on-NPC, tap-on-interactive-prop, drag-to-pan camera,
/// live day/night sky transitions, weather particles, speech bubbles, and upgradeable room/town visuals.
final class WokWorldScene: SKScene, WokWorldCommandHandler {

    weak var gameEngine: GameEngine?

    private let worldLayer = SKNode()
    private let backgroundLayer = SKNode()
    private let propLayer = SKNode()
    private let actorLayer = SKNode()
    private let fxLayer = SKNode()
    private let cameraNode = SKCameraNode()

    private var playerNode: SKSpriteNode!
    private var npcNodes: [NPCID: SKSpriteNode] = [:]
    private var speechBubbleNode: SKNode?

    private var currentState: GameState = GameState()
    private var currentWorldWidth: CGFloat = 540
    private var groundY: CGFloat = 76
    private var isDraggingCamera = false
    private var dragStartX: CGFloat = 0
    private var cameraStartX: CGFloat = 0
    private var didMoveTouch = false

    private var walkAnimationTimer: TimeInterval = 0
    private var walkPhase: Int = 0
    private var isWalking: Bool = false
    private var targetWalkX: CGFloat = 220

    private let ink = UIColor(red: 0.11, green: 0.11, blue: 0.15, alpha: 1)

    // MARK: - Scene Lifecycle

    override func didMove(to view: SKView) {
        backgroundColor = .black
        anchorPoint = CGPoint(x: 0, y: 0)
        scaleMode = .resizeFill

        if worldLayer.parent == nil {
            addChild(worldLayer)
            worldLayer.addChild(backgroundLayer)
            worldLayer.addChild(propLayer)
            worldLayer.addChild(actorLayer)
            worldLayer.addChild(fxLayer)

            camera = cameraNode
            addChild(cameraNode)
        }

        if let engine = gameEngine {
            currentState = engine.state
            rebuildScene(for: engine.state.currentLocation, state: engine.state, resetPlayerX: true)
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard size.width > 10, size.height > 10 else { return }
        rebuildScene(for: currentState.currentLocation, state: currentState, resetPlayerX: false)
    }

    // MARK: - WokWorldCommandHandler

    func transitionToLocation(_ location: LocationID, state: GameState) {
        currentState = state
        let fade = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.25, duration: 0.12),
            SKAction.run { [weak self] in
                self?.rebuildScene(for: location, state: state, resetPlayerX: true)
            },
            SKAction.fadeAlpha(to: 1.0, duration: 0.18)
        ])
        worldLayer.run(fade)
    }

    func movePlayerTo(x: CGFloat, actionHint: String?) {
        let clamped = min(max(48, x), currentWorldWidth - 48)
        targetWalkX = clamped
        isWalking = true
        if let hint = actionHint {
            showSpeechBubble(text: hint, forNPC: nil)
        }
    }

    func refreshVisualState(_ state: GameState) {
        let needsRebuild = state.currentLocation != currentState.currentLocation
            || state.timeSlot != currentState.timeSlot
            || state.ownedUpgrades != currentState.ownedUpgrades
        currentState = state
        if needsRebuild {
            rebuildScene(for: state.currentLocation, state: state, resetPlayerX: false)
        } else {
            updatePlayerTexture()
        }
    }

    func showSpeechBubble(text: String, forNPC npc: NPCID?) {
        speechBubbleNode?.removeFromParent()
        let anchorNode: SKNode
        if let npc, let found = npcNodes[npc] {
            anchorNode = found
        } else if let playerNode {
            anchorNode = playerNode
        } else {
            return
        }

        let trimmed = String(text.prefix(46))
        let bubble = SKNode()
        bubble.zPosition = 200

        let label = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        label.text = trimmed
        label.fontSize = 11.5
        label.fontColor = ink
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        label.preferredMaxLayoutWidth = 175
        label.numberOfLines = 2

        let boxW = min(194, max(78, label.frame.width + 20))
        let boxH = max(30, label.frame.height + 14)
        let bg = SKShapeNode(rectOf: CGSize(width: boxW, height: boxH), cornerRadius: 11)
        bg.fillColor = UIColor(red: 0.99, green: 0.98, blue: 0.95, alpha: 0.97)
        bg.strokeColor = ink
        bg.lineWidth = 2.0
        bubble.addChild(bg)
        bubble.addChild(label)

        // Tail triangle
        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: -5, y: -boxH / 2 + 1))
        tail.addLine(to: CGPoint(x: 5, y: -boxH / 2 + 1))
        tail.addLine(to: CGPoint(x: 0, y: -boxH / 2 - 7))
        tail.closeSubpath()
        let tailNode = SKShapeNode(path: tail)
        tailNode.fillColor = bg.fillColor
        tailNode.strokeColor = ink
        tailNode.lineWidth = 1.8
        bubble.addChild(tailNode)

        let yOffset: CGFloat = (npc == .mochi) ? 56 : 112
        bubble.position = CGPoint(x: anchorNode.position.x, y: anchorNode.position.y + yOffset)
        bubble.setScale(0.75)
        fxLayer.addChild(bubble)
        speechBubbleNode = bubble

        bubble.run(SKAction.sequence([
            SKAction.scale(to: 1.0, duration: 0.14),
            SKAction.wait(forDuration: 3.4),
            SKAction.fadeOut(withDuration: 0.35),
            SKAction.removeFromParent()
        ]))
    }

    func spawnFeedbackPopup(text: String, positive: Bool, atX: CGFloat?) {
        let xPos = atX ?? playerNode?.position.x ?? (currentWorldWidth / 2)
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = text
        label.fontSize = 16
        label.fontColor = positive
            ? UIColor(red: 1.0, green: 0.85, blue: 0.32, alpha: 1)
            : UIColor(red: 1.0, green: 0.45, blue: 0.42, alpha: 1)
        label.position = CGPoint(x: xPos, y: groundY + 115)
        label.zPosition = 220

        let shadow = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        shadow.text = text
        shadow.fontSize = 16
        shadow.fontColor = ink
        shadow.position = CGPoint(x: 1.5, y: -1.5)
        shadow.zPosition = -1
        label.addChild(shadow)

        fxLayer.addChild(label)
        label.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: 46, duration: 0.95),
                SKAction.sequence([
                    SKAction.wait(forDuration: 0.45),
                    SKAction.fadeOut(withDuration: 0.5)
                ])
            ]),
            SKAction.removeFromParent()
        ]))
    }

    func startWokTossMiniGame() {
        // Handled cleanly by SwiftUI switching into WokTossGameScene overlay
    }

    // MARK: - Scene Builder

    private func rebuildScene(for location: LocationID, state: GameState, resetPlayerX: Bool) {
        let prevX = playerNode?.position.x ?? 200
        backgroundLayer.removeAllChildren()
        propLayer.removeAllChildren()
        actorLayer.removeAllChildren()
        fxLayer.removeAllChildren()
        npcNodes.removeAll()
        speechBubbleNode = nil

        currentWorldWidth = max(size.width, location.worldWidth)
        groundY = max(56, size.height * 0.22)

        drawSkyAndBackdrop(for: location, time: state.timeSlot)
        drawLocationEnvironment(for: location, state: state)
        spawnNPCs(for: location)

        // Player Wok Node
        let startX: CGFloat
        if resetPlayerX {
            startX = location == .apartment ? 225 : min(currentWorldWidth * 0.32, 260)
        } else {
            startX = min(max(48, prevX), currentWorldWidth - 48)
        }
        targetWalkX = startX
        isWalking = false

        let pTex = WokCharacterRenderer.playerTexture(
            outfit: state.equippedOutfit,
            face: state.currentMoodFace,
            walkPhase: 0
        )
        playerNode = SKSpriteNode(texture: pTex, size: CGSize(width: 90, height: 122))
        playerNode.anchorPoint = CGPoint(x: 0.5, y: 0.05)
        playerNode.position = CGPoint(x: startX, y: groundY)
        playerNode.zPosition = 80
        actorLayer.addChild(playerNode)

        // Subtle idle breathing pulse
        let breathe = SKAction.repeatForever(SKAction.sequence([
            SKAction.scaleY(to: 1.022, duration: 1.15),
            SKAction.scaleY(to: 0.992, duration: 1.15)
        ]))
        playerNode.run(breathe, withKey: "breathe")

        centerCamera(onX: startX, animated: false)
    }

    private func drawSkyAndBackdrop(for location: LocationID, time: TimeSlot) {
        let h = max(240, size.height)
        let w = currentWorldWidth

        let skyColor: UIColor
        let horizonColor: UIColor
        switch time {
        case .morning:
            skyColor = UIColor(red: 0.48, green: 0.72, blue: 0.94, alpha: 1)
            horizonColor = UIColor(red: 0.98, green: 0.84, blue: 0.66, alpha: 1)
        case .noon:
            skyColor = UIColor(red: 0.36, green: 0.68, blue: 0.95, alpha: 1)
            horizonColor = UIColor(red: 0.78, green: 0.91, blue: 0.99, alpha: 1)
        case .evening:
            skyColor = UIColor(red: 0.28, green: 0.24, blue: 0.48, alpha: 1)
            horizonColor = UIColor(red: 0.94, green: 0.54, blue: 0.34, alpha: 1)
        case .night:
            skyColor = UIColor(red: 0.09, green: 0.11, blue: 0.22, alpha: 1)
            horizonColor = UIColor(red: 0.20, green: 0.19, blue: 0.36, alpha: 1)
        case .lateNight:
            skyColor = UIColor(red: 0.05, green: 0.06, blue: 0.14, alpha: 1)
            horizonColor = UIColor(red: 0.12, green: 0.13, blue: 0.24, alpha: 1)
        }

        // Layered flat sky bands for crisp indie 2D vibe
        let topBand = SKSpriteNode(color: skyColor, size: CGSize(width: w + 40, height: h))
        topBand.anchorPoint = .zero
        topBand.position = CGPoint(x: -20, y: 0)
        backgroundLayer.addChild(topBand)

        let lowBand = SKSpriteNode(color: horizonColor.withAlphaComponent(0.62), size: CGSize(width: w + 40, height: h * 0.46))
        lowBand.anchorPoint = .zero
        lowBand.position = CGPoint(x: -20, y: groundY)
        backgroundLayer.addChild(lowBand)

        // Stars & Moon at night or Clouds during day (for outdoor scenes)
        if location != .apartment && location != .office {
            if time.isDark {
                let moon = SKShapeNode(circleOfRadius: 20)
                moon.fillColor = UIColor(red: 1.0, green: 0.95, blue: 0.78, alpha: 0.92)
                moon.strokeColor = .clear
                moon.position = CGPoint(x: w * 0.76, y: h * 0.78)
                backgroundLayer.addChild(moon)

                for i in 0..<18 {
                    let sx = CGFloat((i * 73 + 41) % Int(max(200, w)))
                    let sy = h * 0.54 + CGFloat((i * 37) % Int(max(60, h * 0.38)))
                    let star = SKShapeNode(circleOfRadius: i % 3 == 0 ? 2.2 : 1.3)
                    star.fillColor = UIColor(red: 1, green: 0.97, blue: 0.85, alpha: 0.85)
                    star.strokeColor = .clear
                    star.position = CGPoint(x: sx, y: sy)
                    backgroundLayer.addChild(star)
                }
            } else {
                for i in 0..<4 {
                    let cloud = makeCloud()
                    cloud.position = CGPoint(x: CGFloat(120 + i * 210), y: h * 0.74 + CGFloat((i % 2) * 24))
                    backgroundLayer.addChild(cloud)
                    let drift = SKAction.repeatForever(SKAction.sequence([
                        SKAction.moveBy(x: 34, y: 0, duration: 8.0),
                        SKAction.moveBy(x: -34, y: 0, duration: 8.0)
                    ]))
                    cloud.run(drift)
                }
            }

            // Distant 2D city silhouette
            var bx: CGFloat = 0
            var idx = 0
            while bx < w + 80 {
                let bw = CGFloat(54 + (idx * 23) % 44)
                let bh = CGFloat(78 + (idx * 37) % 105)
                let bColor = time.isDark
                    ? UIColor(red: 0.10, green: 0.12, blue: 0.22, alpha: 1)
                    : UIColor(red: 0.42, green: 0.48, blue: 0.62, alpha: 0.68)
                let bldg = SKShapeNode(rect: CGRect(x: bx, y: groundY, width: bw, height: bh))
                bldg.fillColor = bColor
                bldg.strokeColor = ink.withAlphaComponent(0.35)
                bldg.lineWidth = 1.5
                backgroundLayer.addChild(bldg)

                if time.isDark {
                    for wy in stride(from: groundY + 18, to: groundY + bh - 14, by: 16) {
                        for wx in stride(from: bx + 8, to: bx + bw - 12, by: 14) {
                            if Int(wx + wy) % 3 != 0 {
                                let win = SKSpriteNode(color: UIColor(red: 1.0, green: 0.83, blue: 0.44, alpha: 0.78), size: CGSize(width: 6, height: 8))
                                win.position = CGPoint(x: wx, y: wy)
                                backgroundLayer.addChild(win)
                            }
                        }
                    }
                }
                bx += bw - 4
                idx += 1
            }
        }
    }

    private func drawLocationEnvironment(for location: LocationID, state: GameState) {
        let w = currentWorldWidth
        let h = max(240, size.height)

        switch location {
        case .apartment:
            // Cozy studio wall with subtle vertical paneling & warm wood floor
            let wallColor = state.timeSlot.isDark
                ? UIColor(red: 0.18, green: 0.19, blue: 0.26, alpha: 1)
                : UIColor(red: 0.94, green: 0.90, blue: 0.82, alpha: 1)
            let wall = SKSpriteNode(color: wallColor, size: CGSize(width: w, height: h - groundY))
            wall.anchorPoint = .zero
            wall.position = CGPoint(x: 0, y: groundY)
            backgroundLayer.addChild(wall)

            // Subtle wallpaper stripes & wainscot trim
            let stripeColor = state.timeSlot.isDark
                ? UIColor.white.withAlphaComponent(0.035)
                : UIColor.black.withAlphaComponent(0.03)
            for sx in stride(from: CGFloat(18), to: w, by: 44) {
                let stripe = SKSpriteNode(color: stripeColor, size: CGSize(width: 14, height: h - groundY))
                stripe.anchorPoint = .zero
                stripe.position = CGPoint(x: sx, y: groundY)
                backgroundLayer.addChild(stripe)
            }
            let wainscot = SKSpriteNode(
                color: state.timeSlot.isDark
                    ? UIColor(red: 0.24, green: 0.25, blue: 0.33, alpha: 1)
                    : UIColor(red: 0.88, green: 0.83, blue: 0.74, alpha: 1),
                size: CGSize(width: w, height: 64)
            )
            wainscot.anchorPoint = .zero
            wainscot.position = CGPoint(x: 0, y: groundY)
            backgroundLayer.addChild(wainscot)
            let trimLine = SKSpriteNode(color: ink.withAlphaComponent(0.35), size: CGSize(width: w, height: 2))
            trimLine.anchorPoint = .zero
            trimLine.position = CGPoint(x: 0, y: groundY + 64)
            backgroundLayer.addChild(trimLine)

            // Wooden floor + plank lines + cozy rug
            let floor = SKSpriteNode(color: UIColor(red: 0.56, green: 0.42, blue: 0.29, alpha: 1), size: CGSize(width: w, height: groundY))
            floor.anchorPoint = .zero
            backgroundLayer.addChild(floor)
            for py in stride(from: CGFloat(16), to: groundY, by: 18) {
                let plank = SKSpriteNode(color: ink.withAlphaComponent(0.18), size: CGSize(width: w, height: 1.5))
                plank.anchorPoint = .zero
                plank.position = CGPoint(x: 0, y: py)
                backgroundLayer.addChild(plank)
            }
            let rug = SKShapeNode(rect: CGRect(x: 170, y: groundY * 0.22, width: 170, height: 28), cornerRadius: 10)
            rug.fillColor = UIColor(red: 0.84, green: 0.44, blue: 0.32, alpha: 0.88)
            rug.strokeColor = ink
            rug.lineWidth = 2.0
            backgroundLayer.addChild(rug)

            let baseboard = SKSpriteNode(color: ink, size: CGSize(width: w, height: 3))
            baseboard.anchorPoint = .zero
            baseboard.position = CGPoint(x: 0, y: groundY)
            backgroundLayer.addChild(baseboard)

            // Ceiling Pendant Lamp + Warm Cone Glow
            let lampCord = SKSpriteNode(color: ink, size: CGSize(width: 2.5, height: 52))
            lampCord.position = CGPoint(x: 278, y: h - 26)
            propLayer.addChild(lampCord)
            let lampShade = SKShapeNode(rect: CGRect(x: 254, y: h - 66, width: 48, height: 20), cornerRadius: 10)
            lampShade.fillColor = UIColor(red: 0.94, green: 0.62, blue: 0.26, alpha: 1)
            lampShade.strokeColor = ink
            lampShade.lineWidth = 2.4
            propLayer.addChild(lampShade)
            let lampGlow = SKShapeNode(circleOfRadius: 72)
            lampGlow.fillColor = UIColor(red: 1.0, green: 0.88, blue: 0.56, alpha: state.timeSlot.isDark ? 0.22 : 0.09)
            lampGlow.strokeColor = .clear
            lampGlow.position = CGPoint(x: 278, y: h - 98)
            propLayer.addChild(lampGlow)

            // Wall Poster ("WOK LIFE") & Wall Clock above Bed
            let poster = SKShapeNode(rect: CGRect(x: 56, y: groundY + 136, width: 84, height: 102), cornerRadius: 5)
            poster.fillColor = UIColor(red: 0.98, green: 0.94, blue: 0.84, alpha: 1)
            poster.strokeColor = ink
            poster.lineWidth = 2.5
            propLayer.addChild(poster)
            let posterSun = SKShapeNode(circleOfRadius: 18)
            posterSun.fillColor = UIColor(red: 0.94, green: 0.48, blue: 0.24, alpha: 1)
            posterSun.strokeColor = ink
            posterSun.lineWidth = 1.8
            posterSun.position = CGPoint(x: 98, y: groundY + 196)
            propLayer.addChild(posterSun)
            let posterTxt = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            posterTxt.text = "WOK LIFE"
            posterTxt.fontSize = 11
            posterTxt.fontColor = ink
            posterTxt.position = CGPoint(x: 98, y: groundY + 154)
            propLayer.addChild(posterTxt)

            // Wall Clock
            let clock = SKShapeNode(circleOfRadius: 18)
            clock.fillColor = .white
            clock.strokeColor = ink
            clock.lineWidth = 2.4
            clock.position = CGPoint(x: 174, y: groundY + 206)
            propLayer.addChild(clock)
            let hand1 = SKSpriteNode(color: ink, size: CGSize(width: 2.2, height: 11))
            hand1.anchorPoint = CGPoint(x: 0.5, y: 0)
            hand1.position = clock.position
            propLayer.addChild(hand1)
            let hand2 = SKSpriteNode(color: UIColor(red: 0.88, green: 0.34, blue: 0.24, alpha: 1), size: CGSize(width: 9, height: 2))
            hand2.anchorPoint = CGPoint(x: 0, y: 0.5)
            hand2.position = clock.position
            propLayer.addChild(hand2)

            // Large Studio Window showing outdoor sky + distant skyline + curtains
            let winRect = CGRect(x: 214, y: groundY + 124, width: 132, height: 102)
            let winNode = SKShapeNode(rect: winRect, cornerRadius: 6)
            winNode.fillColor = state.timeSlot.isDark
                ? UIColor(red: 0.10, green: 0.13, blue: 0.26, alpha: 1)
                : UIColor(red: 0.58, green: 0.82, blue: 0.98, alpha: 1)
            winNode.strokeColor = ink
            winNode.lineWidth = 3.0
            propLayer.addChild(winNode)
            // Mini skyline inside window
            for (bx, bw, bh) in [(224.0, 26.0, 38.0), (254.0, 32.0, 52.0), (292.0, 24.0, 42.0), (318.0, 20.0, 30.0)] as [(CGFloat, CGFloat, CGFloat)] {
                let miniB = SKSpriteNode(
                    color: state.timeSlot.isDark ? UIColor(red: 0.16, green: 0.18, blue: 0.30, alpha: 1) : UIColor(red: 0.44, green: 0.56, blue: 0.72, alpha: 0.75),
                    size: CGSize(width: bw, height: bh)
                )
                miniB.anchorPoint = .zero
                miniB.position = CGPoint(x: bx, y: winRect.minY + 2)
                propLayer.addChild(miniB)
            }
            let crossV = SKSpriteNode(color: ink, size: CGSize(width: 2.5, height: 102))
            crossV.position = CGPoint(x: winRect.midX, y: winRect.midY)
            propLayer.addChild(crossV)
            let crossH = SKSpriteNode(color: ink, size: CGSize(width: 132, height: 2.5))
            crossH.position = CGPoint(x: winRect.midX, y: winRect.midY)
            propLayer.addChild(crossH)

            // Kitchen upper wall shelf with jars & noodle cup
            let shelf = SKShapeNode(rect: CGRect(x: 382, y: groundY + 132, width: 112, height: 10), cornerRadius: 3)
            shelf.fillColor = UIColor(red: 0.64, green: 0.46, blue: 0.30, alpha: 1)
            shelf.strokeColor = ink
            shelf.lineWidth = 2.0
            propLayer.addChild(shelf)
            for (jx, jc) in [(396.0, UIColor(red: 0.94, green: 0.38, blue: 0.28, alpha: 1)), (424.0, UIColor(red: 0.96, green: 0.78, blue: 0.32, alpha: 1)), (452.0, UIColor(red: 0.36, green: 0.68, blue: 0.52, alpha: 1))] as [(CGFloat, UIColor)] {
                let jar = SKShapeNode(rect: CGRect(x: jx, y: groundY + 142, width: 18, height: 22), cornerRadius: 4)
                jar.fillColor = jc
                jar.strokeColor = ink
                jar.lineWidth = 1.8
                propLayer.addChild(jar)
            }

            // Optional Fairy Lights Upgrade
            if state.ownedUpgrades.contains(.fairyLights) {
                for lx in stride(from: CGFloat(38), to: w - 30, by: 36) {
                    let bulb = SKShapeNode(circleOfRadius: 4.8)
                    bulb.fillColor = UIColor(red: 1.0, green: 0.86, blue: 0.42, alpha: 1)
                    bulb.strokeColor = ink
                    bulb.lineWidth = 1.2
                    bulb.zPosition = 45
                    bulb.position = CGPoint(x: lx, y: h - 38 + sin(lx * 0.04) * 6)
                    propLayer.addChild(bulb)
                }
            }

            // Interactive Prop 1: Bed (Lv1/Lv2/Lv3) + Pillow & Blanket detail
            let bedColor: UIColor = state.bedLevel == 3
                ? UIColor(red: 0.92, green: 0.88, blue: 0.98, alpha: 1)
                : (state.bedLevel == 2 ? UIColor(red: 0.45, green: 0.62, blue: 0.78, alpha: 1) : UIColor(red: 0.54, green: 0.58, blue: 0.66, alpha: 1))
            let bedH: CGFloat = state.bedLevel == 1 ? 36 : 50
            addInteractiveProp(
                name: "action:\(ActionKind.sleep.rawValue)",
                rect: CGRect(x: 34, y: groundY + 4, width: 132, height: bedH),
                fill: bedColor,
                label: "🛏️ Lv.\(state.bedLevel)"
            )
            let pillow = SKShapeNode(rect: CGRect(x: 42, y: groundY + bedH, width: 34, height: 14), cornerRadius: 6)
            pillow.fillColor = UIColor(red: 0.99, green: 0.97, blue: 0.94, alpha: 1)
            pillow.strokeColor = ink
            pillow.lineWidth = 2.0
            pillow.zPosition = 32
            propLayer.addChild(pillow)

            // Interactive Prop 2: PC Desk (Lv1/Lv2/Lv3) + Monitor & Code Lines
            let deskFill = state.deskLevel == 3
                ? UIColor(red: 0.20, green: 0.24, blue: 0.34, alpha: 1)
                : UIColor(red: 0.68, green: 0.52, blue: 0.36, alpha: 1)
            addInteractiveProp(
                name: "action:\(ActionKind.codeSideProject.rawValue)",
                rect: CGRect(x: 214, y: groundY + 4, width: 126, height: 54),
                fill: deskFill,
                label: "💻 Lv.\(state.deskLevel)"
            )
            let screenW: CGFloat = state.deskLevel >= 2 ? 68 : 42
            let monitor = SKShapeNode(rect: CGRect(x: 277 - screenW / 2, y: groundY + 60, width: screenW, height: 34), cornerRadius: 5)
            monitor.fillColor = UIColor(red: 0.22, green: 0.72, blue: 0.88, alpha: 0.96)
            monitor.strokeColor = ink
            monitor.lineWidth = 2.4
            monitor.zPosition = 32
            propLayer.addChild(monitor)
            // Tiny code lines on monitor
            for row in 0..<3 {
                let line = SKSpriteNode(color: .white.withAlphaComponent(0.85), size: CGSize(width: screenW * (row == 1 ? 0.52 : 0.70), height: 2.5))
                line.position = CGPoint(x: 277 - 2, y: groundY + 84 - CGFloat(row * 8))
                line.zPosition = 33
                propLayer.addChild(line)
            }

            // Interactive Prop 3: Wok Kitchenette (Lv1/Lv2/Lv3) + Cast-Iron Wok Pan on Stove!
            let kitchenFill = state.kitchenLevel == 3
                ? UIColor(red: 0.88, green: 0.44, blue: 0.28, alpha: 1)
                : UIColor(red: 0.78, green: 0.76, blue: 0.72, alpha: 1)
            addInteractiveProp(
                name: "action:\(ActionKind.cookMeal.rawValue)",
                rect: CGRect(x: 378, y: groundY + 4, width: 122, height: 58),
                fill: kitchenFill,
                label: "🍳 Lv.\(state.kitchenLevel)"
            )
            let stoveWok = SKShapeNode(rect: CGRect(x: 404, y: groundY + 62, width: 48, height: 14), cornerRadius: 7)
            stoveWok.fillColor = UIColor(red: 0.18, green: 0.20, blue: 0.24, alpha: 1)
            stoveWok.strokeColor = ink
            stoveWok.lineWidth = 2.2
            stoveWok.zPosition = 32
            propLayer.addChild(stoveWok)

            // Optional Monstera Plant Decor
            if state.ownedUpgrades.contains(.plantDecor) {
                let pot = SKShapeNode(rect: CGRect(x: 176, y: groundY + 4, width: 26, height: 26), cornerRadius: 5)
                pot.fillColor = UIColor(red: 0.80, green: 0.44, blue: 0.28, alpha: 1)
                pot.strokeColor = ink
                pot.lineWidth = 2.0
                pot.zPosition = 32
                propLayer.addChild(pot)
                let leafOffsets: [CGFloat] = [-10.0, 0.0, 10.0]
                for offset in leafOffsets {
                    let leaf = SKShapeNode(ellipseOf: CGSize(width: 16, height: 26))
                    leaf.fillColor = UIColor(red: 0.24, green: 0.62, blue: 0.36, alpha: 1)
                    leaf.strokeColor = ink
                    leaf.lineWidth = 1.8
                    leaf.zPosition = 33
                    leaf.position = CGPoint(x: 189 + offset, y: groundY + 42)
                    propLayer.addChild(leaf)
                }
            }

            // Optional Vinyl Player Decor
            if state.ownedUpgrades.contains(.vinylPlayer) {
                addInteractiveProp(
                    name: "action:\(ActionKind.chillDecor.rawValue)",
                    rect: CGRect(x: 166, y: groundY + 68, width: 42, height: 22),
                    fill: UIColor(red: 0.32, green: 0.24, blue: 0.22, alpha: 1),
                    label: "🎵"
                )
            }

        case .street:
            drawSidewalk(width: w)
            // Building 1: 24h Wok Mart
            drawShopBuilding(
                x: 80, width: 210, height: 158,
                wall: UIColor(red: 0.92, green: 0.88, blue: 0.78, alpha: 1),
                awning: UIColor(red: 0.88, green: 0.36, blue: 0.26, alpha: 1),
                sign: "24h WOK MART",
                action: .partTimeMart
            )
            // Building 2: Bloomer Café
            drawShopBuilding(
                x: 370, width: 220, height: 168,
                wall: UIColor(red: 0.96, green: 0.93, blue: 0.86, alpha: 1),
                awning: UIColor(red: 0.24, green: 0.56, blue: 0.44, alpha: 1),
                sign: "BLOOMER CAFÉ",
                action: .cafeHangout
            )
            // Building 3: Chad's Iron Gym
            drawShopBuilding(
                x: 665, width: 225, height: 176,
                wall: UIColor(red: 0.32, green: 0.35, blue: 0.42, alpha: 1),
                awning: UIColor(red: 0.92, green: 0.62, blue: 0.22, alpha: 1),
                sign: "IRON GYM",
                action: .gymWorkout
            )
            drawStreetLamps(width: w, isDark: state.timeSlot.isDark)

        case .office:
            // Modern flat corporate office
            let wall = SKSpriteNode(color: UIColor(red: 0.88, green: 0.90, blue: 0.93, alpha: 1), size: CGSize(width: w, height: h - groundY))
            wall.anchorPoint = .zero
            wall.position = CGPoint(x: 0, y: groundY)
            backgroundLayer.addChild(wall)

            let carpet = SKSpriteNode(color: UIColor(red: 0.32, green: 0.38, blue: 0.46, alpha: 1), size: CGSize(width: w, height: groundY))
            carpet.anchorPoint = .zero
            backgroundLayer.addChild(carpet)

            // Motivational satire poster
            let poster = SKShapeNode(rect: CGRect(x: 92, y: groundY + 110, width: 100, height: 62), cornerRadius: 5)
            poster.fillColor = UIColor(red: 0.98, green: 0.94, blue: 0.78, alpha: 1)
            poster.strokeColor = ink
            poster.lineWidth = 2.4
            propLayer.addChild(poster)
            let pLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            pLabel.text = "HUSTLE™"
            pLabel.fontSize = 13
            pLabel.fontColor = ink
            pLabel.position = CGPoint(x: 142, y: groundY + 136)
            propLayer.addChild(pLabel)

            // Desk 1: Day Shift
            addInteractiveProp(
                name: "action:\(ActionKind.officeShift.rawValue)",
                rect: CGRect(x: 215, y: groundY + 4, width: 140, height: 56),
                fill: UIColor(red: 0.74, green: 0.78, blue: 0.84, alpha: 1),
                label: "💼 SHIFT"
            )
            // Desk 2: Overtime Crunch
            addInteractiveProp(
                name: "action:\(ActionKind.officeOvertime.rawValue)",
                rect: CGRect(x: 420, y: groundY + 4, width: 150, height: 56),
                fill: UIColor(red: 0.62, green: 0.68, blue: 0.78, alpha: 1),
                label: "⚡ CRUNCH"
            )

        case .nightMarket:
            drawSidewalk(width: w)
            // Overhead warm glowing market lanterns
            for lx in stride(from: CGFloat(55), to: w - 45, by: 72) {
                let lantern = SKShapeNode(ellipseOf: CGSize(width: 22, height: 28))
                lantern.fillColor = Int(lx) % 2 == 0
                    ? UIColor(red: 0.96, green: 0.34, blue: 0.24, alpha: 0.95)
                    : UIColor(red: 0.98, green: 0.74, blue: 0.24, alpha: 0.95)
                lantern.strokeColor = ink
                lantern.lineWidth = 2.0
                lantern.position = CGPoint(x: lx, y: h - 42)
                propLayer.addChild(lantern)
            }

            // Player's Wok Toss Street Stall!
            let stallTint = state.ownedUpgrades.contains(.wokStallLicense)
                ? UIColor(red: 0.95, green: 0.56, blue: 0.20, alpha: 1)
                : UIColor(red: 0.82, green: 0.36, blue: 0.26, alpha: 1)
            drawShopBuilding(
                x: 135, width: 245, height: 152,
                wall: UIColor(red: 0.26, green: 0.24, blue: 0.30, alpha: 1),
                awning: stallTint,
                sign: state.ownedUpgrades.contains(.wokStallLicense) ? "★ WOK BOSS STALL ★" : "WOK TOSS STALL",
                action: .nightMarketWokToss
            )

            // Mimi's Zine & Art Booth
            drawShopBuilding(
                x: 490, width: 225, height: 146,
                wall: UIColor(red: 0.30, green: 0.24, blue: 0.38, alpha: 1),
                awning: UIColor(red: 0.78, green: 0.38, blue: 0.62, alpha: 1),
                sign: "MIMI INDIE ART",
                action: .nightMarketQuickStall
            )

        case .rooftop:
            // Concrete roof deck + iconic parapet rail
            let roof = SKSpriteNode(color: UIColor(red: 0.32, green: 0.34, blue: 0.39, alpha: 1), size: CGSize(width: w, height: groundY))
            roof.anchorPoint = .zero
            backgroundLayer.addChild(roof)

            let rail = SKShapeNode(rect: CGRect(x: 0, y: groundY, width: w, height: 34))
            rail.fillColor = UIColor(red: 0.44, green: 0.46, blue: 0.52, alpha: 1)
            rail.strokeColor = ink
            rail.lineWidth = 2.6
            propLayer.addChild(rail)

            // Glowing vending machine
            addInteractiveProp(
                name: "action:\(ActionKind.rooftopReflect.rawValue)",
                rect: CGRect(x: 78, y: groundY + 4, width: 64, height: 106),
                fill: UIColor(red: 0.88, green: 0.94, blue: 0.98, alpha: 1),
                label: "🥤 CHILL"
            )
            // Cat crate for Mochi
            addInteractiveProp(
                name: "action:\(ActionKind.feedMochi.rawValue)",
                rect: CGRect(x: 185, y: groundY + 4, width: 58, height: 32),
                fill: UIColor(red: 0.66, green: 0.50, blue: 0.34, alpha: 1),
                label: "🐾"
            )
        }
    }

    private func spawnNPCs(for location: LocationID) {
        for def in GameCatalog.npcs(at: location) {
            let tex = WokCharacterRenderer.npcTexture(id: def.id, walkPhase: 0)
            let nodeSize = def.isPet ? CGSize(width: 60, height: 50) : CGSize(width: 76, height: 104)
            let node = SKSpriteNode(texture: tex, size: nodeSize)
            node.name = "npc:\(def.id.rawValue)"
            node.anchorPoint = CGPoint(x: 0.5, y: 0.05)
            node.position = CGPoint(x: def.worldX, y: def.isPet ? groundY + 26 : groundY)
            node.zPosition = 70

            // Name tag pill above NPC
            let tag = SKLabelNode(fontNamed: "AvenirNext-Bold")
            tag.text = L10n.tr(def.id.nameKey)
            tag.fontSize = 10.5
            tag.fontColor = .white
            tag.position = CGPoint(x: 0, y: nodeSize.height + 6)
            let tagBg = SKShapeNode(rectOf: CGSize(width: max(46, tag.frame.width + 14), height: 18), cornerRadius: 9)
            tagBg.fillColor = ink.withAlphaComponent(0.75)
            tagBg.strokeColor = .clear
            tagBg.position = CGPoint(x: 0, y: nodeSize.height + 10)
            node.addChild(tagBg)
            node.addChild(tag)

            let bob = SKAction.repeatForever(SKAction.sequence([
                SKAction.moveBy(x: 0, y: 2.5, duration: 1.3),
                SKAction.moveBy(x: 0, y: -2.5, duration: 1.3)
            ]))
            node.run(bob)

            actorLayer.addChild(node)
            npcNodes[def.id] = node
        }
    }

    // MARK: - Prop Helpers

    private func addInteractiveProp(name: String, rect: CGRect, fill: UIColor, label: String) {
        let shape = SKShapeNode(rect: rect, cornerRadius: 8)
        shape.name = name
        shape.fillColor = fill
        shape.strokeColor = ink
        shape.lineWidth = 2.6
        shape.zPosition = 30

        let badge = SKLabelNode(fontNamed: "AvenirNext-Bold")
        badge.name = name
        badge.text = label
        badge.fontSize = 11.5
        badge.fontColor = .white
        badge.verticalAlignmentMode = .center
        badge.position = CGPoint(x: rect.midX, y: rect.midY)

        let badgeBg = SKShapeNode(rectOf: CGSize(width: max(56, badge.frame.width + 14), height: 22), cornerRadius: 7)
        badgeBg.name = name
        badgeBg.fillColor = ink.withAlphaComponent(0.74)
        badgeBg.strokeColor = .clear
        badgeBg.position = badge.position
        badgeBg.zPosition = 35
        badge.zPosition = 36

        propLayer.addChild(shape)
        propLayer.addChild(badgeBg)
        propLayer.addChild(badge)
    }

    private func drawSidewalk(width: CGFloat) {
        let road = SKSpriteNode(color: UIColor(red: 0.24, green: 0.25, blue: 0.30, alpha: 1), size: CGSize(width: width, height: groundY * 0.56))
        road.anchorPoint = .zero
        backgroundLayer.addChild(road)

        let curb = SKSpriteNode(color: UIColor(red: 0.64, green: 0.62, blue: 0.58, alpha: 1), size: CGSize(width: width, height: groundY * 0.44))
        curb.anchorPoint = .zero
        curb.position = CGPoint(x: 0, y: groundY * 0.56)
        backgroundLayer.addChild(curb)

        let line = SKSpriteNode(color: ink, size: CGSize(width: width, height: 2.5))
        line.anchorPoint = .zero
        line.position = CGPoint(x: 0, y: groundY)
        backgroundLayer.addChild(line)
    }

    private func drawShopBuilding(x: CGFloat, width: CGFloat, height: CGFloat, wall: UIColor, awning: UIColor, sign: String, action: ActionKind) {
        let name = "action:\(action.rawValue)"
        let body = SKShapeNode(rect: CGRect(x: x, y: groundY, width: width, height: height), cornerRadius: 8)
        body.name = name
        body.fillColor = wall
        body.strokeColor = ink
        body.lineWidth = 2.8
        propLayer.addChild(body)

        // Glowing shop window
        let win = SKShapeNode(rect: CGRect(x: x + 18, y: groundY + 26, width: width - 36, height: 56), cornerRadius: 6)
        win.name = name
        win.fillColor = UIColor(red: 1.0, green: 0.90, blue: 0.66, alpha: 0.88)
        win.strokeColor = ink
        win.lineWidth = 2.2
        propLayer.addChild(win)

        // Awning
        let roof = SKShapeNode(rect: CGRect(x: x - 6, y: groundY + height - 34, width: width + 12, height: 28), cornerRadius: 6)
        roof.name = name
        roof.fillColor = awning
        roof.strokeColor = ink
        roof.lineWidth = 2.6
        propLayer.addChild(roof)

        // Signboard
        let signNode = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        signNode.name = name
        signNode.text = sign
        signNode.fontSize = 11.5
        signNode.fontColor = .white
        signNode.verticalAlignmentMode = .center
        signNode.position = CGPoint(x: x + width / 2, y: groundY + height - 20)
        propLayer.addChild(signNode)
    }

    private func drawStreetLamps(width: CGFloat, isDark: Bool) {
        for lx in stride(from: CGFloat(60), to: width - 40, by: 260) {
            let pole = SKSpriteNode(color: ink, size: CGSize(width: 4, height: 138))
            pole.anchorPoint = CGPoint(x: 0.5, y: 0)
            pole.position = CGPoint(x: lx, y: groundY)
            propLayer.addChild(pole)

            let lamp = SKShapeNode(circleOfRadius: 8)
            lamp.fillColor = isDark ? UIColor(red: 1.0, green: 0.86, blue: 0.45, alpha: 1) : UIColor(red: 0.90, green: 0.90, blue: 0.88, alpha: 1)
            lamp.strokeColor = ink
            lamp.lineWidth = 1.8
            lamp.position = CGPoint(x: lx, y: groundY + 140)
            propLayer.addChild(lamp)

            if isDark {
                let glow = SKShapeNode(circleOfRadius: 34)
                glow.fillColor = UIColor(red: 1.0, green: 0.82, blue: 0.40, alpha: 0.16)
                glow.strokeColor = .clear
                glow.position = lamp.position
                propLayer.addChild(glow)
            }
        }
    }

    private func makeCloud() -> SKNode {
        let node = SKNode()
        let puffs: [(CGFloat, CGFloat, CGFloat)] = [(-16.0, 0.0, 14.0), (0.0, 6.0, 18.0), (18.0, 0.0, 14.0)]
        for (ox, oy, r) in puffs {
            let puff = SKShapeNode(circleOfRadius: r)
            puff.fillColor = UIColor.white.withAlphaComponent(0.75)
            puff.strokeColor = .clear
            puff.position = CGPoint(x: ox, y: oy)
            node.addChild(puff)
        }
        return node
    }

    // MARK: - Touch Controls (Tap to Walk / Interact + Drag to Pan)

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        dragStartX = touch.location(in: view).x
        cameraStartX = cameraNode.position.x
        isDraggingCamera = true
        didMoveTouch = false
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard isDraggingCamera, let touch = touches.first else { return }
        let dx = touch.location(in: view).x - dragStartX
        if abs(dx) > 10 {
            didMoveTouch = true
            let desiredX = cameraStartX - dx
            cameraNode.position.x = clampCameraX(desiredX)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        defer { isDraggingCamera = false }
        guard !didMoveTouch, let touch = touches.first else { return }
        let pt = touch.location(in: self)

        // 1. Check tapped NPCs or interactive props
        let hitNodes = nodes(at: pt)
        for node in hitNodes {
            guard let name = node.name else { continue }
            if name.hasPrefix("npc:"),
               let raw = name.split(separator: ":").last,
               let npcID = NPCID(rawValue: String(raw)) {
                Task { @MainActor [weak self] in
                    self?.gameEngine?.interactWithNPC(npcID)
                }
                return
            }
            if name.hasPrefix("action:"),
               let raw = name.split(separator: ":").last,
               let kind = ActionKind(rawValue: String(raw)),
               let def = GameCatalog.actions.first(where: { $0.id == kind }) {
                Task { @MainActor [weak self] in
                    self?.gameEngine?.perform(action: def)
                }
                return
            }
        }

        // 2. Otherwise walk player to tapped X!
        movePlayerTo(x: pt.x, actionHint: nil)
    }

    // MARK: - Frame Update (Smooth Walk + Camera Follow)

    override func update(_ currentTime: TimeInterval) {
        guard let playerNode else { return }

        if isWalking {
            let dx = targetWalkX - playerNode.position.x
            if abs(dx) < 3.5 {
                playerNode.position.x = targetWalkX
                isWalking = false
                walkPhase = 0
                updatePlayerTexture()
            } else {
                let speed: CGFloat = 3.6
                let step = (dx > 0 ? 1 : -1) * min(speed, abs(dx))
                playerNode.position.x += step
                playerNode.xScale = dx >= 0 ? 1.0 : -1.0

                if currentTime - walkAnimationTimer > 0.14 {
                    walkAnimationTimer = currentTime
                    walkPhase = (walkPhase == 1) ? 2 : 1
                    updatePlayerTexture()
                }
            }
            if !isDraggingCamera {
                centerCamera(onX: playerNode.position.x, animated: true)
            }
        }
    }

    private func updatePlayerTexture() {
        guard let playerNode else { return }
        playerNode.texture = WokCharacterRenderer.playerTexture(
            outfit: currentState.equippedOutfit,
            face: currentState.currentMoodFace,
            walkPhase: walkPhase
        )
    }

    private func clampCameraX(_ x: CGFloat) -> CGFloat {
        let halfW = size.width / 2
        if currentWorldWidth <= size.width {
            return currentWorldWidth / 2
        }
        return min(max(halfW, x), currentWorldWidth - halfW)
    }

    private func centerCamera(onX x: CGFloat, animated: Bool) {
        let targetX = clampCameraX(x)
        let targetY = size.height / 2
        if animated {
            cameraNode.position.x += (targetX - cameraNode.position.x) * 0.12
            cameraNode.position.y = targetY
        } else {
            cameraNode.position = CGPoint(x: targetX, y: targetY)
        }
    }
}
