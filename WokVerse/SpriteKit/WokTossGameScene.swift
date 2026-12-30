import SpriteKit
import UIKit

/// Fast, fiery, tactile 15-second 2D SpriteKit mini-game: Wok Toss Rush!
/// Ingredients launch out of the sizzling cast-iron wok; tap while they glow inside the Golden Flame Zone
/// to chain combos, unleash sizzling spark bursts & steam puffs, feel haptic punch, and multiply Night Market earnings.
final class WokTossGameScene: SKScene {

    var onFinish: ((Int, Int) -> Void)?
    var soundEnabled: Bool = true

    private var score: Int = 0
    private var combo: Int = 0
    private var maxCombo: Int = 0
    private var timeRemaining: TimeInterval = 15.0
    private var lastUpdateTime: TimeInterval = 0
    private var spawnAccumulator: TimeInterval = 0
    private var finished: Bool = false

    private let boardNode = SKNode()
    private let fxNode = SKNode()
    private let wokNode = SKNode()
    private let flameContainer = SKNode()
    private var comboAuraNode: SKShapeNode?
    private var zoneShapeNode: SKShapeNode?
    private var stoveGlowNode: SKSpriteNode?

    private let scoreLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let timerLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let comboLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let hintLabel = SKLabelNode(fontNamed: "AvenirNext-DemiBold")

    private var activeIngredients: [SKNode] = []
    private let ink = UIColor(red: 0.14, green: 0.11, blue: 0.13, alpha: 1)

    private lazy var softGlowTexture: SKTexture = Self.makeRadialTexture(
        inner: UIColor(red: 1.0, green: 0.72, blue: 0.24, alpha: 0.95),
        mid: UIColor(red: 1.0, green: 0.42, blue: 0.12, alpha: 0.40),
        outer: UIColor(red: 1.0, green: 0.25, blue: 0.05, alpha: 0.0),
        size: 128
    )

