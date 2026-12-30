import SpriteKit
import UIKit

/// Fast, tactile 15-second 2D SpriteKit mini-game: Wok Toss Rush!
/// Ingredients launch out of the sizzling cast-iron wok; tap while they glow inside the Golden Flame Zone
/// to chain combos, pop fire sparks, and multiply your Night Market earnings.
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

    private let wokNode = SKNode()
    private let scoreLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let timerLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let comboLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let hintLabel = SKLabelNode(fontNamed: "AvenirNext-DemiBold")

    private var activeIngredients: [SKNode] = []
    private let ink = UIColor(red: 0.11, green: 0.11, blue: 0.14, alpha: 1)

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.11, green: 0.10, blue: 0.17, alpha: 1)
        scaleMode = .resizeFill
        setupBoard()
    }

    private func setupBoard() {
        removeAllChildren()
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

        // Golden Flame Catch Band
        let zoneY = h * 0.48
        let zoneH: CGFloat = 68
        let zoneRect = CGRect(x: 24, y: zoneY - zoneH / 2, width: w - 48, height: zoneH)
        let zone = SKShapeNode(rect: zoneRect, cornerRadius: 16)
        zone.fillColor = UIColor(red: 1.0, green: 0.62, blue: 0.18, alpha: 0.18)
        zone.strokeColor = UIColor(red: 1.0, green: 0.78, blue: 0.28, alpha: 0.92)
        zone.lineWidth = 3.0
        addChild(zone)

        hintLabel.text = L10n.tr("minigame.tapZone")
        hintLabel.fontSize = 12.5
        hintLabel.fontColor = UIColor(red: 1.0, green: 0.88, blue: 0.56, alpha: 0.95)
        hintLabel.position = CGPoint(x: w / 2, y: zoneY + zoneH / 2 + 12)
        addChild(hintLabel)

        // Cast-Iron Wok at bottom
        wokNode.removeAllChildren()
        wokNode.position = CGPoint(x: w / 2, y: h * 0.18)
        let bowlPath = CGMutablePath()
        bowlPath.addArc(center: .zero, radius: 66, startAngle: .pi, endAngle: 0, clockwise: false)
        bowlPath.closeSubpath()
        let bowl = SKShapeNode(path: bowlPath)
        bowl.fillColor = UIColor(red: 0.20, green: 0.22, blue: 0.27, alpha: 1)
        bowl.strokeColor = ink
        bowl.lineWidth = 3.2
        wokNode.addChild(bowl)

        let handle = SKShapeNode(rect: CGRect(x: 62, y: -5, width: 52, height: 10), cornerRadius: 4)
        handle.fillColor = UIColor(red: 0.55, green: 0.34, blue: 0.18, alpha: 1)
        handle.strokeColor = ink
        handle.lineWidth = 2.4
        wokNode.addChild(handle)

        // Burner flame underneath
        let burner = SKShapeNode(ellipseOf: CGSize(width: 96, height: 18))
        burner.fillColor = UIColor(red: 1.0, green: 0.50, blue: 0.16, alpha: 0.72)
        burner.strokeColor = .clear
        burner.position = CGPoint(x: 0, y: -70)
        wokNode.addChild(burner)
        addChild(wokNode)

        // HUD Labels
        scoreLabel.text = "🔥 0"
        scoreLabel.fontSize = 20
        scoreLabel.fontColor = .white
        scoreLabel.horizontalAlignmentMode = .left
        scoreLabel.position = CGPoint(x: 20, y: h - 34)
        addChild(scoreLabel)

        timerLabel.text = "15.0s"
        timerLabel.fontSize = 18
        timerLabel.fontColor = UIColor(red: 1.0, green: 0.85, blue: 0.38, alpha: 1)
        timerLabel.horizontalAlignmentMode = .right
        timerLabel.position = CGPoint(x: w - 20, y: h - 34)
        addChild(timerLabel)

        comboLabel.text = ""
        comboLabel.fontSize = 16
        comboLabel.fontColor = UIColor(red: 0.48, green: 0.96, blue: 0.62, alpha: 1)
        comboLabel.position = CGPoint(x: w / 2, y: h - 34)
        addChild(comboLabel)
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

        spawnAccumulator -= dt
        if spawnAccumulator <= 0 && timeRemaining > 0.6 {
            spawnIngredient()
            spawnAccumulator = Double.random(in: 0.55...0.95)
        }

        // Update flying ingredients
        let gravity: CGFloat = -540
        var survivors: [SKNode] = []
        for item in activeIngredients {
            guard var vy = item.userData?["vy"] as? CGFloat,
                  let vx = item.userData?["vx"] as? CGFloat else { continue }
            vy += gravity * CGFloat(dt)
            item.userData?["vy"] = vy
            item.position.x += vx * CGFloat(dt)
            item.position.y += vy * CGFloat(dt)
            item.zRotation += 3.2 * CGFloat(dt)

            if item.position.y < -30 {
                item.removeFromParent()
                combo = 0
                comboLabel.text = ""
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

        // Animate wok flip!
        wokNode.removeAllActions()
        wokNode.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: 18, duration: 0.08),
                SKAction.rotate(toAngle: 0.16, duration: 0.08)
            ]),
            SKAction.group([
                SKAction.moveBy(x: 0, y: -18, duration: 0.12),
                SKAction.rotate(toAngle: 0.0, duration: 0.12)
            ])
        ]))

        let zoneY = size.height * 0.48
        let hitBand: CGFloat = 52
        var hitAny = false

        var remaining: [SKNode] = []
        for item in activeIngredients {
            if abs(item.position.y - zoneY) <= hitBand {
                hitAny = true
                let points = (item.userData?["points"] as? Int) ?? 1
                combo += 1
                maxCombo = max(maxCombo, combo)
                score += points + (combo >= 4 ? 1 : 0)
                spawnSpark(at: item.position, text: combo >= 3 ? "+\(points) 🔥" : "+\(points)")
                item.removeFromParent()
            } else {
                remaining.append(item)
            }
        }
        activeIngredients = remaining

        if hitAny {
            scoreLabel.text = "🔥 \(score)"
            comboLabel.text = combo >= 2 ? "COMBO x\(combo)!" : ""
            SoundEffectsService.shared.playSizzle(enabled: soundEnabled)
        } else {
            combo = 0
            comboLabel.text = ""
            SoundEffectsService.shared.playTap(enabled: soundEnabled)
        }
    }

    private func spawnIngredient() {
        let icons = [("🥚", 1), ("🍤", 2), ("🥬", 1), ("🌶️", 2), ("⭐", 3)]
        let pick = icons.randomElement() ?? ("🥚", 1)

        let node = SKNode()
        let bg = SKShapeNode(circleOfRadius: 20)
        bg.fillColor = pick.1 == 3
            ? UIColor(red: 1.0, green: 0.82, blue: 0.24, alpha: 0.96)
            : UIColor(red: 0.99, green: 0.95, blue: 0.86, alpha: 0.96)
        bg.strokeColor = ink
        bg.lineWidth = 2.4
        node.addChild(bg)

        let emoji = SKLabelNode(text: pick.0)
        emoji.fontSize = 22
        emoji.verticalAlignmentMode = .center
        node.addChild(emoji)

        let startX = size.width / 2 + CGFloat.random(in: -34...34)
        node.position = CGPoint(x: startX, y: size.height * 0.22)
        node.userData = [
            "vx": CGFloat.random(in: -48...48),
            "vy": CGFloat.random(in: 375...435),
            "points": pick.1
        ]
        addChild(node)
        activeIngredients.append(node)
    }

    private func spawnSpark(at pos: CGPoint, text: String) {
        let lbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        lbl.text = text
        lbl.fontSize = 16
        lbl.fontColor = UIColor(red: 1.0, green: 0.88, blue: 0.34, alpha: 1)
        lbl.position = pos
        addChild(lbl)
        lbl.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: 36, duration: 0.45),
                SKAction.fadeOut(withDuration: 0.45)
            ]),
            SKAction.removeFromParent()
        ]))
    }
}
