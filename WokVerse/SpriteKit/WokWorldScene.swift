import SpriteKit
import UIKit

/// Interactive 2D hand-painted side-scrolling SpriteKit world for WokVerse.
/// Renders full-bleed panoramic 2D artwork for Studio, Street, Office, and Night Market,
/// plus a layered hand-crafted twilight/starry Rooftop panorama — brought to life with
/// dynamic time-of-day grading, additive warm lamp/lantern halos, ambient dust/steam/fireflies,
/// glossy interactive hotspot badges, grounded contact shadows, and floor tap ripples.
final class WokWorldScene: SKScene, WokWorldCommandHandler {

    weak var gameEngine: GameEngine?

    private let worldLayer = SKNode()
    private let backgroundLayer = SKNode()
    private let atmosphereLayer = SKNode()
    private let propLayer = SKNode()
    private let actorLayer = SKNode()
    private let fxLayer = SKNode()
    private let cameraNode = SKCameraNode()

    private var playerNode: SKSpriteNode!
    private var playerShadowNode: SKSpriteNode?
    private var npcNodes: [NPCID: SKSpriteNode] = [:]
    private var speechBubbleNode: SKNode?

    private var currentState: GameState = GameState()
    private var currentWorldWidth: CGFloat = 640
    private var currentWorldHeight: CGFloat = 360
    private var groundY: CGFloat = 42
    private var isDraggingCamera = false
    private var dragStartX: CGFloat = 0
    private var cameraStartX: CGFloat = 0
    private var didMoveTouch = false

    private var walkAnimationTimer: TimeInterval = 0
    private var walkPhase: Int = 0
    private var isWalking: Bool = false
    private var targetWalkX: CGFloat = 240

    private let ink = UIColor(red: 0.14, green: 0.11, blue: 0.14, alpha: 1)

    // Cached procedural radial textures for soft glows, steam wisps & contact shadows
    private lazy var warmGlowTex: SKTexture = Self.makeRadialTexture(
        inner: UIColor(red: 1.0, green: 0.86, blue: 0.50, alpha: 0.85),
        mid: UIColor(red: 1.0, green: 0.62, blue: 0.24, alpha: 0.30),
        outer: UIColor(red: 1.0, green: 0.50, blue: 0.14, alpha: 0.0),
        size: 128
    )

    private lazy var emberGlowTex: SKTexture = Self.makeRadialTexture(
        inner: UIColor(red: 1.0, green: 0.56, blue: 0.22, alpha: 0.90),
        mid: UIColor(red: 0.98, green: 0.30, blue: 0.14, alpha: 0.34),
        outer: UIColor(red: 0.90, green: 0.18, blue: 0.08, alpha: 0.0),
        size: 128
    )

    private lazy var coolGlowTex: SKTexture = Self.makeRadialTexture(
        inner: UIColor(red: 0.44, green: 0.88, blue: 1.0, alpha: 0.82),
        mid: UIColor(red: 0.86, green: 0.40, blue: 0.96, alpha: 0.30),
        outer: UIColor(red: 0.50, green: 0.20, blue: 0.90, alpha: 0.0),
        size: 128
    )

    private lazy var steamWispTex: SKTexture = Self.makeRadialTexture(
        inner: UIColor(red: 1.0, green: 0.98, blue: 0.93, alpha: 0.44),
        mid: UIColor(red: 1.0, green: 0.96, blue: 0.90, alpha: 0.16),
        outer: UIColor.white.withAlphaComponent(0.0),
        size: 64
    )

    private lazy var contactShadowTex: SKTexture = Self.makeEllipticalShadowTexture()