    private lazy var steamTexture: SKTexture = Self.makeRadialTexture(
        inner: UIColor(red: 1.0, green: 0.97, blue: 0.92, alpha: 0.46),
        mid: UIColor(red: 1.0, green: 0.95, blue: 0.88, alpha: 0.18),
        outer: UIColor.white.withAlphaComponent(0.0),
        size: 64
    )

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.10, green: 0.08, blue: 0.13, alpha: 1)
        scaleMode = .resizeFill
        setupBoard()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard size.width > 40, size.height > 40, !finished, score == 0, timeRemaining > 14.5 else { return }
        setupBoard()
    }

    private func setupBoard() {
        removeAllChildren()
        boardNode.removeAllChildren()
        fxNode.removeAllChildren()
        activeIngredients.removeAll()

        score = 0
        combo = 0
        maxCombo = 0
        timeRemaining = 15.0
        lastUpdateTime = 0
        spawnAccumulator = 0.25
        finished = false

        let w = max(320, size.width)
        let h = max(260, size.height)

        addChild(boardNode)
        boardNode.addChild(fxNode)
        fxNode.zPosition = 40

        // 1. Atmospheric Night Market Backdrop (blurred/dimmed painted market + warm ember vignette)
        if let bgImg = UIImage(named: "scene_market") {
            let tex = SKTexture(image: bgImg)
            tex.filteringMode = .linear
            let aspect: CGFloat = 1344.0 / 756.0
            let bgW = max(w, h * aspect)
            let bgH = bgW / aspect
            let bgSprite = SKSpriteNode(texture: tex, size: CGSize(width: bgW, height: bgH))
            bgSprite.position = CGPoint(x: w / 2, y: h / 2)
            bgSprite.alpha = 0.34
            bgSprite.zPosition = 0
            boardNode.addChild(bgSprite)
        }

        let darkWash = SKSpriteNode(
            color: UIColor(red: 0.09, green: 0.07, blue: 0.12, alpha: 0.62),
            size: CGSize(width: w + 40, height: h + 40)
        )
        darkWash.position = CGPoint(x: w / 2, y: h / 2)
        darkWash.zPosition = 2
        boardNode.addChild(darkWash)

        // Warm ambient stove ember glow radiating up from the bottom
        let stoveGlow = SKSpriteNode(texture: softGlowTexture, size: CGSize(width: w * 0.92, height: h * 0.72))
        stoveGlow.position = CGPoint(x: w / 2, y: h * 0.14)
        stoveGlow.blendMode = .add
        stoveGlow.alpha = 0.42
        stoveGlow.zPosition = 4
        boardNode.addChild(stoveGlow)
        stoveGlowNode = stoveGlow

        stoveGlow.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.56, duration: 0.45),
            SKAction.fadeAlpha(to: 0.36, duration: 0.50)
        ])))

        // 2. Golden Flame Catch Band + Fiery Combo Aura
        let zoneY = h * 0.50
        let zoneH: CGFloat = 72
        let zoneRect = CGRect(x: 22, y: zoneY - zoneH / 2, width: w - 44, height: zoneH)

        // Outer combo flame aura (ignites at combo >= 3)
        let aura = SKShapeNode(rect: zoneRect.insetBy(dx: -5, dy: -5), cornerRadius: 20)
        aura.fillColor = UIColor(red: 1.0, green: 0.46, blue: 0.10, alpha: 0.14)
        aura.strokeColor = UIColor(red: 1.0, green: 0.56, blue: 0.14, alpha: 0.0)
        aura.lineWidth = 6.0
        aura.glowWidth = 8.0
        aura.zPosition = 8
        boardNode.addChild(aura)
        comboAuraNode = aura

        let zone = SKShapeNode(rect: zoneRect, cornerRadius: 16)
        zone.fillColor = UIColor(red: 1.0, green: 0.62, blue: 0.18, alpha: 0.16)
        zone.strokeColor = UIColor(red: 1.0, green: 0.80, blue: 0.30, alpha: 0.92)
        zone.lineWidth = 2.8
        zone.zPosition = 10
        boardNode.addChild(zone)
        zoneShapeNode = zone

        // Subtle center target sweet-spot line inside the Golden Zone
        let centerLine = SKSpriteNode(
            color: UIColor(red: 1.0, green: 0.90, blue: 0.56, alpha: 0.28),
            size: CGSize(width: w - 72, height: 1.5)
        )
        centerLine.position = CGPoint(x: w / 2, y: zoneY)
        centerLine.zPosition = 11
        boardNode.addChild(centerLine)

        hintLabel.text = L10n.tr("minigame.tapZone")
        hintLabel.fontSize = 12.5
        hintLabel.fontColor = UIColor(red: 1.0, green: 0.90, blue: 0.64, alpha: 0.96)
        hintLabel.position = CGPoint(x: w / 2, y: zoneY + zoneH / 2 + 12)
        hintLabel.zPosition = 14
        boardNode.addChild(hintLabel)

        // 3. Animated Flickering Stove Flames underneath Wok
        flameContainer.removeAllChildren()
        flameContainer.position = CGPoint(x: w / 2, y: h * 0.12)
        flameContainer.zPosition = 16
        buildStoveFlames()
        boardNode.addChild(flameContainer)

        // 4. Cast-Iron Wok with metallic rim highlight & riveted wooden handle
        wokNode.removeAllChildren()
        wokNode.position = CGPoint(x: w / 2, y: h * 0.21)
        wokNode.zPosition = 20

        let bowlPath = CGMutablePath()
        bowlPath.addArc(center: .zero, radius: 68, startAngle: .pi, endAngle: 0, clockwise: false)
        bowlPath.closeSubpath()
        let bowl = SKShapeNode(path: bowlPath)
        bowl.fillColor = UIColor(red: 0.17, green: 0.19, blue: 0.24, alpha: 1)
        bowl.strokeColor = ink
        bowl.lineWidth = 3.0
        wokNode.addChild(bowl)

        // Warm metallic sheen rim across top of wok
        let rim = SKShapeNode(rect: CGRect(x: -70, y: -3, width: 140, height: 7), cornerRadius: 3.5)
        rim.fillColor = UIColor(red: 0.34, green: 0.36, blue: 0.42, alpha: 1)
        rim.strokeColor = ink
        rim.lineWidth = 2.0
        wokNode.addChild(rim)

        let shine = SKShapeNode(rect: CGRect(x: -44, y: -22, width: 32, height: 5), cornerRadius: 2.5)
        shine.fillColor = UIColor(red: 1.0, green: 0.88, blue: 0.66, alpha: 0.22)
        shine.strokeColor = .clear
        wokNode.addChild(shine)

        // Wooden handle with brass rivets
        let handle = SKShapeNode(rect: CGRect(x: 64, y: -5.5, width: 54, height: 11), cornerRadius: 4.5)
        handle.fillColor = UIColor(red: 0.58, green: 0.35, blue: 0.18, alpha: 1)
        handle.strokeColor = ink
        handle.lineWidth = 2.2
        wokNode.addChild(handle)

        for rx in [76.0, 88.0] as [CGFloat] {
            let rivet = SKShapeNode(circleOfRadius: 2.2)
            rivet.fillColor = UIColor(red: 0.94, green: 0.78, blue: 0.44, alpha: 1)
            rivet.strokeColor = .clear
            rivet.position = CGPoint(x: rx, y: 0)
            wokNode.addChild(rivet)
        }
        boardNode.addChild(wokNode)

        // 5. Crisp Top HUD Bar inside Mini-Game
        let hudPill = SKShapeNode(rect: CGRect(x: 14, y: h - 50, width: w - 28, height: 36), cornerRadius: 12)
        hudPill.fillColor = UIColor(red: 0.10, green: 0.08, blue: 0.14, alpha: 0.72)
        hudPill.strokeColor = UIColor(red: 1.0, green: 0.78, blue: 0.38, alpha: 0.28)
        hudPill.lineWidth = 1.2
        hudPill.zPosition = 50
        addChild(hudPill)

        scoreLabel.text = "🔥 0"
        scoreLabel.fontSize = 18
        scoreLabel.fontColor = .white
        scoreLabel.horizontalAlignmentMode = .left
        scoreLabel.verticalAlignmentMode = .center
        scoreLabel.position = CGPoint(x: 26, y: h - 32)
        scoreLabel.zPosition = 52
        addChild(scoreLabel)

        timerLabel.text = "15.0s"
        timerLabel.fontSize = 17
        timerLabel.fontColor = UIColor(red: 1.0, green: 0.85, blue: 0.38, alpha: 1)
        timerLabel.horizontalAlignmentMode = .right
        timerLabel.verticalAlignmentMode = .center
        timerLabel.position = CGPoint(x: w - 26, y: h - 32)
        timerLabel.zPosition = 52
        addChild(timerLabel)

        comboLabel.text = ""
        comboLabel.fontSize = 15.5
        comboLabel.fontColor = UIColor(red: 1.0, green: 0.84, blue: 0.32, alpha: 1)
        comboLabel.verticalAlignmentMode = .center
        comboLabel.position = CGPoint(x: w / 2, y: h - 32)
        comboLabel.zPosition = 52
        addChild(comboLabel)
    }

    private func buildStoveFlames() {
        // Blue gas burner base
        let gasRing = SKShapeNode(ellipseOf: CGSize(width: 104, height: 14))
        gasRing.fillColor = UIColor(red: 0.24, green: 0.56, blue: 1.0, alpha: 0.65)
        gasRing.strokeColor = .clear
        gasRing.position = CGPoint(x: 0, y: -6)
        flameContainer.addChild(gasRing)

        // Multi-tongue flickering outer orange & inner gold flames
        let offsets: [CGFloat] = [-36, -18, 0, 18, 36]
        for (idx, ox) in offsets.enumerated() {
            let outerH: CGFloat = idx == 2 ? 34 : (abs(idx - 2) == 1 ? 28 : 22)
            let outer = SKShapeNode(ellipseOf: CGSize(width: 24, height: outerH))
            outer.fillColor = UIColor(red: 1.0, green: 0.44, blue: 0.12, alpha: 0.82)
            outer.strokeColor = .clear
            outer.blendMode = .add
            outer.position = CGPoint(x: ox, y: outerH * 0.25)
            flameContainer.addChild(outer)

            let inner = SKShapeNode(ellipseOf: CGSize(width: 12, height: outerH * 0.65))
            inner.fillColor = UIColor(red: 1.0, green: 0.88, blue: 0.34, alpha: 0.92)
            inner.strokeColor = .clear
            inner.blendMode = .add
            inner.position = CGPoint(x: ox, y: outerH * 0.18)
            flameContainer.addChild(inner)

            let speed = 0.09 + Double(idx % 3) * 0.03
            let flicker = SKAction.repeatForever(SKAction.sequence([
                SKAction.group([
                    SKAction.scaleY(to: 1.24, duration: speed),
                    SKAction.scaleX(to: 0.90, duration: speed)
                ]),
                SKAction.group([
                    SKAction.scaleY(to: 0.86, duration: speed * 1.1),
                    SKAction.scaleX(to: 1.08, duration: speed * 1.1)
                ])
            ]))
            outer.run(flicker)
            inner.run(flicker)
        }
    }

    override func update(_ currentTime: TimeInterval) {
        guard !finished else { return }
        if lastUpdateTime == 0 {
            lastUpdateTime = currentTime
            return
        }
        let dt = min(0.05, currentTime - lastUpdateTime)
        lastUpdateTime = currentTime

        timeRemaining = max(0, timeRemaining - dt)
        timerLabel.text = String(format: "%.1fs", timeRemaining)
        if timeRemaining <= 3.5 {
            timerLabel.fontColor = UIColor(red: 1.0, green: 0.38, blue: 0.32, alpha: 1)
        }

        spawnAccumulator -= dt
        if spawnAccumulator <= 0 && timeRemaining > 0.55 {
            spawnIngredient()
            spawnAccumulator = Double.random(in: 0.50...0.88)
        }

        // Update flying ingredients & highlight when inside Golden Flame Zone
        let zoneY = size.height * 0.50
        let hitBand: CGFloat = 54
        let gravity: CGFloat = -545
        var survivors: [SKNode] = []

        for item in activeIngredients {
            guard var vy = item.userData?["vy"] as? CGFloat,
                  let vx = item.userData?["vx"] as? CGFloat else { continue }
            vy += gravity * CGFloat(dt)
            item.userData?["vy"] = vy
            item.position.x += vx * CGFloat(dt)
            item.position.y += vy * CGFloat(dt)
            item.zRotation += 3.0 * CGFloat(dt)

            // Glow ring activates inside the golden catch zone for tactile clarity
            if let ring = item.childNode(withName: "sweetRing") as? SKShapeNode {
                let inZone = abs(item.position.y - zoneY) <= hitBand
                ring.alpha = inZone ? 0.95 : 0.0
                if inZone {
                    item.setScale(1.12)
                } else {
                    item.setScale(1.0)
                }
            }

            if item.position.y < -30 {
                item.removeFromParent()
                combo = 0
                updateComboVisuals()
            } else {
                survivors.append(item)
            }
        }
        activeIngredients = survivors

        if timeRemaining <= 0 {
            finished = true
            let finalScore = score
            let finalCombo = maxCombo
            run(SKAction.sequence([
                SKAction.wait(forDuration: 0.45),
                SKAction.run { [weak self] in
                    self?.onFinish?(finalScore, finalCombo)
                }
            ]))
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !finished else { return }

        // Juicy Wok Flip Arc!
        wokNode.removeAllActions()
        let baseY = size.height * 0.21
        wokNode.position.y = baseY
        wokNode.zRotation = 0
        wokNode.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveTo(y: baseY + 20, duration: 0.075),
                SKAction.rotate(toAngle: 0.18, duration: 0.075)
            ]),
            SKAction.group([
                SKAction.moveTo(y: baseY, duration: 0.13),
                SKAction.rotate(toAngle: 0.0, duration: 0.13)
            ])
        ]))

        // Always puff subtle steam from wok flip
        spawnSteamPuffs(at: CGPoint(x: wokNode.position.x, y: baseY + 14), count: 2)

        let zoneY = size.height * 0.50
        let hitBand: CGFloat = 54
        var hitAny = false
        var bestHitPos = CGPoint(x: size.width / 2, y: zoneY)
        var wasStarHit = false

        var remaining: [SKNode] = []
        for item in activeIngredients {
            let dist = abs(item.position.y - zoneY)
            if dist <= hitBand {
                hitAny = true
                bestHitPos = item.position
                let points = (item.userData?["points"] as? Int) ?? 1
                if points >= 3 { wasStarHit = true }
                let isPerfect = dist <= 22

                combo += 1
                maxCombo = max(maxCombo, combo)
                let bonus = (combo >= 4 ? 1 : 0) + (isPerfect ? 1 : 0)
                let gained = points + bonus
                score += gained

                let estCash = gained * 9
                let labelText: String
                if combo >= 5 {
                    labelText = "PERFECT x\(combo)! +$\(estCash) 🔥"
                } else if isPerfect && combo >= 2 {
                    labelText = "PERFECT x\(combo)! 🔥"
                } else {
                    labelText = "+$\(estCash)"
                }

                spawnJuicyPopup(at: item.position, text: labelText, big: isPerfect || combo >= 3)
                spawnGoldenSparks(at: item.position, count: combo >= 3 ? 16 : 10)
                spawnSteamPuffs(at: item.position, count: 4)
                item.removeFromParent()
            } else {
                remaining.append(item)
            }
        }
        activeIngredients = remaining

        if hitAny {
            scoreLabel.text = "🔥 \(score)"
            scoreLabel.run(SKAction.sequence([
                SKAction.scale(to: 1.20, duration: 0.06),
                SKAction.scale(to: 1.0, duration: 0.10)
            ]))
            flashGoldenZone()
            triggerScreenShake(intensity: min(7.5, 3.0 + CGFloat(combo) * 0.65))
            triggerHapticPunch(heavy: combo >= 3 || wasStarHit)
            updateComboVisuals()
            SoundEffectsService.shared.playSizzle(enabled: soundEnabled)

            // Bonus rising fire burst at wok mouth
            spawnGoldenSparks(at: CGPoint(x: bestHitPos.x, y: baseY + 12), count: 5)
        } else {
            combo = 0
            updateComboVisuals()
            SoundEffectsService.shared.playTap(enabled: soundEnabled)
        }
    }

    private func updateComboVisuals() {
        if combo >= 2 {
            comboLabel.text = combo >= 5 ? "🔥 ON FIRE x\(combo)!" : "COMBO x\(combo)!"
            comboLabel.fontColor = combo >= 5
                ? UIColor(red: 1.0, green: 0.48, blue: 0.20, alpha: 1)
                : UIColor(red: 0.56, green: 0.98, blue: 0.66, alpha: 1)
            comboLabel.removeAllActions()
            comboLabel.run(SKAction.sequence([
                SKAction.scale(to: 1.24, duration: 0.07),
                SKAction.scale(to: 1.0, duration: 0.11)
            ]))
        } else {
            comboLabel.text = ""
        }

        // Scale burner flame height with combo heat!
        let flameScale: CGFloat = 1.0 + min(0.55, CGFloat(combo) * 0.09)
        flameContainer.run(SKAction.scale(to: flameScale, duration: 0.16))

        // Fiery combo aura around catch zone when combo >= 3
        if let aura = comboAuraNode {
            if combo >= 3 {
                let targetAlpha: CGFloat = combo >= 5 ? 0.92 : 0.62
                aura.strokeColor = combo >= 5
                    ? UIColor(red: 1.0, green: 0.36, blue: 0.12, alpha: targetAlpha)
                    : UIColor(red: 1.0, green: 0.70, blue: 0.18, alpha: targetAlpha)
                aura.fillColor = UIColor(red: 1.0, green: 0.48, blue: 0.12, alpha: combo >= 5 ? 0.24 : 0.14)
            } else {
                aura.strokeColor = .clear
                aura.fillColor = .clear
            }
        }
    }

    private func flashGoldenZone() {
        guard let zone = zoneShapeNode else { return }
        zone.removeAllActions()
        zone.fillColor = UIColor(red: 1.0, green: 0.84, blue: 0.34, alpha: 0.42)
        zone.run(SKAction.sequence([
            SKAction.wait(forDuration: 0.07),
            SKAction.run { [weak zone] in
                zone?.fillColor = UIColor(red: 1.0, green: 0.62, blue: 0.18, alpha: 0.16)
            }
        ]))
    }

    private func triggerScreenShake(intensity: CGFloat) {
        boardNode.removeAction(forKey: "shake")
        boardNode.position = .zero
        let shake = SKAction.sequence([
            SKAction.moveTo(x: intensity, duration: 0.028),
            SKAction.moveTo(x: -intensity * 0.8, duration: 0.028),
            SKAction.moveTo(y: intensity * 0.5, duration: 0.024),
            SKAction.moveTo(x: intensity * 0.4, duration: 0.024),
            SKAction.move(to: .zero, duration: 0.03)
        ])
        boardNode.run(shake, withKey: "shake")
    }

    private func triggerHapticPunch(heavy: Bool) {
        DispatchQueue.main.async {
            let gen = UIImpactFeedbackGenerator(style: heavy ? .heavy : .medium)
            gen.prepare()
            gen.impactOccurred()
        }
    }

    private func spawnIngredient() {
        let icons = [("🥚", 1), ("🍤", 2), ("🥬", 1), ("🌶️", 2), ("⭐", 3)]
        let pick = icons.randomElement() ?? ("🥚", 1)

        let node = SKNode()
        node.zPosition = 26

        // Golden sweet-spot ring (lights up inside the catch zone)
        let ring = SKShapeNode(circleOfRadius: 25)
        ring.name = "sweetRing"
        ring.fillColor = .clear
        ring.strokeColor = UIColor(red: 1.0, green: 0.86, blue: 0.30, alpha: 1)
        ring.lineWidth = 3.0
        ring.glowWidth = 4.0
        ring.alpha = 0.0
        node.addChild(ring)

        let bg = SKShapeNode(circleOfRadius: 20)
        bg.fillColor = pick.1 == 3
            ? UIColor(red: 1.0, green: 0.82, blue: 0.24, alpha: 0.98)
            : UIColor(red: 0.99, green: 0.95, blue: 0.87, alpha: 0.98)
        bg.strokeColor = ink
        bg.lineWidth = 2.4
        node.addChild(bg)

        let emoji = SKLabelNode(text: pick.0)
        emoji.fontSize = 22
        emoji.verticalAlignmentMode = .center
        node.addChild(emoji)

        let startX = size.width / 2 + CGFloat.random(in: -38...38)
        node.position = CGPoint(x: startX, y: size.height * 0.23)
        node.userData = [
            "vx": CGFloat.random(in: -46...46),
            "vy": CGFloat.random(in: 382...442),
            "points": pick.1
        ]
        boardNode.addChild(node)
        activeIngredients.append(node)
    }

    private func spawnGoldenSparks(at pos: CGPoint, count: Int) {
        let colors: [UIColor] = [
            UIColor(red: 1.0, green: 0.92, blue: 0.44, alpha: 1),
            UIColor(red: 1.0, green: 0.62, blue: 0.18, alpha: 1),
            UIColor(red: 1.0, green: 0.38, blue: 0.14, alpha: 1)
        ]
        for _ in 0..<count {
            let spark = SKShapeNode(circleOfRadius: CGFloat.random(in: 2.0...4.2))
            spark.fillColor = colors.randomElement() ?? colors[0]
            spark.strokeColor = .clear
            spark.blendMode = .add
            spark.position = pos
            fxNode.addChild(spark)

            let angle = CGFloat.random(in: 0...(2 * .pi))
            let dist = CGFloat.random(in: 24...68)
            let dx = cos(angle) * dist
            let dy = sin(angle) * dist + 14
            let dur = TimeInterval.random(in: 0.26...0.48)

            spark.run(SKAction.sequence([
                SKAction.group([
                    SKAction.moveBy(x: dx, y: dy, duration: dur),
                    SKAction.scale(to: 0.15, duration: dur),
                    SKAction.fadeOut(withDuration: dur)
                ]),
                SKAction.removeFromParent()
            ]))
        }
    }

    private func spawnSteamPuffs(at pos: CGPoint, count: Int) {
        for _ in 0..<count {
            let sz = CGFloat.random(in: 22...36)
            let puff = SKSpriteNode(texture: steamTexture, size: CGSize(width: sz, height: sz))
            puff.position = CGPoint(x: pos.x + CGFloat.random(in: -14...14), y: pos.y + CGFloat.random(in: -4...8))
            puff.alpha = 0.72
            fxNode.addChild(puff)

            let dur = TimeInterval.random(in: 0.48...0.78)
            puff.run(SKAction.sequence([
                SKAction.group([
                    SKAction.moveBy(x: CGFloat.random(in: -16...16), y: CGFloat.random(in: 42...74), duration: dur),
                    SKAction.scale(to: 1.75, duration: dur),
                    SKAction.fadeOut(withDuration: dur)
                ]),
                SKAction.removeFromParent()
            ]))
        }
    }

    private func spawnJuicyPopup(at pos: CGPoint, text: String, big: Bool) {
        let lbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        lbl.text = text
        lbl.fontSize = big ? 18 : 15
        lbl.fontColor = big
            ? UIColor(red: 1.0, green: 0.90, blue: 0.34, alpha: 1)
            : UIColor(red: 1.0, green: 0.96, blue: 0.80, alpha: 1)
        lbl.position = pos
        lbl.setScale(0.5)
        lbl.zPosition = 60

        let shadow = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        shadow.text = text
        shadow.fontSize = lbl.fontSize
        shadow.fontColor = ink
        shadow.position = CGPoint(x: 1.5, y: -1.5)
        shadow.zPosition = -1
        lbl.addChild(shadow)

        fxNode.addChild(lbl)
        lbl.run(SKAction.sequence([
            SKAction.scale(to: 1.18, duration: 0.09),
            SKAction.scale(to: 1.0, duration: 0.07),
            SKAction.group([
                SKAction.moveBy(x: 0, y: 46, duration: 0.52),
                SKAction.fadeOut(withDuration: 0.52)
            ]),
            SKAction.removeFromParent()
        ]))
    }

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
}