    // MARK: - Scene Lifecycle

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.09, green: 0.08, blue: 0.12, alpha: 1)
        anchorPoint = CGPoint(x: 0, y: 0)
        scaleMode = .resizeFill

        if worldLayer.parent == nil {
            addChild(worldLayer)
            worldLayer.addChild(backgroundLayer)
            worldLayer.addChild(atmosphereLayer)
            worldLayer.addChild(propLayer)
            worldLayer.addChild(actorLayer)
            worldLayer.addChild(fxLayer)

            backgroundLayer.zPosition = 0
            atmosphereLayer.zPosition = 12
            propLayer.zPosition = 30
            actorLayer.zPosition = 60
            fxLayer.zPosition = 180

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
            SKAction.fadeAlpha(to: 0.22, duration: 0.12),
            SKAction.run { [weak self] in
                self?.rebuildScene(for: location, state: state, resetPlayerX: true)
            },
            SKAction.fadeAlpha(to: 1.0, duration: 0.20)
        ])
        worldLayer.run(fade)
    }

    func movePlayerTo(x: CGFloat, actionHint: String?) {
        let sceneX = worldX(fromCatalogX: x, location: currentState.currentLocation)
        walkPlayerToSceneX(sceneX, spawnRipple: false, actionHint: actionHint)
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

        let trimmed = String(text.prefix(50))
        let bubble = SKNode()
        bubble.zPosition = 200

        let label = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
        label.text = trimmed
        label.fontSize = 11.5
        label.fontColor = ink
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        label.preferredMaxLayoutWidth = 178
        label.numberOfLines = 2

        let boxW = min(200, max(82, label.frame.width + 22))
        let boxH = max(30, label.frame.height + 14)

        let dropShadow = SKShapeNode(rectOf: CGSize(width: boxW, height: boxH), cornerRadius: 12)
        dropShadow.fillColor = UIColor.black.withAlphaComponent(0.24)
        dropShadow.strokeColor = .clear
        dropShadow.position = CGPoint(x: 0, y: -2.5)
        bubble.addChild(dropShadow)

        let bg = SKShapeNode(rectOf: CGSize(width: boxW, height: boxH), cornerRadius: 12)
        bg.fillColor = UIColor(red: 0.99, green: 0.97, blue: 0.93, alpha: 0.98)
        bg.strokeColor = UIColor(red: 0.25, green: 0.20, blue: 0.18, alpha: 0.9)
        bg.lineWidth = 1.8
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
        tailNode.strokeColor = bg.strokeColor
        tailNode.lineWidth = 1.6
        bubble.addChild(tailNode)

        let yOffset: CGFloat = (npc == .mochi) ? 54 : (anchorNode.frame.height + 18)
        let clampedBubbleX = min(max(boxW / 2 + 10, anchorNode.position.x), currentWorldWidth - boxW / 2 - 10)
        bubble.position = CGPoint(x: clampedBubbleX, y: anchorNode.position.y + yOffset)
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
        let xPos: CGFloat
        if let catalogX = atX {
            xPos = worldX(fromCatalogX: catalogX, location: currentState.currentLocation)
        } else {
            xPos = playerNode?.position.x ?? (currentWorldWidth / 2)
        }
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = text
        label.fontSize = 16.5
        label.fontColor = positive
            ? UIColor(red: 1.0, green: 0.88, blue: 0.36, alpha: 1)
            : UIColor(red: 1.0, green: 0.48, blue: 0.44, alpha: 1)
        label.position = CGPoint(x: xPos, y: groundY + 114)
        label.zPosition = 220

        let shadow = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        shadow.text = text
        shadow.fontSize = 16.5
        shadow.fontColor = ink
        shadow.position = CGPoint(x: 1.5, y: -1.5)
        shadow.zPosition = -1
        label.addChild(shadow)

        fxLayer.addChild(label)
        label.setScale(0.72)
        label.run(SKAction.sequence([
            SKAction.scale(to: 1.10, duration: 0.10),
            SKAction.scale(to: 1.0, duration: 0.08),
            SKAction.group([
                SKAction.moveBy(x: 0, y: 46, duration: 0.90),
                SKAction.sequence([
                    SKAction.wait(forDuration: 0.42),
                    SKAction.fadeOut(withDuration: 0.48)
                ])
            ]),
            SKAction.removeFromParent()
        ]))
    }

    func startWokTossMiniGame() {
        // Handled cleanly by SwiftUI presenting WokTossGameScene
    }

    // MARK: - Scene Builder

    private func rebuildScene(for location: LocationID, state: GameState, resetPlayerX: Bool) {
        let prevRatio: CGFloat
        if let playerNode, currentWorldWidth > 10 {
            prevRatio = playerNode.position.x / currentWorldWidth
        } else {
            prevRatio = 0.42
        }

        backgroundLayer.removeAllChildren()
        atmosphereLayer.removeAllChildren()
        propLayer.removeAllChildren()
        actorLayer.removeAllChildren()
        fxLayer.removeAllChildren()
        npcNodes.removeAll()
        playerShadowNode = nil
        speechBubbleNode = nil

        let sceneH = max(240, size.height)
        let panoAspect: CGFloat = 1344.0 / 756.0
        let targetW = max(size.width, sceneH * panoAspect)
        currentWorldWidth = targetW
        currentWorldHeight = targetW / panoAspect

        // Align walkable floor accurately to the bottom ~11–18% floor strip of the panoramic art
        groundY = currentWorldHeight * 0.105

        switch location {
        case .apartment:
            buildPanoramicWorld(imageName: "scene_studio", time: state.timeSlot)
            populateStudioAtmosphereAndHotspots(state: state)
        case .street:
            buildPanoramicWorld(imageName: "scene_street", time: state.timeSlot)
            populateStreetAtmosphereAndHotspots(state: state)
        case .office:
            buildPanoramicWorld(imageName: "scene_office", time: state.timeSlot)
            populateOfficeAtmosphereAndHotspots(state: state)
        case .nightMarket:
            buildPanoramicWorld(imageName: "scene_market", time: state.timeSlot)
            populateMarketAtmosphereAndHotspots(state: state)
        case .rooftop:
            buildHandCraftedRooftop(state: state)
        }

        spawnNPCs(for: location)
        spawnPlayer(for: location, state: state, resetPlayerX: resetPlayerX, prevRatio: prevRatio)
    }

    // MARK: - Panoramic Backdrop + Dynamic Time-of-Day Color Grade

    private func buildPanoramicWorld(imageName: String, time: TimeSlot) {
        let w = currentWorldWidth
        let h = currentWorldHeight

        if let uiImg = UIImage(named: imageName) {
            let tex = SKTexture(image: uiImg)
            tex.filteringMode = .linear
            let sprite = SKSpriteNode(texture: tex, size: CGSize(width: w, height: h))
            sprite.anchorPoint = .zero
            sprite.position = .zero
            sprite.zPosition = 0
            backgroundLayer.addChild(sprite)
        } else {
            // Graceful fallback for headless tests
            let fallback = SKSpriteNode(color: UIColor(red: 0.20, green: 0.18, blue: 0.24, alpha: 1), size: CGSize(width: w, height: h))
            fallback.anchorPoint = .zero
            backgroundLayer.addChild(fallback)
        }

        applyTimeOfDayGrade(time: time, width: w, height: h)
    }

    private func applyTimeOfDayGrade(time: TimeSlot, width: CGFloat, height: CGFloat) {
        let wash = SKSpriteNode(color: .clear, size: CGSize(width: width + 20, height: height + 20))
        wash.anchorPoint = .zero
        wash.position = CGPoint(x: -10, y: -10)
        wash.zPosition = 12

        switch time {
        case .morning:
            wash.color = UIColor(red: 1.0, green: 0.86, blue: 0.66, alpha: 0.08)
            wash.blendMode = .add
        case .noon:
            wash.color = UIColor(red: 0.96, green: 0.98, blue: 1.0, alpha: 0.05)
            wash.blendMode = .add
        case .evening:
            wash.color = UIColor(red: 1.0, green: 0.56, blue: 0.26, alpha: 0.08)
            wash.blendMode = .add
        case .night:
            wash.color = UIColor(red: 0.05, green: 0.08, blue: 0.22, alpha: 0.26)
            wash.blendMode = .alpha
        case .lateNight:
            wash.color = UIColor(red: 0.03, green: 0.05, blue: 0.16, alpha: 0.38)
            wash.blendMode = .alpha
        }
        atmosphereLayer.addChild(wash)
    }

    private func glowIntensity(for time: TimeSlot) -> CGFloat {
        switch time {
        case .morning: return 0.52
        case .noon: return 0.38
        case .evening: return 0.82
        case .night: return 1.08
        case .lateNight: return 1.22
        }
    }

    // MARK: - 1. Studio Apartment Atmosphere & Hotspots (`scene_studio`)

    private func populateStudioAtmosphereAndHotspots(state: GameState) {
        let w = currentWorldWidth
        let h = currentWorldHeight
        let intensity = glowIntensity(for: state.timeSlot)

        // Warm lamp halos aligned to the painted bedside sconce, desk lamp, fairy lights, & kitchen hood
        addRadialGlow(texture: warmGlowTex, at: CGPoint(x: w * 0.075, y: h * 0.48), radius: h * 0.22, alpha: 0.48 * intensity, pulse: true)
        addRadialGlow(texture: warmGlowTex, at: CGPoint(x: w * 0.610, y: h * 0.495), radius: h * 0.28, alpha: 0.62 * intensity, pulse: true)
        addRadialGlow(texture: warmGlowTex, at: CGPoint(x: w * 0.760, y: h * 0.505), radius: h * 0.24, alpha: 0.42 * intensity, pulse: false)
        // Subtle cool-blue dual monitor screen glow
        addRadialGlow(texture: coolGlowTex, at: CGPoint(x: w * 0.525, y: h * 0.445), radius: h * 0.18, alpha: 0.26 * intensity, pulse: true)

        // Fairy string light soft twinkles along left wall
        let fairyPts: [(CGFloat, CGFloat)] = [(0.032, 0.71), (0.056, 0.67), (0.082, 0.655), (0.108, 0.665), (0.132, 0.688)]
        let fairyBoost: CGFloat = state.ownedUpgrades.contains(.fairyLights) ? 1.35 : 0.85
        for (idx, pt) in fairyPts.enumerated() {
            addRadialGlow(
                texture: warmGlowTex,
                at: CGPoint(x: w * pt.0, y: h * pt.1),
                radius: h * 0.07,
                alpha: 0.58 * intensity * fairyBoost,
                pulse: true,
                delay: Double(idx) * 0.25
            )
        }

        // Extra room fairy lights across ceiling if player bought the Fairy Lights upgrade!
        if state.ownedUpgrades.contains(.fairyLights) {
            for i in 0..<11 {
                let nx = 0.16 + CGFloat(i) * 0.068
                let ny = 0.84 - sin(CGFloat(i) * 0.55) * 0.025
                addRadialGlow(texture: warmGlowTex, at: CGPoint(x: w * nx, y: h * ny), radius: h * 0.085, alpha: 0.68 * intensity, pulse: true, delay: Double(i) * 0.18)
            }
        }

        // Rising gentle steam wisps from the cast-iron wok on the kitchen stove!
        spawnContinuousSteam(at: CGPoint(x: w * 0.735, y: h * 0.445), spreadX: 12, interval: 0.72)

        // Floating golden warm dust motes drifting lazily through the studio
        spawnFloatingMotes(count: 18, color: UIColor(red: 1.0, green: 0.90, blue: 0.64, alpha: 0.65), yRange: (h * 0.22)...(h * 0.82), riseBias: 4)

        // Interactive Hotspots aligned directly over painted Bed, Dual-Monitor Desk & Wok Stove
        addHotspot(
            action: .sleep,
            hitRect: CGRect(x: w * 0.06, y: h * 0.16, width: w * 0.32, height: h * 0.30),
            badgePos: CGPoint(x: w * 0.21, y: h * 0.47),
            badgeText: "🛏️ Lv.\(state.bedLevel)"
        )
        addHotspot(
            action: .codeSideProject,
            hitRect: CGRect(x: w * 0.40, y: h * 0.16, width: w * 0.27, height: h * 0.36),
            badgePos: CGPoint(x: w * 0.525, y: h * 0.555),
            badgeText: "💻 Lv.\(state.deskLevel)"
        )
        addHotspot(
            action: .cookMeal,
            hitRect: CGRect(x: w * 0.69, y: h * 0.16, width: w * 0.25, height: h * 0.34),
            badgePos: CGPoint(x: w * 0.775, y: h * 0.535),
            badgeText: "🍳 Lv.\(state.kitchenLevel)"
        )
        if state.ownedUpgrades.contains(.vinylPlayer) {
            addHotspot(
                action: .chillDecor,
                hitRect: CGRect(x: w * 0.33, y: h * 0.44, width: w * 0.09, height: h * 0.16),
                badgePos: CGPoint(x: w * 0.375, y: h * 0.57),
                badgeText: "🎵"
            )
        }
    }

    // MARK: - 2. Wok Street Atmosphere & Hotspots (`scene_street`)

    private func populateStreetAtmosphereAndHotspots(state: GameState) {
        let w = currentWorldWidth
        let h = currentWorldHeight
        let intensity = glowIntensity(for: state.timeSlot)

        // Glowing warm streetlamp halos
        addRadialGlow(texture: warmGlowTex, at: CGPoint(x: w * 0.356, y: h * 0.765), radius: h * 0.34, alpha: 0.72 * intensity, pulse: true)
        addRadialGlow(texture: warmGlowTex, at: CGPoint(x: w * 0.015, y: h * 0.725), radius: h * 0.24, alpha: 0.56 * intensity, pulse: false)

        // Cozy warm storefront window glows (24h Mart + Bloomer Café pendants)
        addRadialGlow(texture: warmGlowTex, at: CGPoint(x: w * 0.21, y: h * 0.34), radius: h * 0.30, alpha: 0.36 * intensity, pulse: false)
        addRadialGlow(texture: warmGlowTex, at: CGPoint(x: w * 0.555, y: h * 0.42), radius: h * 0.24, alpha: 0.48 * intensity, pulse: true)
        addRadialGlow(texture: warmGlowTex, at: CGPoint(x: w * 0.635, y: h * 0.42), radius: h * 0.22, alpha: 0.44 * intensity, pulse: true, delay: 0.6)

        // Electric pink/cyan neon dumbbell sign halo on Iron Gym!
        addRadialGlow(texture: coolGlowTex, at: CGPoint(x: w * 0.828, y: h * 0.555), radius: h * 0.26, alpha: 0.68 * intensity, pulse: true)

        // Subtle drifting evening street motes
        spawnFloatingMotes(count: 16, color: UIColor(red: 1.0, green: 0.86, blue: 0.58, alpha: 0.55), yRange: (h * 0.18)...(h * 0.78), riseBias: 6)

        // Interactive Hotspots over 24h Wok Mart, Bloomer Café & Iron Gym
        addHotspot(
            action: .partTimeMart,
            hitRect: CGRect(x: w * 0.05, y: h * 0.15, width: w * 0.33, height: h * 0.44),
            badgePos: CGPoint(x: w * 0.215, y: h * 0.63),
            badgeText: "🏪 \(L10n.tr("action.mart.title"))"
        )
        addHotspot(
            action: .cafeHangout,
            hitRect: CGRect(x: w * 0.42, y: h * 0.15, width: w * 0.29, height: h * 0.46),
            badgePos: CGPoint(x: w * 0.565, y: h * 0.66),
            badgeText: "☕ \(L10n.tr("action.cafe.title"))"
        )
        addHotspot(
            action: .gymWorkout,
            hitRect: CGRect(x: w * 0.74, y: h * 0.15, width: w * 0.22, height: h * 0.46),
            badgePos: CGPoint(x: w * 0.83, y: h * 0.65),
            badgeText: "💪 \(L10n.tr("action.gym.title"))"
        )
    }

    // MARK: - 3. Tech Office Atmosphere & Hotspots (`scene_office`)

    private func populateOfficeAtmosphereAndHotspots(state: GameState) {
        let w = currentWorldWidth
        let h = currentWorldHeight
        let intensity = glowIntensity(for: state.timeSlot)

        // Overhead loft pendant lamps & hanging Edison bulbs
        let pendants: [(CGFloat, CGFloat, CGFloat)] = [
            (0.215, 0.79, 0.24),
            (0.282, 0.72, 0.20),
            (0.500, 0.79, 0.26),
            (0.745, 0.72, 0.20),
            (0.830, 0.79, 0.24),
            (0.095, 0.68, 0.14),
            (0.780, 0.71, 0.14),
            (0.900, 0.68, 0.14),
            (0.945, 0.71, 0.14)
        ]
        for (idx, p) in pendants.enumerated() {
            addRadialGlow(
                texture: warmGlowTex,
                at: CGPoint(x: w * p.0, y: h * p.1),
                radius: h * p.2,
                alpha: 0.46 * intensity,
                pulse: idx % 2 == 0,
                delay: Double(idx) * 0.22
            )
        }

        // Subtle monitor screen glow on center desk
        addRadialGlow(texture: coolGlowTex, at: CGPoint(x: w * 0.50, y: h * 0.46), radius: h * 0.16, alpha: 0.22 * intensity, pulse: true)

        // Tiny rising espresso steam on right coffee counter
        spawnContinuousSteam(at: CGPoint(x: w * 0.955, y: h * 0.455), spreadX: 6, interval: 1.05)

        // Soft floating dust motes in the loft sunlight/pendant beams
        spawnFloatingMotes(count: 16, color: UIColor(red: 1.0, green: 0.92, blue: 0.72, alpha: 0.52), yRange: (h * 0.24)...(h * 0.78), riseBias: 3)

        // Interactive Hotspots for Day Shift & Overtime Crunch desks
        addHotspot(
            action: .officeShift,
            hitRect: CGRect(x: w * 0.14, y: h * 0.18, width: w * 0.42, height: h * 0.36),
            badgePos: CGPoint(x: w * 0.34, y: h * 0.56),
            badgeText: "💼 \(L10n.tr("action.officeShift.title"))"
        )
        addHotspot(
            action: .officeOvertime,
            hitRect: CGRect(x: w * 0.61, y: h * 0.18, width: w * 0.30, height: h * 0.36),
            badgePos: CGPoint(x: w * 0.75, y: h * 0.56),
            badgeText: "⚡ \(L10n.tr("action.officeOvertime.title"))"
        )
    }

    // MARK: - 4. Night Market Atmosphere & Hotspots (`scene_market`)

    private func populateMarketAtmosphereAndHotspots(state: GameState) {
        let w = currentWorldWidth
        let h = currentWorldHeight
        let intensity = max(0.75, glowIntensity(for: state.timeSlot))

        // Overhead glowing red & amber paper lantern bokeh halos!
        let lanterns: [(CGFloat, CGFloat, Bool)] = [
            (0.032, 0.90, true), (0.102, 0.86, false), (0.165, 0.84, true),
            (0.235, 0.84, false), (0.295, 0.86, true), (0.345, 0.88, false),
            (0.390, 0.91, true), (0.655, 0.80, true), (0.688, 0.78, false),
            (0.725, 0.79, true), (0.788, 0.80, false), (0.842, 0.83, true),
            (0.908, 0.86, false), (0.968, 0.91, true),
            // Hanging stall lanterns
            (0.143, 0.49, true), (0.355, 0.54, true), (0.652, 0.54, true),
            (0.692, 0.49, true), (0.858, 0.49, true)
        ]
        for (idx, l) in lanterns.enumerated() {
            addRadialGlow(
                texture: l.2 ? emberGlowTex : warmGlowTex,
                at: CGPoint(x: w * l.0, y: h * l.1),
                radius: h * (l.1 > 0.7 ? 0.14 : 0.12),
                alpha: 0.54 * intensity,
                pulse: true,
                delay: Double(idx) * 0.17
            )
        }

        // Flickering fiery wok burner glow at the hero center cast-iron wok!
        let wokFire = addRadialGlow(
            texture: emberGlowTex,
            at: CGPoint(x: w * 0.425, y: h * 0.395),
            radius: h * 0.24,
            alpha: 0.82 * intensity,
            pulse: false
        )
        wokFire.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 1.16, duration: 0.18),
                SKAction.fadeAlpha(to: 0.95 * intensity, duration: 0.18)
            ]),
            SKAction.group([
                SKAction.scale(to: 0.92, duration: 0.22),
                SKAction.fadeAlpha(to: 0.65 * intensity, duration: 0.22)
            ])
        ])))

        // Fragrant rising steam from hero iron wok, dumpling steamers, & skewer grill!
        spawnContinuousSteam(at: CGPoint(x: w * 0.425, y: h * 0.43), spreadX: 16, interval: 0.48)
        spawnContinuousSteam(at: CGPoint(x: w * 0.205, y: h * 0.47), spreadX: 12, interval: 0.82)
        spawnContinuousSteam(at: CGPoint(x: w * 0.735, y: h * 0.43), spreadX: 14, interval: 0.92)

        // Warm drifting golden lantern bokeh sparks floating upward across the market
        spawnFloatingMotes(count: 24, color: UIColor(red: 1.0, green: 0.76, blue: 0.32, alpha: 0.78), yRange: (h * 0.16)...(h * 0.88), riseBias: 20)

        // Interactive Hotspots for Wok Toss Rush Stall & Quick Night Stall
        let bossBadge = state.ownedUpgrades.contains(.wokStallLicense)
            ? "🔥 ★ \(L10n.tr("action.wokToss.title")) ★"
            : "🔥 \(L10n.tr("action.wokToss.title"))"
        addHotspot(
            action: .nightMarketWokToss,
            hitRect: CGRect(x: w * 0.34, y: h * 0.18, width: w * 0.33, height: h * 0.46),
            badgePos: CGPoint(x: w * 0.505, y: h * 0.66),
            badgeText: bossBadge,
            highlightAmber: true
        )
        addHotspot(
            action: .nightMarketQuickStall,
            hitRect: CGRect(x: w * 0.68, y: h * 0.18, width: w * 0.20, height: h * 0.44),
            badgePos: CGPoint(x: w * 0.775, y: h * 0.62),
            badgeText: "🍢 \(L10n.tr("action.quickStall.title"))"
        )
    }

    // MARK: - 5. Hand-Crafted Layered Twilight/Starry Rooftop Panorama (`rooftop`)

    private func buildHandCraftedRooftop(state: GameState) {
        let w = currentWorldWidth
        let h = currentWorldHeight
        let deckH = groundY + h * 0.08

        // 1. Multi-stop painterly twilight sky gradient texture
        let skyTex = makeRooftopSkyTexture(size: CGSize(width: w, height: h), time: state.timeSlot)
        let skySprite = SKSpriteNode(texture: skyTex, size: CGSize(width: w, height: h))
        skySprite.anchorPoint = .zero
        skySprite.zPosition = 0
        backgroundLayer.addChild(skySprite)

        // 2. Moon + Halo + Twinkling Starfield (visible prominently in evening/night/lateNight, softly visible in twilight)
        let starAlpha: CGFloat = state.timeSlot.isDark ? 0.95 : (state.timeSlot == .evening ? 0.65 : 0.18)
        if starAlpha > 0.25 {
            let moonPos = CGPoint(x: w * 0.78, y: h * 0.80)
            addRadialGlow(texture: warmGlowTex, at: moonPos, radius: h * 0.28, alpha: 0.42 * starAlpha, pulse: true)

            let moon = SKShapeNode(circleOfRadius: h * 0.052)
            moon.fillColor = UIColor(red: 1.0, green: 0.96, blue: 0.84, alpha: 0.96)
            moon.strokeColor = .clear
            moon.position = moonPos
            moon.zPosition = 1
            backgroundLayer.addChild(moon)

            // 48 individually twinkling stars across the upper twilight sky
            for i in 0..<48 {
                let sx = CGFloat((i * 89 + 29) % Int(max(200, w)))
                let sy = h * 0.48 + CGFloat((i * 53 + 17) % Int(max(80, h * 0.48)))
                let radius: CGFloat = (i % 5 == 0) ? 2.1 : ((i % 2 == 0) ? 1.4 : 1.0)
                let star = SKShapeNode(circleOfRadius: radius)
                star.fillColor = (i % 4 == 0)
                    ? UIColor(red: 1.0, green: 0.92, blue: 0.74, alpha: starAlpha)
                    : UIColor(red: 0.92, green: 0.95, blue: 1.0, alpha: starAlpha)
                star.strokeColor = .clear
                star.position = CGPoint(x: sx, y: sy)
                star.zPosition = 1
                backgroundLayer.addChild(star)

                let twinkleDur = 1.1 + Double(i % 7) * 0.35
                star.run(SKAction.repeatForever(SKAction.sequence([
                    SKAction.wait(forDuration: Double(i % 5) * 0.28),
                    SKAction.fadeAlpha(to: starAlpha * 0.22, duration: twinkleDur),
                    SKAction.fadeAlpha(to: starAlpha, duration: twinkleDur)
                ])))
            }
        }

        // 3. Layered Distant City Skyline Silhouettes + Dozens of Twinkling Golden Apartment Windows!
        buildRooftopSkyline(width: w, height: h, baseY: deckH, time: state.timeSlot)

        // 4. Chain-link Fence + Galvanized Posts spanning across the rooftop edge
        let fenceH = h * 0.30
        let fenceBaseY = deckH + 18
        let fenceTex = makeChainLinkFenceTexture(width: w, height: fenceH)
        let fenceSprite = SKSpriteNode(texture: fenceTex, size: CGSize(width: w, height: fenceH))
        fenceSprite.anchorPoint = .zero
        fenceSprite.position = CGPoint(x: 0, y: fenceBaseY)
        fenceSprite.zPosition = 6
        backgroundLayer.addChild(fenceSprite)

        // 5. Concrete Parapet Wall & Textured Walkable Rooftop Deck
        let deckTex = makeRooftopDeckTexture(width: w, deckHeight: deckH, parapetHeight: 24)
        let deckSprite = SKSpriteNode(texture: deckTex, size: CGSize(width: w, height: deckH + 24))
        deckSprite.anchorPoint = .zero
        deckSprite.position = .zero
        deckSprite.zPosition = 7
        backgroundLayer.addChild(deckSprite)

        // 6. Draped Warm Glowing Fairy String Lights with Radial Bokeh Halos across poles!
        buildRooftopFairyLights(width: w, height: h, fenceTopY: fenceBaseY + fenceH, time: state.timeSlot)

        // 7. Rooftop Props: Glowing Retro Vending Machine + AC Unit with cozy cat blanket under Mochi + Wooden Bench
        let vendX = w * 0.12
        buildVendingMachine(at: CGPoint(x: vendX, y: deckH - 6), height: h * 0.34, time: state.timeSlot)

        let mochiWorldX = worldX(fromCatalogX: GameCatalog.npc(.mochi).worldX, location: .rooftop)
        buildACUnit(centerX: mochiWorldX, baseY: deckH - 4, width: 82, height: 50)

        // Cozy wooden crate bench near Dusk
        let duskX = worldX(fromCatalogX: GameCatalog.npc(.dusk).worldX, location: .rooftop)
        buildRooftopCrate(centerX: duskX + 56, baseY: deckH - 4)

        // 8. Drifting Golden Fireflies & Twilight Wind Motes!
        spawnFloatingMotes(
            count: 26,
            color: UIColor(red: 0.98, green: 0.92, blue: 0.50, alpha: 0.82),
            yRange: (deckH * 0.8)...(h * 0.86),
            riseBias: 8
        )

        // Interactive Hotspots for Vending Machine (Chill & Reflect) and AC Unit / Mochi
        addHotspot(
            action: .rooftopReflect,
            hitRect: CGRect(x: vendX - 38, y: deckH - 6, width: 76, height: h * 0.36),
            badgePos: CGPoint(x: vendX, y: deckH + h * 0.38),
            badgeText: "🥤 \(L10n.tr("action.reflect.title"))"
        )
        addHotspot(
            action: .feedMochi,
            hitRect: CGRect(x: mochiWorldX - 46, y: deckH - 4, width: 92, height: 92),
            badgePos: CGPoint(x: mochiWorldX, y: deckH + 104),
            badgeText: "🐾 \(L10n.tr("action.feedMochi.title"))"
        )
    }

    private func buildRooftopSkyline(width w: CGFloat, height h: CGFloat, baseY: CGFloat, time: TimeSlot) {
        let isTwilightOrNight = time.isDark || time == .evening

        // Layer A: Far hazy silhouettes
        var fx: CGFloat = -12
        var fi = 0
        while fx < w + 40 {
            let bw = CGFloat(46 + (fi * 31) % 44)
            let bh = h * (0.28 + CGFloat((fi * 19) % 24) / 100.0)
            let bldg = SKShapeNode(rect: CGRect(x: fx, y: baseY, width: bw, height: bh))
            bldg.fillColor = isTwilightOrNight
                ? UIColor(red: 0.14, green: 0.15, blue: 0.28, alpha: 0.86)
                : UIColor(red: 0.44, green: 0.50, blue: 0.65, alpha: 0.58)
            bldg.strokeColor = .clear
            bldg.zPosition = 2
            backgroundLayer.addChild(bldg)

            // Occasional spire with blinking red beacon
            if fi % 4 == 1 {
                let spire = SKSpriteNode(color: UIColor(red: 0.18, green: 0.20, blue: 0.32, alpha: 0.9), size: CGSize(width: 2, height: 18))
                spire.anchorPoint = CGPoint(x: 0.5, y: 0)
                spire.position = CGPoint(x: fx + bw / 2, y: baseY + bh)
                spire.zPosition = 2
                backgroundLayer.addChild(spire)

                let beacon = SKShapeNode(circleOfRadius: 2.2)
                beacon.fillColor = UIColor(red: 1.0, green: 0.26, blue: 0.22, alpha: 0.95)
                beacon.strokeColor = .clear
                beacon.position = CGPoint(x: fx + bw / 2, y: baseY + bh + 19)
                beacon.zPosition = 3
                backgroundLayer.addChild(beacon)
                beacon.run(SKAction.repeatForever(SKAction.sequence([
                    SKAction.fadeAlpha(to: 0.15, duration: 0.9),
                    SKAction.fadeAlpha(to: 1.0, duration: 0.9)
                ])))
            }

            fx += bw - 5
            fi += 1
        }

        // Layer B: Mid-ground skyline with dozens of twinkling golden apartment windows
        var mx: CGFloat = 8
        var mi = 0
        while mx < w + 40 {
            let bw = CGFloat(52 + (mi * 27) % 42)
            let bh = h * (0.18 + CGFloat((mi * 23) % 25) / 100.0)
            let bldg = SKShapeNode(rect: CGRect(x: mx, y: baseY, width: bw, height: bh))
            bldg.fillColor = isTwilightOrNight
                ? UIColor(red: 0.08, green: 0.10, blue: 0.20, alpha: 0.96)
                : UIColor(red: 0.32, green: 0.38, blue: 0.52, alpha: 0.80)
            bldg.strokeColor = UIColor(red: 0.24, green: 0.26, blue: 0.42, alpha: 0.35)
            bldg.lineWidth = 1.0
            bldg.zPosition = 4
            backgroundLayer.addChild(bldg)

            // Twinkling golden & warm cream apartment windows
            if isTwilightOrNight {
                let winStepX: CGFloat = 11
                let winStepY: CGFloat = 13
                var wy = baseY + 18
                var row = 0
                while wy < baseY + bh - 12 {
                    var wx = mx + 7
                    var col = 0
                    while wx < mx + bw - 10 {
                        let hash = (mi * 17 + row * 13 + col * 7) % 11
                        if hash != 0 && hash != 3 && hash != 6 {
                            let isCoolTV = (hash == 9)
                            let wColor = isCoolTV
                                ? UIColor(red: 0.62, green: 0.86, blue: 1.0, alpha: 0.72)
                                : (hash % 2 == 0
                                    ? UIColor(red: 1.0, green: 0.82, blue: 0.42, alpha: 0.88)
                                    : UIColor(red: 1.0, green: 0.92, blue: 0.68, alpha: 0.78))
                            let win = SKSpriteNode(color: wColor, size: CGSize(width: 5.5, height: 7.5))
                            win.position = CGPoint(x: wx, y: wy)
                            win.zPosition = 5
                            backgroundLayer.addChild(win)

                            // Gentle independent twinkle on ~30% of windows
                            if (mi + row + col) % 3 == 0 {
                                let d = 2.0 + Double((mi + col) % 5) * 0.7
                                win.run(SKAction.repeatForever(SKAction.sequence([
                                    SKAction.wait(forDuration: Double(row % 4) * 0.5),
                                    SKAction.fadeAlpha(to: 0.32, duration: d),
                                    SKAction.fadeAlpha(to: 0.92, duration: d)
                                ])))
                            }
                        }
                        wx += winStepX
                        col += 1
                    }
                    wy += winStepY
                    row += 1
                }
            }
            mx += bw - 3
            mi += 1
        }
    }

    private func buildRooftopFairyLights(width w: CGFloat, height h: CGFloat, fenceTopY: CGFloat, time: TimeSlot) {
        let topY = min(h - 24, fenceTopY + h * 0.32)
        let poleXs: [CGFloat] = [24, w * 0.5, w - 24]

        // Tall slim metal string-light poles rising from fence posts
        for px in poleXs {
            let pole = SKSpriteNode(color: UIColor(red: 0.16, green: 0.17, blue: 0.24, alpha: 1), size: CGSize(width: 3.5, height: topY - groundY))
            pole.anchorPoint = CGPoint(x: 0.5, y: 0)
            pole.position = CGPoint(x: px, y: groundY)
            pole.zPosition = 14
            propLayer.addChild(pole)
        }

        let intensity = max(0.75, glowIntensity(for: time))

        // Two graceful catenary spans with glowing warm Edison bulbs + radial bokeh halos
        let spans: [(CGFloat, CGFloat)] = [(poleXs[0], poleXs[1]), (poleXs[1], poleXs[2])]
        for (spanIdx, span) in spans.enumerated() {
            let wirePath = CGMutablePath()
            wirePath.move(to: CGPoint(x: span.0, y: topY))
            let midX = (span.0 + span.1) / 2
            let sagY = topY - h * 0.11
            wirePath.addQuadCurve(to: CGPoint(x: span.1, y: topY), control: CGPoint(x: midX, y: sagY))
            let wire = SKShapeNode(path: wirePath)
            wire.strokeColor = UIColor(red: 0.12, green: 0.12, blue: 0.18, alpha: 0.85)
            wire.lineWidth = 1.6
            wire.zPosition = 16
            propLayer.addChild(wire)

            let bulbsPerSpan = 7
            for b in 1...bulbsPerSpan {
                let t = CGFloat(b) / CGFloat(bulbsPerSpan + 1)
                let bx = span.0 + (span.1 - span.0) * t
                // Quadratic Bezier Y evaluation
                let oneMinusT = 1 - t
                let by = oneMinusT * oneMinusT * topY + 2 * oneMinusT * t * sagY + t * t * topY

                let bulb = SKShapeNode(circleOfRadius: 3.8)
                bulb.fillColor = UIColor(red: 1.0, green: 0.94, blue: 0.72, alpha: 1)
                bulb.strokeColor = UIColor(red: 0.98, green: 0.72, blue: 0.30, alpha: 0.8)
                bulb.lineWidth = 1.0
                bulb.position = CGPoint(x: bx, y: by - 4)
                bulb.zPosition = 19
                atmosphereLayer.addChild(bulb)

                addRadialGlow(
                    texture: warmGlowTex,
                    at: CGPoint(x: bx, y: by - 4),
                    radius: h * 0.115,
                    alpha: 0.62 * intensity,
                    pulse: true,
                    delay: Double(spanIdx * 7 + b) * 0.18
                )
            }
        }
    }

    private func buildVendingMachine(at basePos: CGPoint, height vh: CGFloat, time: TimeSlot) {
        let vw: CGFloat = vh * 0.56
        let container = SKNode()
        container.position = basePos
        container.zPosition = 15

        // Warm pool of light on concrete beneath machine
        let floorGlow = SKSpriteNode(texture: warmGlowTex, size: CGSize(width: vw * 2.2, height: 28))
        floorGlow.position = CGPoint(x: 0, y: 2)
        floorGlow.blendMode = .add
        floorGlow.alpha = 0.44 * glowIntensity(for: time)
        container.addChild(floorGlow)

        // Machine body
        let body = SKShapeNode(rect: CGRect(x: -vw / 2, y: 0, width: vw, height: vh), cornerRadius: 7)
        body.fillColor = UIColor(red: 0.86, green: 0.89, blue: 0.94, alpha: 1)
        body.strokeColor = ink
        body.lineWidth = 2.2
        container.addChild(body)

        // Red retro header stripe
        let header = SKShapeNode(rect: CGRect(x: -vw / 2 + 3, y: vh - 18, width: vw - 6, height: 14), cornerRadius: 4)
        header.fillColor = UIColor(red: 0.86, green: 0.30, blue: 0.26, alpha: 1)
        header.strokeColor = .clear
        container.addChild(header)

        // Glowing illuminated display window
        let winH = vh * 0.52
        let winRect = CGRect(x: -vw / 2 + 6, y: vh - 22 - winH, width: vw - 12, height: winH)
        let win = SKShapeNode(rect: winRect, cornerRadius: 4)
        win.fillColor = UIColor(red: 1.0, green: 0.95, blue: 0.82, alpha: 0.96)
        win.strokeColor = ink
        win.lineWidth = 1.6
        container.addChild(win)

        // Colorful miniature drink rows inside window
        let canColors: [UIColor] = [
            UIColor(red: 0.92, green: 0.34, blue: 0.28, alpha: 1),
            UIColor(red: 0.26, green: 0.68, blue: 0.50, alpha: 1),
            UIColor(red: 0.96, green: 0.72, blue: 0.24, alpha: 1),
            UIColor(red: 0.32, green: 0.58, blue: 0.88, alpha: 1)
        ]
        for row in 0..<3 {
            let ry = winRect.minY + 8 + CGFloat(row) * (winH / 3.2)
            for col in 0..<4 {
                let rx = winRect.minX + 6 + CGFloat(col) * ((winRect.width - 12) / 4.0)
                let can = SKSpriteNode(color: canColors[(row + col) % canColors.count], size: CGSize(width: 6, height: 9))
                can.anchorPoint = .zero
                can.position = CGPoint(x: rx, y: ry)
                container.addChild(can)
            }
        }

        // Pickup slot
        let slot = SKShapeNode(rect: CGRect(x: -vw / 2 + 8, y: 10, width: vw - 16, height: 15), cornerRadius: 3)
        slot.fillColor = UIColor(red: 0.18, green: 0.20, blue: 0.26, alpha: 1)
        slot.strokeColor = ink
        slot.lineWidth = 1.4
        container.addChild(slot)

        propLayer.addChild(container)

        // Soft glowing aura around the illuminated glass
        addRadialGlow(
            texture: warmGlowTex,
            at: CGPoint(x: basePos.x, y: basePos.y + vh * 0.55),
            radius: vh * 0.82,
            alpha: 0.52 * glowIntensity(for: time),
            pulse: true
        )
    }

    private func buildACUnit(centerX: CGFloat, baseY: CGFloat, width: CGFloat, height: CGFloat) {
        let container = SKNode()
        container.position = CGPoint(x: centerX, y: baseY)
        container.zPosition = 16

        // Galvanized outdoor AC metal box
        let box = SKShapeNode(rect: CGRect(x: -width / 2, y: 0, width: width, height: height), cornerRadius: 5)
        box.fillColor = UIColor(red: 0.68, green: 0.70, blue: 0.74, alpha: 1)
        box.strokeColor = ink
        box.lineWidth = 2.2
        container.addChild(box)

        // Top ledge highlight
        let topRim = SKSpriteNode(color: UIColor.white.withAlphaComponent(0.32), size: CGSize(width: width - 8, height: 3))
        topRim.position = CGPoint(x: 0, y: height - 3)
        container.addChild(topRim)

        // Circular fan grille on left side
        let fanCenter = CGPoint(x: -width * 0.16, y: height * 0.50)
        let grille = SKShapeNode(circleOfRadius: height * 0.36)
        grille.fillColor = UIColor(red: 0.24, green: 0.26, blue: 0.32, alpha: 1)
        grille.strokeColor = ink
        grille.lineWidth = 1.8
        grille.position = fanCenter
        container.addChild(grille)

        // Slowly spinning fan blades inside grille
        let fanHub = SKNode()
        fanHub.position = fanCenter
        for b in 0..<3 {
            let blade = SKShapeNode(ellipseOf: CGSize(width: 6, height: height * 0.56))
            blade.fillColor = UIColor(red: 0.42, green: 0.45, blue: 0.52, alpha: 0.85)
            blade.strokeColor = .clear
            blade.zRotation = CGFloat(b) * (.pi / 3.0)
            fanHub.addChild(blade)
        }
        fanHub.run(SKAction.repeatForever(SKAction.rotate(byAngle: -.pi * 2, duration: 2.8)))
        container.addChild(fanHub)

        // Louver vents on right side
        for row in 0..<4 {
            let vent = SKSpriteNode(color: ink.withAlphaComponent(0.55), size: CGSize(width: 18, height: 2))
            vent.position = CGPoint(x: width * 0.26, y: 12 + CGFloat(row) * 8)
            container.addChild(vent)
        }

        // Cozy folded plum-terracotta blanket on top of AC unit for Mochi!
        let blanket = SKShapeNode(rect: CGRect(x: -28, y: height - 2, width: 56, height: 9), cornerRadius: 4)
        blanket.fillColor = UIColor(red: 0.78, green: 0.38, blue: 0.32, alpha: 1)
        blanket.strokeColor = ink
        blanket.lineWidth = 1.6
        container.addChild(blanket)

        propLayer.addChild(container)
    }

    private func buildRooftopCrate(centerX: CGFloat, baseY: CGFloat) {
        let crate = SKShapeNode(rect: CGRect(x: centerX - 24, y: baseY, width: 48, height: 28), cornerRadius: 4)
        crate.fillColor = UIColor(red: 0.54, green: 0.38, blue: 0.26, alpha: 1)
        crate.strokeColor = ink
        crate.lineWidth = 2.0
        crate.zPosition = 15
        propLayer.addChild(crate)

        for sy in [baseY + 9, baseY + 19] as [CGFloat] {
            let slat = SKSpriteNode(color: ink.withAlphaComponent(0.4), size: CGSize(width: 44, height: 1.5))
            slat.position = CGPoint(x: centerX, y: sy)
            slat.zPosition = 16
            propLayer.addChild(slat)
        }
    }

    // MARK: - Actors (NPCs + Player + Grounded Contact Shadows)

    private func spawnNPCs(for location: LocationID) {
        let charH = max(84, min(116, currentWorldHeight * 0.295))
        let charW = charH * (112.0 / 152.0)

        for def in GameCatalog.npcs(at: location) {
            let tex = WokCharacterRenderer.npcTexture(id: def.id, walkPhase: 0)
            let nodeSize = def.isPet
                ? CGSize(width: charW * 0.78, height: charW * 0.66)
                : CGSize(width: charW, height: charH)
            let nx = worldX(fromCatalogX: def.worldX, location: location)
            let ny: CGFloat
            if def.isPet && location == .rooftop {
                // Perched snugly on top of the rooftop AC unit blanket!
                ny = groundY + currentWorldHeight * 0.08 + 50
            } else {
                ny = groundY
            }

            // Soft elliptical grounded contact shadow right under NPC feet / paws
            let shadow = SKSpriteNode(
                texture: contactShadowTex,
                size: CGSize(width: nodeSize.width * 0.72, height: def.isPet ? 11 : 14)
            )
            shadow.position = CGPoint(x: nx, y: ny + 2)
            shadow.alpha = 0.56
            shadow.zPosition = 65
            actorLayer.addChild(shadow)

            let node = SKSpriteNode(texture: tex, size: nodeSize)
            node.name = "npc:\(def.id.rawValue)"
            node.anchorPoint = CGPoint(x: 0.5, y: 0.04)
            node.position = CGPoint(x: nx, y: ny)
            node.zPosition = 70

            // Warm floating name tag pill
            let tag = SKLabelNode(fontNamed: "AvenirNext-Bold")
            tag.text = L10n.tr(def.id.nameKey)
            tag.fontSize = 10.5
            tag.fontColor = UIColor(red: 1.0, green: 0.96, blue: 0.88, alpha: 1)
            tag.verticalAlignmentMode = .center
            tag.position = CGPoint(x: 0, y: nodeSize.height + 12)

            let pillW = max(48, tag.frame.width + 14)
            let tagBg = SKShapeNode(rectOf: CGSize(width: pillW, height: 19), cornerRadius: 9.5)
            tagBg.fillColor = UIColor(red: 0.13, green: 0.11, blue: 0.16, alpha: 0.80)
            tagBg.strokeColor = UIColor(red: 1.0, green: 0.86, blue: 0.60, alpha: 0.42)
            tagBg.lineWidth = 1.1
            tagBg.position = tag.position
            node.addChild(tagBg)
            node.addChild(tag)

            if def.isPet {
                // Gentle cozy cat breathing on top of AC unit + floating sleepy Zzz / purr sparkle
                let breathe = SKAction.repeatForever(SKAction.sequence([
                    SKAction.group([
                        SKAction.scaleY(to: 1.045, duration: 1.35),
                        SKAction.scaleX(to: 0.98, duration: 1.35)
                    ]),
                    SKAction.group([
                        SKAction.scaleY(to: 0.975, duration: 1.35),
                        SKAction.scaleX(to: 1.02, duration: 1.35)
                    ])
                ]))
                node.run(breathe)
                spawnMochiPurrSparkles(at: CGPoint(x: nx + 10, y: ny + nodeSize.height * 0.82))
            } else {
                let breathe = SKAction.repeatForever(SKAction.sequence([
                    SKAction.scaleY(to: 1.022, duration: 1.25),
                    SKAction.scaleY(to: 0.992, duration: 1.25)
                ]))
                node.run(breathe)
            }

            actorLayer.addChild(node)
            npcNodes[def.id] = node
        }
    }

    private func spawnPlayer(for location: LocationID, state: GameState, resetPlayerX: Bool, prevRatio: CGFloat) {
        let charH = max(88, min(120, currentWorldHeight * 0.305))
        let charW = charH * (112.0 / 152.0)

        let startX: CGFloat
        if resetPlayerX {
            switch location {
            case .apartment: startX = currentWorldWidth * 0.44
            case .nightMarket: startX = currentWorldWidth * 0.48
            case .office: startX = currentWorldWidth * 0.42
            case .street: startX = currentWorldWidth * 0.38
            case .rooftop: startX = currentWorldWidth * 0.46
            }
        } else {
            startX = min(max(44, prevRatio * currentWorldWidth), currentWorldWidth - 44)
        }
        targetWalkX = startX
        isWalking = false

        // Soft elliptical grounded contact shadow right under player's sneakers
        let shadow = SKSpriteNode(
            texture: contactShadowTex,
            size: CGSize(width: charW * 0.74, height: 15)
        )
        shadow.position = CGPoint(x: startX, y: groundY + 2)
        shadow.alpha = 0.62
        shadow.zPosition = 75
        actorLayer.addChild(shadow)
        playerShadowNode = shadow

        let pTex = WokCharacterRenderer.playerTexture(
            outfit: state.equippedOutfit,
            face: state.currentMoodFace,
            walkPhase: 0
        )
        playerNode = SKSpriteNode(texture: pTex, size: CGSize(width: charW, height: charH))
        playerNode.anchorPoint = CGPoint(x: 0.5, y: 0.04)
        playerNode.position = CGPoint(x: startX, y: groundY)
        playerNode.zPosition = 80
        actorLayer.addChild(playerNode)

        // Subtle organic idle breathing
        let breathe = SKAction.repeatForever(SKAction.sequence([
            SKAction.scaleY(to: 1.022, duration: 1.15),
            SKAction.scaleY(to: 0.992, duration: 1.15)
        ]))
        playerNode.run(breathe, withKey: "breathe")

        centerCamera(onX: startX, animated: false)
    }

    // MARK: - Ambient Effects & Hotspot Builders

    @discardableResult
    private func addRadialGlow(
        texture: SKTexture,
        at position: CGPoint,
        radius: CGFloat,
        alpha: CGFloat,
        pulse: Bool,
        delay: TimeInterval = 0
    ) -> SKSpriteNode {
        let clampedAlpha = min(1.0, max(0.05, alpha))
        let glow = SKSpriteNode(texture: texture, size: CGSize(width: radius * 2, height: radius * 2))
        glow.position = position
        glow.blendMode = .add
        glow.alpha = clampedAlpha
        glow.zPosition = 18
        atmosphereLayer.addChild(glow)

        if pulse {
            let dur = 1.7 + Double(Int(position.x) % 5) * 0.25
            let seq = SKAction.sequence([
                SKAction.fadeAlpha(to: clampedAlpha * 0.72, duration: dur),
                SKAction.fadeAlpha(to: min(1.0, clampedAlpha * 1.12), duration: dur)
            ])
            if delay > 0 {
                glow.run(SKAction.sequence([SKAction.wait(forDuration: delay), SKAction.repeatForever(seq)]))
            } else {
                glow.run(SKAction.repeatForever(seq))
            }
        }
        return glow
    }

    private func spawnFloatingMotes(count: Int, color: UIColor, yRange: ClosedRange<CGFloat>, riseBias: CGFloat) {
        let w = currentWorldWidth
        for i in 0..<count {
            let r = CGFloat.random(in: 1.3...3.0)
            let mote = SKShapeNode(circleOfRadius: r)
            mote.fillColor = color
            mote.strokeColor = .clear
            mote.blendMode = .add
            mote.alpha = CGFloat.random(in: 0.20...0.75)
            mote.position = CGPoint(x: CGFloat.random(in: 20...(w - 20)), y: CGFloat.random(in: yRange))
            mote.zPosition = 24
            atmosphereLayer.addChild(mote)

            let driftDur = TimeInterval.random(in: 3.4...6.2)
            let dx = CGFloat.random(in: -22...22)
            let dy = CGFloat.random(in: -10...16) + riseBias
            let loop = SKAction.repeatForever(SKAction.sequence([
                SKAction.wait(forDuration: Double(i % 4) * 0.18),
                SKAction.group([
                    SKAction.moveBy(x: dx, y: dy, duration: driftDur),
                    SKAction.sequence([
                        SKAction.fadeAlpha(to: 0.85, duration: driftDur * 0.45),
                        SKAction.fadeAlpha(to: 0.15, duration: driftDur * 0.55)
                    ])
                ]),
                SKAction.moveBy(x: -dx, y: -dy, duration: 0.01)
            ]))
            mote.run(loop)
        }
    }

    private func spawnContinuousSteam(at origin: CGPoint, spreadX: CGFloat, interval: TimeInterval) {
        let emitter = SKNode()
        emitter.position = origin
        emitter.zPosition = 24
        atmosphereLayer.addChild(emitter)

        let spawn = SKAction.run { [weak emitter, weak self] in
            guard let emitter, let self else { return }
            let sz = CGFloat.random(in: 16...28)
            let wisp = SKSpriteNode(texture: self.steamWispTex, size: CGSize(width: sz, height: sz))
            wisp.position = CGPoint(x: CGFloat.random(in: -spreadX...spreadX), y: 0)
            wisp.alpha = 0.0
            emitter.addChild(wisp)

            let dur = TimeInterval.random(in: 1.8...2.8)
            wisp.run(SKAction.sequence([
                SKAction.group([
                    SKAction.moveBy(x: CGFloat.random(in: -12...14), y: CGFloat.random(in: 36...64), duration: dur),
                    SKAction.scale(to: 1.9, duration: dur),
                    SKAction.sequence([
                        SKAction.fadeAlpha(to: 0.58, duration: dur * 0.28),
                        SKAction.fadeOut(withDuration: dur * 0.72)
                    ])
                ]),
                SKAction.removeFromParent()
            ]))
        }

        emitter.run(SKAction.repeatForever(SKAction.sequence([
            spawn,
            SKAction.wait(forDuration: interval)
        ])))
    }

    private func spawnMochiPurrSparkles(at origin: CGPoint) {
        let emitter = SKNode()
        emitter.position = origin
        emitter.zPosition = 74
        actorLayer.addChild(emitter)

        let spawn = SKAction.run { [weak emitter] in
            guard let emitter else { return }
            let z = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
            z.text = Bool.random() ? "z" : "✦"
            z.fontSize = 10
            z.fontColor = UIColor(red: 1.0, green: 0.92, blue: 0.68, alpha: 0.85)
            z.position = CGPoint(x: CGFloat.random(in: -6...6), y: 0)
            z.alpha = 0
            emitter.addChild(z)

            z.run(SKAction.sequence([
                SKAction.group([
                    SKAction.moveBy(x: CGFloat.random(in: 4...12), y: 24, duration: 1.9),
                    SKAction.sequence([
                        SKAction.fadeAlpha(to: 0.85, duration: 0.35),
                        SKAction.fadeOut(withDuration: 1.55)
                    ])
                ]),
                SKAction.removeFromParent()
            ]))
        }
        emitter.run(SKAction.repeatForever(SKAction.sequence([
            spawn,
            SKAction.wait(forDuration: 2.1)
        ])))
    }

    private func addHotspot(
        action: ActionKind,
        hitRect: CGRect,
        badgePos: CGPoint,
        badgeText: String,
        highlightAmber: Bool = false
    ) {
        let nodeName = "action:\(action.rawValue)"

        // Invisible tap hitbox over the painted furniture/shop so players can tap anywhere on it
        let hitNode = SKShapeNode(rect: hitRect, cornerRadius: 8)
        hitNode.name = nodeName
        hitNode.fillColor = UIColor.white.withAlphaComponent(0.001)
        hitNode.strokeColor = .clear
        hitNode.zPosition = 32
        propLayer.addChild(hitNode)

        // Subtle floating glossy glass interaction pill badge
        let badgeContainer = SKNode()
        badgeContainer.name = nodeName
        badgeContainer.position = badgePos
        badgeContainer.zPosition = 42

        let lbl = SKLabelNode(fontNamed: "AvenirNext-Bold")
        lbl.name = nodeName
        lbl.text = badgeText
        lbl.fontSize = 10.5
        lbl.fontColor = UIColor(red: 1.0, green: 0.97, blue: 0.91, alpha: 1)
        lbl.verticalAlignmentMode = .center

        let pillW = max(56, lbl.frame.width + 18)
        let pillH: CGFloat = 23

        let pillShadow = SKShapeNode(rectOf: CGSize(width: pillW, height: pillH), cornerRadius: pillH / 2)
        pillShadow.fillColor = UIColor.black.withAlphaComponent(0.32)
        pillShadow.strokeColor = .clear
        pillShadow.position = CGPoint(x: 0, y: -2)
        badgeContainer.addChild(pillShadow)

        let pill = SKShapeNode(rectOf: CGSize(width: pillW, height: pillH), cornerRadius: pillH / 2)
        pill.name = nodeName
        pill.fillColor = highlightAmber
            ? UIColor(red: 0.78, green: 0.34, blue: 0.14, alpha: 0.88)
            : UIColor(red: 0.12, green: 0.10, blue: 0.16, alpha: 0.78)
        pill.strokeColor = highlightAmber
            ? UIColor(red: 1.0, green: 0.86, blue: 0.44, alpha: 0.92)
            : UIColor(red: 1.0, green: 0.88, blue: 0.66, alpha: 0.56)
        pill.lineWidth = 1.3
        badgeContainer.addChild(pill)

        // Subtle top glossy highlight rim
        let gloss = SKShapeNode(rectOf: CGSize(width: pillW - 10, height: 4), cornerRadius: 2)
        gloss.fillColor = UIColor.white.withAlphaComponent(0.14)
        gloss.strokeColor = .clear
        gloss.position = CGPoint(x: 0, y: pillH * 0.24)
        badgeContainer.addChild(gloss)

        badgeContainer.addChild(lbl)
        propLayer.addChild(badgeContainer)

        // Gentle floating hover bob
        let bob = SKAction.repeatForever(SKAction.sequence([
            SKAction.moveBy(x: 0, y: 3.0, duration: 1.35),
            SKAction.moveBy(x: 0, y: -3.0, duration: 1.35)
        ]))
        badgeContainer.run(bob)
    }

    private func spawnFloorRipple(at x: CGFloat) {
        let ring = SKShapeNode(ellipseOf: CGSize(width: 22, height: 8))
        ring.fillColor = UIColor(red: 1.0, green: 0.90, blue: 0.62, alpha: 0.24)
        ring.strokeColor = UIColor(red: 1.0, green: 0.92, blue: 0.66, alpha: 0.92)
        ring.lineWidth = 2.0
        ring.position = CGPoint(x: x, y: groundY + 3)
        ring.zPosition = 55
        fxLayer.addChild(ring)

        ring.run(SKAction.sequence([
            SKAction.group([
                SKAction.scaleX(to: 2.35, duration: 0.42),
                SKAction.scaleY(to: 1.85, duration: 0.42),
                SKAction.fadeOut(withDuration: 0.42)
            ]),
            SKAction.removeFromParent()
        ]))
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

        // 1. Check tapped NPCs first, then interactive hotspots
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
        }
        for node in hitNodes {
            guard let name = node.name else { continue }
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

        // 2. Otherwise walk player to tapped X with crisp floor ripple ring!
        walkPlayerToSceneX(pt.x, spawnRipple: true, actionHint: nil)
    }

    private func walkPlayerToSceneX(_ sceneX: CGFloat, spawnRipple: Bool, actionHint: String?) {
        let clamped = min(max(42, sceneX), currentWorldWidth - 42)
        targetWalkX = clamped
        isWalking = true
        if spawnRipple {
            spawnFloorRipple(at: clamped)
            DispatchQueue.main.async {
                let gen = UIImpactFeedbackGenerator(style: .light)
                gen.impactOccurred(intensity: 0.55)
            }
        }
        if let hint = actionHint {
            showSpeechBubble(text: hint, forNPC: nil)
        }
    }

    // MARK: - Frame Update (Smooth 4-Phase Walk + Shadow Follow + Camera Follow)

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
                let speed: CGFloat = 3.8
                let step = (dx > 0 ? 1 : -1) * min(speed, abs(dx))
                playerNode.position.x += step
                playerNode.xScale = dx >= 0 ? 1.0 : -1.0

                if currentTime - walkAnimationTimer > 0.11 {
                    walkAnimationTimer = currentTime
                    walkPhase = (walkPhase % 4) + 1
                    if walkPhase > 3 { walkPhase = 0 }
                    updatePlayerTexture()
                }
            }
            if !isDraggingCamera {
                centerCamera(onX: playerNode.position.x, animated: true)
            }
        }

        playerShadowNode?.position.x = playerNode.position.x
    }

    private func updatePlayerTexture() {
        guard let playerNode else { return }
        playerNode.texture = WokCharacterRenderer.playerTexture(
            outfit: currentState.equippedOutfit,
            face: currentState.currentMoodFace,
            walkPhase: walkPhase
        )
    }

    // MARK: - Coordinate & Camera Helpers

    private func worldX(fromCatalogX catalogX: CGFloat, location: LocationID) -> CGFloat {
        let ratio = catalogX / max(1, location.worldWidth)
        return min(max(42, ratio * currentWorldWidth), currentWorldWidth - 42)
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

    // MARK: - Procedural Painterly Textures (Rooftop & Radial Glows)

    private static func makeRadialTexture(inner: UIColor, mid: UIColor, outer: UIColor, size: CGFloat) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        let img = renderer.image { rctx in
            let ctx = rctx.cgContext
            let center = CGPoint(x: size / 2, y: size / 2)
            let colors = [inner.cgColor, mid.cgColor, outer.cgColor] as CFArray
            let locs: [CGFloat] = [0.0, 0.45, 1.0]
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locs) {
                ctx.drawRadialGradient(grad, startCenter: center, startRadius: 0, endCenter: center, endRadius: size / 2, options: [])
            }
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        return tex
    }

    private static func makeEllipticalShadowTexture() -> SKTexture {
        let sz = CGSize(width: 96, height: 32)
        let img = UIGraphicsImageRenderer(size: sz).image { rctx in
            let ctx = rctx.cgContext
            ctx.saveGState()
            ctx.translateBy(x: sz.width / 2, y: sz.height / 2)
            ctx.scaleBy(x: 1.0, y: sz.height / sz.width)
            let colors = [
                UIColor(red: 0.05, green: 0.03, blue: 0.06, alpha: 0.68).cgColor,
                UIColor(red: 0.05, green: 0.03, blue: 0.06, alpha: 0.25).cgColor,
                UIColor.clear.cgColor
            ] as CFArray
            let locs: [CGFloat] = [0.0, 0.55, 1.0]
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locs) {
                ctx.drawRadialGradient(grad, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: sz.width / 2, options: [])
            }
            ctx.restoreGState()
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        return tex
    }

    private func makeRooftopSkyTexture(size: CGSize, time: TimeSlot) -> SKTexture {
        let img = UIGraphicsImageRenderer(size: size).image { rctx in
            let ctx = rctx.cgContext
            let colors: [CGColor]
            switch time {
            case .morning:
                colors = [
                    UIColor(red: 0.28, green: 0.48, blue: 0.78, alpha: 1).cgColor,
                    UIColor(red: 0.58, green: 0.72, blue: 0.88, alpha: 1).cgColor,
                    UIColor(red: 0.98, green: 0.80, blue: 0.62, alpha: 1).cgColor,
                    UIColor(red: 0.96, green: 0.64, blue: 0.48, alpha: 1).cgColor
                ]
            case .noon:
                colors = [
                    UIColor(red: 0.22, green: 0.46, blue: 0.82, alpha: 1).cgColor,
                    UIColor(red: 0.42, green: 0.68, blue: 0.92, alpha: 1).cgColor,
                    UIColor(red: 0.76, green: 0.88, blue: 0.96, alpha: 1).cgColor,
                    UIColor(red: 0.92, green: 0.90, blue: 0.84, alpha: 1).cgColor
                ]
            case .evening:
                colors = [
                    UIColor(red: 0.12, green: 0.13, blue: 0.30, alpha: 1).cgColor,
                    UIColor(red: 0.30, green: 0.22, blue: 0.46, alpha: 1).cgColor,
                    UIColor(red: 0.76, green: 0.38, blue: 0.40, alpha: 1).cgColor,
                    UIColor(red: 0.98, green: 0.64, blue: 0.34, alpha: 1).cgColor
                ]
            case .night:
                colors = [
                    UIColor(red: 0.05, green: 0.07, blue: 0.18, alpha: 1).cgColor,
                    UIColor(red: 0.11, green: 0.14, blue: 0.32, alpha: 1).cgColor,
                    UIColor(red: 0.24, green: 0.20, blue: 0.42, alpha: 1).cgColor,
                    UIColor(red: 0.52, green: 0.32, blue: 0.44, alpha: 1).cgColor
                ]
            case .lateNight:
                colors = [
                    UIColor(red: 0.03, green: 0.04, blue: 0.11, alpha: 1).cgColor,
                    UIColor(red: 0.07, green: 0.09, blue: 0.22, alpha: 1).cgColor,
                    UIColor(red: 0.15, green: 0.14, blue: 0.32, alpha: 1).cgColor,
                    UIColor(red: 0.32, green: 0.20, blue: 0.34, alpha: 1).cgColor
                ]
            }
            let locs: [CGFloat] = [0.0, 0.38, 0.72, 1.0]
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: locs) {
                ctx.drawLinearGradient(
                    grad,
                    start: CGPoint(x: size.width / 2, y: 0),
                    end: CGPoint(x: size.width / 2, y: size.height),
                    options: []
                )
            }

            // Soft painterly horizon cloud wisps
            let cloudTint = time.isDark
                ? UIColor(red: 0.42, green: 0.32, blue: 0.52, alpha: 0.22)
                : UIColor(red: 1.0, green: 0.88, blue: 0.78, alpha: 0.28)
            cloudTint.setFill()
            for i in 0..<6 {
                let cx = CGFloat(i) * (size.width / 5.5) - 20
                let cy = size.height * (0.48 + CGFloat(i % 2) * 0.08)
                ctx.fillEllipse(in: CGRect(x: cx, y: cy, width: 160, height: 28))
            }
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        return tex
    }

    private func makeChainLinkFenceTexture(width: CGFloat, height: CGFloat) -> SKTexture {
        let img = UIGraphicsImageRenderer(size: CGSize(width: width, height: height)).image { rctx in
            let ctx = rctx.cgContext
            // Diamond chain-link wire mesh
            ctx.setStrokeColor(UIColor(red: 0.74, green: 0.78, blue: 0.86, alpha: 0.24).cgColor)
            ctx.setLineWidth(1.0)
            let step: CGFloat = 14
            var x: CGFloat = -height
            while x < width + height {
                ctx.move(to: CGPoint(x: x, y: 0))
                ctx.addLine(to: CGPoint(x: x + height, y: height))
                ctx.move(to: CGPoint(x: x + height, y: 0))
                ctx.addLine(to: CGPoint(x: x, y: height))
                x += step
            }
            ctx.strokePath()

            // Top galvanized rail
            UIColor(red: 0.22, green: 0.24, blue: 0.32, alpha: 0.92).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: 4.5))
            UIColor(red: 0.78, green: 0.82, blue: 0.90, alpha: 0.45).setFill()
            ctx.fill(CGRect(x: 0, y: 1, width: width, height: 1.5))

            // Vertical posts
            for px in stride(from: CGFloat(24), to: width, by: 118) {
                UIColor(red: 0.20, green: 0.22, blue: 0.30, alpha: 0.94).setFill()
                ctx.fill(CGRect(x: px, y: 0, width: 5, height: height))
                UIColor(red: 0.76, green: 0.80, blue: 0.88, alpha: 0.35).setFill()
                ctx.fill(CGRect(x: px + 1, y: 0, width: 1.5, height: height))
            }
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        return tex
    }

    private func makeRooftopDeckTexture(width: CGFloat, deckHeight: CGFloat, parapetHeight: CGFloat) -> SKTexture {
        let totalH = deckHeight + parapetHeight
        let img = UIGraphicsImageRenderer(size: CGSize(width: width, height: totalH)).image { rctx in
            let ctx = rctx.cgContext
            // UIKit Y=0 is top (parapet top), Y=totalH is bottom (front of deck)

            // Concrete parapet wall
            let parapetColors = [
                UIColor(red: 0.38, green: 0.39, blue: 0.47, alpha: 1).cgColor,
                UIColor(red: 0.24, green: 0.25, blue: 0.33, alpha: 1).cgColor
            ] as CFArray
            let parapetLocs: [CGFloat] = [0.0, 1.0]
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: parapetColors, locations: parapetLocs) {
                ctx.drawLinearGradient(grad, start: .zero, end: CGPoint(x: 0, y: parapetHeight), options: [])
            }
            // Warm moonlight rim along top of parapet
            UIColor(red: 0.82, green: 0.78, blue: 0.88, alpha: 0.38).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: 2.5))
            // Ink seam between parapet & deck
            ink.setFill()
            ctx.fill(CGRect(x: 0, y: parapetHeight - 2, width: width, height: 2.5))

            // Walkable weathered concrete rooftop deck
            let deckColors = [
                UIColor(red: 0.24, green: 0.25, blue: 0.33, alpha: 1).cgColor,
                UIColor(red: 0.18, green: 0.19, blue: 0.26, alpha: 1).cgColor
            ] as CFArray
            let deckLocs: [CGFloat] = [0.0, 1.0]
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: deckColors, locations: deckLocs) {
                ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: parapetHeight), end: CGPoint(x: 0, y: totalH), options: [])
            }

            // Subtle expansion joints across concrete slabs
            ctx.setStrokeColor(UIColor.black.withAlphaComponent(0.24).cgColor)
            ctx.setLineWidth(1.5)
            for sx in stride(from: CGFloat(70), to: width, by: 96) {
                ctx.move(to: CGPoint(x: sx, y: parapetHeight))
                ctx.addLine(to: CGPoint(x: sx - 16, y: totalH))
            }
            ctx.strokePath()
        }
        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        return tex
    }
}
