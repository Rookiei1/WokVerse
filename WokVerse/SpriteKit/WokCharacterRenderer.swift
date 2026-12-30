import UIKit
import SpriteKit

/// Original hand-inked procedural character renderer inspired by classic minimalist 2D internet-comic aesthetics.
/// All linework and color geometry are 100% original CoreGraphics paths rendered natively at Retina scale.
enum WokCharacterRenderer {
    private static var textureCache: [String: SKTexture] = [:]
    private static var portraitCache: [String: UIImage] = [:]

    private static let inkColor = UIColor(red: 0.11, green: 0.11, blue: 0.14, alpha: 1.0)
    private static let paperSkin = UIColor(red: 0.97, green: 0.95, blue: 0.91, alpha: 1.0)
    private static let softShade = UIColor(red: 0.87, green: 0.84, blue: 0.79, alpha: 1.0)

    // MARK: - Public SpriteKit Texture Builders

    static func playerTexture(outfit: OutfitID, face: WokMoodFace, walkPhase: Int) -> SKTexture {
        let key = "player_\(outfit.rawValue)_\(face.rawValue)_\(walkPhase)"
        if let cached = textureCache[key] { return cached }
        let image = renderPlayerSprite(outfit: outfit, face: face, walkPhase: walkPhase, size: CGSize(width: 112, height: 152))
        let tex = SKTexture(image: image)
        tex.filteringMode = .linear
        textureCache[key] = tex
        return tex
    }

    static func npcTexture(id: NPCID, walkPhase: Int = 0) -> SKTexture {
        let key = "npc_\(id.rawValue)_\(walkPhase)"
        if let cached = textureCache[key] { return cached }
        let size = id == .mochi ? CGSize(width: 88, height: 74) : CGSize(width: 112, height: 152)
        let image = renderNPCSprite(id: id, walkPhase: walkPhase, size: size)
        let tex = SKTexture(image: image)
        tex.filteringMode = .linear
        textureCache[key] = tex
        return tex
    }

    // MARK: - Public SwiftUI Portrait Builders

    static func playerPortrait(outfit: OutfitID, face: WokMoodFace) -> UIImage {
        let key = "portrait_player_\(outfit.rawValue)_\(face.rawValue)"
        if let cached = portraitCache[key] { return cached }
        let img = renderPortrait(size: CGSize(width: 120, height: 120)) { ctx, rect in
            drawPortraitBackdrop(ctx: ctx, rect: rect, accent: outfitColor(outfit))
            ctx.saveGState()
            ctx.translateBy(x: 6, y: 12)
            ctx.scaleBy(x: 1.05, y: 1.05)
            drawHeadAndAccessory(ctx: ctx, outfit: outfit, face: face, isPlayer: true, npcID: nil)
            ctx.restoreGState()
        }
        portraitCache[key] = img
        return img
    }

    static func npcPortrait(id: NPCID) -> UIImage {
        let key = "portrait_npc_\(id.rawValue)"
        if let cached = portraitCache[key] { return cached }
        let img = renderPortrait(size: CGSize(width: 120, height: 120)) { ctx, rect in
            drawPortraitBackdrop(ctx: ctx, rect: rect, accent: npcAccentColor(id))
            if id == .mochi {
                ctx.saveGState()
                ctx.translateBy(x: 16, y: 24)
                drawMochiCat(ctx: ctx, walkPhase: 0)
                ctx.restoreGState()
            } else {
                ctx.saveGState()
                ctx.translateBy(x: 6, y: 12)
                ctx.scaleBy(x: 1.05, y: 1.05)
                drawHeadAndAccessory(ctx: ctx, outfit: .classicHoodie, face: npcDefaultFace(id), isPlayer: false, npcID: id)
                ctx.restoreGState()
            }
        }
        portraitCache[key] = img
        return img
    }

    // MARK: - Full-Body Sprite Rendering

    private static func renderPlayerSprite(outfit: OutfitID, face: WokMoodFace, walkPhase: Int, size: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 2.0
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { rendererCtx in
            let ctx = rendererCtx.cgContext
            let bobY: CGFloat = (walkPhase == 1 || walkPhase == 2) ? -2.5 : 0

            // Ground shadow
            ctx.setFillColor(UIColor.black.withAlphaComponent(0.18).cgColor)
            ctx.fillEllipse(in: CGRect(x: 28, y: 138, width: 56, height: 11))

            ctx.saveGState()
            ctx.translateBy(x: 0, y: bobY)

            // Legs
            drawLegs(ctx: ctx, walkPhase: walkPhase, pantsColor: pantsColor(for: outfit))

            // Torso + Outfit
            drawTorso(ctx: ctx, torsoColor: outfitColor(outfit), outfit: outfit, npcID: nil, walkPhase: walkPhase)

            // Head + Facial Expression + Hat/Accessories
            drawHeadAndAccessory(ctx: ctx, outfit: outfit, face: face, isPlayer: true, npcID: nil)

            ctx.restoreGState()
        }
    }

    private static func renderNPCSprite(id: NPCID, walkPhase: Int, size: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 2.0
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { rendererCtx in
            let ctx = rendererCtx.cgContext
            if id == .mochi {
                ctx.setFillColor(UIColor.black.withAlphaComponent(0.18).cgColor)
                ctx.fillEllipse(in: CGRect(x: 14, y: 61, width: 58, height: 10))
                drawMochiCat(ctx: ctx, walkPhase: walkPhase)
                return
            }

            let bobY: CGFloat = (walkPhase == 1 || walkPhase == 2) ? -2.0 : 0
            ctx.setFillColor(UIColor.black.withAlphaComponent(0.18).cgColor)
            ctx.fillEllipse(in: CGRect(x: 28, y: 138, width: 56, height: 11))

            ctx.saveGState()
            ctx.translateBy(x: 0, y: bobY)
            drawLegs(ctx: ctx, walkPhase: walkPhase, pantsColor: UIColor(red: 0.22, green: 0.24, blue: 0.30, alpha: 1.0))
            drawTorso(ctx: ctx, torsoColor: npcAccentColor(id), outfit: nil, npcID: id, walkPhase: walkPhase)
            drawHeadAndAccessory(ctx: ctx, outfit: .classicHoodie, face: npcDefaultFace(id), isPlayer: false, npcID: id)
            ctx.restoreGState()
        }
    }

    // MARK: - Body Parts

    private static func drawLegs(ctx: CGContext, walkPhase: Int, pantsColor: UIColor) {
        let leftSwing: CGFloat = walkPhase == 1 ? -7 : (walkPhase == 2 ? 7 : 0)
        let rightSwing: CGFloat = -leftSwing

        ctx.setLineWidth(3.2)
        ctx.setLineCap(.round)
        ctx.setStrokeColor(inkColor.cgColor)

        // Left leg
        let leftLeg = UIBezierPath(roundedRect: CGRect(x: 41 + leftSwing * 0.4, y: 106, width: 12, height: 30), cornerRadius: 5)
        pantsColor.setFill()
        leftLeg.fill()
        inkColor.setStroke()
        leftLeg.lineWidth = 2.8
        leftLeg.stroke()

        // Right leg
        let rightLeg = UIBezierPath(roundedRect: CGRect(x: 59 + rightSwing * 0.4, y: 106, width: 12, height: 30), cornerRadius: 5)
        pantsColor.setFill()
        rightLeg.fill()
        rightLeg.lineWidth = 2.8
        rightLeg.stroke()

        // Sneakers
        let shoeColor = UIColor(red: 0.94, green: 0.92, blue: 0.88, alpha: 1.0)
        let shoeXs: [CGFloat] = [38 + leftSwing * 0.5, 58 + rightSwing * 0.5]
        for sx in shoeXs {
            let shoe = UIBezierPath(roundedRect: CGRect(x: sx, y: 132, width: 18, height: 8), cornerRadius: 4)
            shoeColor.setFill()
            shoe.fill()
            shoe.lineWidth = 2.5
            shoe.stroke()
        }
    }

    private static func drawTorso(ctx: CGContext, torsoColor: UIColor, outfit: OutfitID?, npcID: NPCID?, walkPhase: Int) {
        let armSwing: CGFloat = walkPhase == 1 ? 6 : (walkPhase == 2 ? -6 : 0)

        // Back arm
        let leftArm = UIBezierPath(roundedRect: CGRect(x: 24, y: 72 + armSwing * 0.4, width: 12, height: 32), cornerRadius: 6)
        torsoColor.setFill()
        leftArm.fill()
        inkColor.setStroke()
        leftArm.lineWidth = 2.8
        leftArm.stroke()

        // Main torso (slightly wider for Giga!)
        let isBroad = (npcID == .giga)
        let torsoRect = isBroad
            ? CGRect(x: 28, y: 66, width: 56, height: 46)
            : CGRect(x: 33, y: 68, width: 46, height: 44)
        let torso = UIBezierPath(roundedRect: torsoRect, cornerRadius: 14)
        torsoColor.setFill()
        torso.fill()
        inkColor.setStroke()
        torso.lineWidth = 3.0
        torso.stroke()

        // Outfit details
        if outfit == .officeSuit || npcID == .wagie {
            // Shirt V + Tie
            let shirt = UIBezierPath()
            shirt.move(to: CGPoint(x: 47, y: 68))
            shirt.addLine(to: CGPoint(x: 56, y: 88))
            shirt.addLine(to: CGPoint(x: 65, y: 68))
            shirt.close()
            UIColor.white.setFill()
            shirt.fill()
            shirt.lineWidth = 2.0
            shirt.stroke()

            let tie = UIBezierPath()
            tie.move(to: CGPoint(x: 56, y: 72))
            tie.addLine(to: CGPoint(x: 53, y: 95))
            tie.addLine(to: CGPoint(x: 56, y: 100))
            tie.addLine(to: CGPoint(x: 59, y: 95))
            tie.close()
            let tieColor = npcID == .wagie ? UIColor(red: 0.22, green: 0.50, blue: 0.85, alpha: 1) : UIColor(red: 0.82, green: 0.24, blue: 0.22, alpha: 1)
            tieColor.setFill()
            tie.fill()
            tie.lineWidth = 1.8
            tie.stroke()
        } else if outfit == .cafeApron || npcID == .sunny {
            // Apron panel
            let apron = UIBezierPath(roundedRect: CGRect(x: 40, y: 76, width: 32, height: 35), cornerRadius: 6)
            UIColor(red: 0.20, green: 0.45, blue: 0.36, alpha: 1).setFill()
            apron.fill()
            apron.lineWidth = 2.2
            apron.stroke()
        } else if outfit == .chefMaster {
            // Double-breasted chef buttons
            UIColor(red: 0.20, green: 0.22, blue: 0.26, alpha: 1).setFill()
            for row in 0..<3 {
                ctx.fillEllipse(in: CGRect(x: 47, y: 78 + row * 9, width: 4, height: 4))
                ctx.fillEllipse(in: CGRect(x: 61, y: 78 + row * 9, width: 4, height: 4))
            }
        } else if outfit == .classicHoodie || outfit == .doomerBeanie || npcID == .dusk {
            // Hoodie drawstrings
            ctx.setStrokeColor(UIColor(red: 0.94, green: 0.90, blue: 0.82, alpha: 1).cgColor)
            ctx.setLineWidth(2.2)
            ctx.move(to: CGPoint(x: 50, y: 72))
            ctx.addLine(to: CGPoint(x: 49, y: 89))
            ctx.move(to: CGPoint(x: 62, y: 72))
            ctx.addLine(to: CGPoint(x: 63, y: 89))
            ctx.strokePath()
        } else if npcID == .mimi {
            // Warm scarf
            let scarf = UIBezierPath(roundedRect: CGRect(x: 37, y: 66, width: 38, height: 11), cornerRadius: 5)
            UIColor(red: 0.88, green: 0.36, blue: 0.42, alpha: 1).setFill()
            scarf.fill()
            scarf.lineWidth = 2.2
            scarf.stroke()
        }

        // Front arm
        let rightArm = UIBezierPath(roundedRect: CGRect(x: 76, y: 72 - armSwing * 0.4, width: 12, height: 32), cornerRadius: 6)
        torsoColor.setFill()
        rightArm.fill()
        inkColor.setStroke()
        rightArm.lineWidth = 2.8
        rightArm.stroke()

        // Hands
        let handPositions: [(CGFloat, CGFloat)] = [(25.0, 99.0 + armSwing * 0.4), (77.0, 99.0 - armSwing * 0.4)]
        for (hx, hy) in handPositions {
            let hand = UIBezierPath(ovalIn: CGRect(x: hx, y: hy, width: 10, height: 10))
            paperSkin.setFill()
            hand.fill()
            hand.lineWidth = 2.2
            hand.stroke()
        }
    }

    private static func drawHeadAndAccessory(
        ctx: CGContext,
        outfit: OutfitID,
        face: WokMoodFace,
        isPlayer: Bool,
        npcID: NPCID?
    ) {
        // Neck
        let neck = UIBezierPath(roundedRect: CGRect(x: 49, y: 58, width: 14, height: 13), cornerRadius: 3)
        softShade.setFill()
        neck.fill()
        inkColor.setStroke()
        neck.lineWidth = 2.4
        neck.stroke()

        // Head shape (chiseled jaw for Giga, smooth expressive Wok oval for everyone else)
        let headRect = CGRect(x: 30, y: 12, width: 52, height: 52)
        let headPath: UIBezierPath
        if npcID == .giga {
            headPath = UIBezierPath(roundedRect: headRect, cornerRadius: 18)
        } else {
            headPath = UIBezierPath(ovalIn: headRect)
        }
        paperSkin.setFill()
        headPath.fill()
        inkColor.setStroke()
        headPath.lineWidth = 3.0
        headPath.stroke()

        // Subtle ear bumps
        let earXs: [CGFloat] = [27.0, 79.0]
        for ex in earXs {
            let ear = UIBezierPath(ovalIn: CGRect(x: ex, y: 34, width: 6, height: 10))
            paperSkin.setFill()
            ear.fill()
            ear.lineWidth = 2.2
            ear.stroke()
        }

        // Face features
        drawFace(ctx: ctx, face: face, npcID: npcID, wearShades: isPlayer && outfit == .coolShades)

        // Hair / Hats / Headgear
        if isPlayer {
            switch outfit {
            case .doomerBeanie:
                drawBeanie(ctx: ctx, bodyColor: UIColor(red: 0.19, green: 0.21, blue: 0.27, alpha: 1), tagColor: UIColor(red: 0.94, green: 0.52, blue: 0.24, alpha: 1))
            case .chefMaster:
                drawChefHat(ctx: ctx)
            case .gymTank:
                drawHeadband(ctx: ctx, color: UIColor(red: 0.92, green: 0.34, blue: 0.26, alpha: 1))
            case .cafeApron:
                drawCap(ctx: ctx, color: UIColor(red: 0.22, green: 0.48, blue: 0.39, alpha: 1))
            default:
                // Minimal iconic hair tuft
                ctx.setStrokeColor(inkColor.cgColor)
                ctx.setLineWidth(2.4)
                ctx.move(to: CGPoint(x: 49, y: 12))
                ctx.addQuadCurve(to: CGPoint(x: 56, y: 6), control: CGPoint(x: 50, y: 6))
                ctx.move(to: CGPoint(x: 55, y: 12))
                ctx.addQuadCurve(to: CGPoint(x: 62, y: 8), control: CGPoint(x: 58, y: 7))
                ctx.strokePath()
            }
        } else if let npc = npcID {
            switch npc {
            case .dusk:
                drawBeanie(ctx: ctx, bodyColor: UIColor(red: 0.15, green: 0.16, blue: 0.20, alpha: 1), tagColor: UIColor(red: 0.46, green: 0.52, blue: 0.65, alpha: 1))
            case .sunny:
                drawHeadband(ctx: ctx, color: UIColor(red: 0.96, green: 0.68, blue: 0.28, alpha: 1))
            case .giga:
                // Swept confident hair
                let hair = UIBezierPath()
                hair.move(to: CGPoint(x: 31, y: 26))
                hair.addQuadCurve(to: CGPoint(x: 56, y: 6), controlPoint: CGPoint(x: 40, y: 7))
                hair.addQuadCurve(to: CGPoint(x: 82, y: 24), controlPoint: CGPoint(x: 74, y: 7))
                hair.addLine(to: CGPoint(x: 76, y: 28))
                hair.addQuadCurve(to: CGPoint(x: 35, y: 28), controlPoint: CGPoint(x: 56, y: 18))
                hair.close()
                UIColor(red: 0.20, green: 0.18, blue: 0.17, alpha: 1).setFill()
                hair.fill()
                hair.lineWidth = 2.4
                hair.stroke()
            case .bomer:
                // Classic side gray hair + mustache drawn in face
                UIColor(red: 0.66, green: 0.68, blue: 0.72, alpha: 1).setFill()
                let leftTuft = UIBezierPath(ovalIn: CGRect(x: 26, y: 24, width: 10, height: 15))
                let rightTuft = UIBezierPath(ovalIn: CGRect(x: 76, y: 24, width: 10, height: 15))
                leftTuft.fill(); leftTuft.lineWidth = 2.0; leftTuft.stroke()
                rightTuft.fill(); rightTuft.lineWidth = 2.0; rightTuft.stroke()
            case .mimi:
                // Artistic beret + bob bangs
                let bangs = UIBezierPath(roundedRect: CGRect(x: 31, y: 15, width: 50, height: 14), cornerRadius: 7)
                UIColor(red: 0.24, green: 0.20, blue: 0.26, alpha: 1).setFill()
                bangs.fill()
                bangs.lineWidth = 2.2
                bangs.stroke()

                let beret = UIBezierPath(ovalIn: CGRect(x: 26, y: 5, width: 56, height: 18))
                UIColor(red: 0.85, green: 0.34, blue: 0.44, alpha: 1).setFill()
                beret.fill()
                beret.lineWidth = 2.4
                beret.stroke()
            case .wagie:
                // Messy stressed hair
                let messy = UIBezierPath()
                messy.move(to: CGPoint(x: 33, y: 23))
                messy.addLine(to: CGPoint(x: 42, y: 9))
                messy.addLine(to: CGPoint(x: 50, y: 16))
                messy.addLine(to: CGPoint(x: 60, y: 8))
                messy.addLine(to: CGPoint(x: 68, y: 16))
                messy.addLine(to: CGPoint(x: 79, y: 22))
                messy.addQuadCurve(to: CGPoint(x: 33, y: 23), controlPoint: CGPoint(x: 56, y: 18))
                messy.close()
                UIColor(red: 0.26, green: 0.24, blue: 0.22, alpha: 1).setFill()
                messy.fill()
                messy.lineWidth = 2.2
                messy.stroke()
            case .mochi:
                break
            }
        }
    }

    private static func drawFace(ctx: CGContext, face: WokMoodFace, npcID: NPCID?, wearShades: Bool) {
        let leftEyeRect = CGRect(x: 39, y: 31, width: 11, height: 8)
        let rightEyeRect = CGRect(x: 62, y: 31, width: 11, height: 8)

        if wearShades {
            let leftLens = UIBezierPath(roundedRect: CGRect(x: 36, y: 29, width: 17, height: 11), cornerRadius: 3)
            let rightLens = UIBezierPath(roundedRect: CGRect(x: 59, y: 29, width: 17, height: 11), cornerRadius: 3)
            UIColor(red: 0.12, green: 0.13, blue: 0.18, alpha: 1).setFill()
            leftLens.fill(); leftLens.lineWidth = 2.2; leftLens.stroke()
            rightLens.fill(); rightLens.lineWidth = 2.2; rightLens.stroke()
            ctx.setStrokeColor(inkColor.cgColor)
            ctx.setLineWidth(2.4)
            ctx.move(to: CGPoint(x: 53, y: 34))
            ctx.addLine(to: CGPoint(x: 59, y: 34))
            ctx.strokePath()
        } else {
            // Eye whites
            UIColor.white.setFill()
            let le = UIBezierPath(ovalIn: leftEyeRect)
            let re = UIBezierPath(ovalIn: rightEyeRect)
            le.fill(); le.lineWidth = 2.0; le.stroke()
            re.fill(); re.lineWidth = 2.0; re.stroke()

            // Pupils
            inkColor.setFill()
            ctx.fillEllipse(in: CGRect(x: 43, y: 33, width: 4, height: 4))
            ctx.fillEllipse(in: CGRect(x: 66, y: 33, width: 4, height: 4))

            // Glasses for Wagie / Bomer
            if npcID == .wagie || npcID == .bomer {
                let lg = UIBezierPath(roundedRect: CGRect(x: 37, y: 29, width: 15, height: 12), cornerRadius: 4)
                let rg = UIBezierPath(roundedRect: CGRect(x: 60, y: 29, width: 15, height: 12), cornerRadius: 4)
                inkColor.setStroke()
                lg.lineWidth = 1.8; lg.stroke()
                rg.lineWidth = 1.8; rg.stroke()
                ctx.setLineWidth(1.8)
                ctx.move(to: CGPoint(x: 52, y: 35))
                ctx.addLine(to: CGPoint(x: 60, y: 35))
                ctx.strokePath()
            }
        }

        // Eyebags for tired/stressed/dusk/wagie
        if face == .tired || face == .stressed || npcID == .dusk || npcID == .wagie {
            ctx.setStrokeColor(UIColor(red: 0.45, green: 0.42, blue: 0.46, alpha: 0.85).cgColor)
            ctx.setLineWidth(1.6)
            ctx.addArc(center: CGPoint(x: 44.5, y: 38), radius: 5.5, startAngle: 0.2, endAngle: .pi - 0.2, clockwise: false)
            ctx.strokePath()
            ctx.addArc(center: CGPoint(x: 67.5, y: 38), radius: 5.5, startAngle: 0.2, endAngle: .pi - 0.2, clockwise: false)
            ctx.strokePath()
        }

        // Rosy blush for happy / Sunny / Mimi
        if face == .happy || npcID == .sunny || npcID == .mimi {
            ctx.setFillColor(UIColor(red: 0.96, green: 0.56, blue: 0.52, alpha: 0.45).cgColor)
            ctx.fillEllipse(in: CGRect(x: 34, y: 40, width: 10, height: 6))
            ctx.fillEllipse(in: CGRect(x: 68, y: 40, width: 10, height: 6))
        }

        // Eyebrows
        ctx.setStrokeColor(inkColor.cgColor)
        ctx.setLineWidth(2.2)
        ctx.setLineCap(.round)
        switch face {
        case .focused, .smug:
            ctx.move(to: CGPoint(x: 38, y: 27)); ctx.addLine(to: CGPoint(x: 50, y: 29))
            ctx.move(to: CGPoint(x: 74, y: 27)); ctx.addLine(to: CGPoint(x: 62, y: 29))
        case .stressed, .tired:
            ctx.move(to: CGPoint(x: 38, y: 29)); ctx.addLine(to: CGPoint(x: 50, y: 26))
            ctx.move(to: CGPoint(x: 74, y: 29)); ctx.addLine(to: CGPoint(x: 62, y: 26))
        default:
            ctx.move(to: CGPoint(x: 39, y: 27)); ctx.addLine(to: CGPoint(x: 50, y: 27))
            ctx.move(to: CGPoint(x: 62, y: 27)); ctx.addLine(to: CGPoint(x: 73, y: 27))
        }
        ctx.strokePath()

        // Minimal classic nose
        ctx.setLineWidth(2.0)
        ctx.move(to: CGPoint(x: 56, y: 36))
        ctx.addLine(to: CGPoint(x: 58, y: 43))
        ctx.addLine(to: CGPoint(x: 54, y: 44))
        ctx.strokePath()

        // Mustache for Bomer
        if npcID == .bomer {
            let stache = UIBezierPath(roundedRect: CGRect(x: 45, y: 46, width: 22, height: 6), cornerRadius: 3)
            UIColor(red: 0.52, green: 0.54, blue: 0.58, alpha: 1).setFill()
            stache.fill()
            stache.lineWidth = 1.8
            stache.stroke()
        }

        // Mouth
        ctx.setLineWidth(2.3)
        switch face {
        case .happy, .smug:
            ctx.move(to: CGPoint(x: 46, y: 50))
            ctx.addQuadCurve(to: CGPoint(x: 66, y: 50), control: CGPoint(x: 56, y: 58))
        case .tired:
            ctx.move(to: CGPoint(x: 48, y: 53))
            ctx.addLine(to: CGPoint(x: 64, y: 53))
        case .stressed:
            ctx.move(to: CGPoint(x: 47, y: 54))
            ctx.addQuadCurve(to: CGPoint(x: 65, y: 54), control: CGPoint(x: 56, y: 48))
        case .focused:
            ctx.move(to: CGPoint(x: 49, y: 52))
            ctx.addQuadCurve(to: CGPoint(x: 64, y: 50), control: CGPoint(x: 57, y: 53))
        case .neutral:
            ctx.move(to: CGPoint(x: 48, y: 51))
            ctx.addQuadCurve(to: CGPoint(x: 64, y: 51), control: CGPoint(x: 56, y: 55))
        }
        ctx.strokePath()

        // Sweat drop if stressed
        if face == .stressed {
            let drop = UIBezierPath()
            drop.move(to: CGPoint(x: 78, y: 22))
            drop.addQuadCurve(to: CGPoint(x: 74, y: 31), controlPoint: CGPoint(x: 73, y: 27))
            drop.addArc(withCenter: CGPoint(x: 78, y: 31), radius: 4, startAngle: .pi, endAngle: 0, clockwise: false)
            drop.close()
            UIColor(red: 0.45, green: 0.78, blue: 0.98, alpha: 1).setFill()
            drop.fill()
            drop.lineWidth = 1.5
            drop.stroke()
        }
    }

    // MARK: - Hats & Mochi Cat

    private static func drawBeanie(ctx: CGContext, bodyColor: UIColor, tagColor: UIColor) {
        let dome = UIBezierPath()
        dome.addArc(withCenter: CGPoint(x: 56, y: 23), radius: 27, startAngle: .pi, endAngle: 0, clockwise: true)
        dome.close()
        bodyColor.setFill()
        dome.fill()
        inkColor.setStroke()
        dome.lineWidth = 2.6
        dome.stroke()

        let cuff = UIBezierPath(roundedRect: CGRect(x: 27, y: 16, width: 58, height: 11), cornerRadius: 5)
        bodyColor.withAlphaComponent(0.95).setFill()
        cuff.fill()
        cuff.lineWidth = 2.5
        cuff.stroke()

        let tag = UIBezierPath(roundedRect: CGRect(x: 66, y: 19, width: 10, height: 5), cornerRadius: 2)
        tagColor.setFill()
        tag.fill()
    }

    private static func drawChefHat(ctx: CGContext) {
        UIColor.white.setFill()
        inkColor.setStroke()
        let puffXs: [CGFloat] = [42.0, 56.0, 70.0]
        for cx in puffXs {
            let puff = UIBezierPath(ovalIn: CGRect(x: cx - 12, y: 0, width: 24, height: 22))
            puff.fill()
            puff.lineWidth = 2.4
            puff.stroke()
        }
        let band = UIBezierPath(roundedRect: CGRect(x: 33, y: 13, width: 46, height: 11), cornerRadius: 3)
        UIColor.white.setFill()
        band.fill()
        band.lineWidth = 2.4
        band.stroke()
    }

    private static func drawHeadband(ctx: CGContext, color: UIColor) {
        let band = UIBezierPath(roundedRect: CGRect(x: 29, y: 18, width: 54, height: 7), cornerRadius: 3.5)
        color.setFill()
        band.fill()
        inkColor.setStroke()
        band.lineWidth = 2.0
        band.stroke()
    }

    private static func drawCap(ctx: CGContext, color: UIColor) {
        let dome = UIBezierPath()
        dome.addArc(withCenter: CGPoint(x: 56, y: 21), radius: 26, startAngle: .pi, endAngle: 0, clockwise: true)
        dome.close()
        color.setFill()
        dome.fill()
        inkColor.setStroke()
        dome.lineWidth = 2.4
        dome.stroke()

        let brim = UIBezierPath(roundedRect: CGRect(x: 48, y: 18, width: 40, height: 6), cornerRadius: 3)
        color.setFill()
        brim.fill()
        brim.lineWidth = 2.2
        brim.stroke()
    }

    private static func drawMochiCat(ctx: CGContext, walkPhase: Int) {
        let orange = UIColor(red: 0.96, green: 0.67, blue: 0.34, alpha: 1)
        let cream = UIColor(red: 0.99, green: 0.94, blue: 0.84, alpha: 1)
        let stripe = UIColor(red: 0.78, green: 0.44, blue: 0.16, alpha: 1)

        // Tail
        ctx.setStrokeColor(orange.cgColor)
        ctx.setLineWidth(7)
        ctx.setLineCap(.round)
        let tailLift: CGFloat = walkPhase == 1 ? -4 : 0
        ctx.move(to: CGPoint(x: 18, y: 42))
        ctx.addQuadCurve(to: CGPoint(x: 8, y: 18 + tailLift), control: CGPoint(x: 4, y: 34))
        ctx.strokePath()

        // Chubby loaf body
        let body = UIBezierPath(roundedRect: CGRect(x: 16, y: 28, width: 52, height: 34), cornerRadius: 16)
        orange.setFill()
        body.fill()
        inkColor.setStroke()
        body.lineWidth = 2.8
        body.stroke()

        // Belly cream
        let belly = UIBezierPath(ovalIn: CGRect(x: 34, y: 42, width: 24, height: 17))
        cream.setFill()
        belly.fill()

        // Head
        let head = UIBezierPath(ovalIn: CGRect(x: 44, y: 14, width: 34, height: 29))
        orange.setFill()
        head.fill()
        head.lineWidth = 2.6
        head.stroke()

        // Ears
        let catEars: [(CGFloat, CGFloat, CGFloat)] = [(48.0, 52.0, 58.0), (65.0, 72.0, 75.0)]
        for (x0, x1, x2) in catEars {
            let ear = UIBezierPath()
            ear.move(to: CGPoint(x: x0, y: 18))
            ear.addLine(to: CGPoint(x: x1, y: 6))
            ear.addLine(to: CGPoint(x: x2, y: 17))
            ear.close()
            orange.setFill()
            ear.fill()
            ear.lineWidth = 2.3
            ear.stroke()
        }

        // Forehead stripes
        ctx.setStrokeColor(stripe.cgColor)
        ctx.setLineWidth(2.0)
        let stripeXs: [CGFloat] = [57.0, 61.0, 65.0]
        for sx in stripeXs {
            ctx.move(to: CGPoint(x: sx, y: 16))
            ctx.addLine(to: CGPoint(x: sx, y: 22))
        }
        ctx.strokePath()

        // Classic chill cat eyes + `:3` mouth
        inkColor.setFill()
        ctx.fillEllipse(in: CGRect(x: 52, y: 25, width: 4.5, height: 4.5))
        ctx.fillEllipse(in: CGRect(x: 66, y: 25, width: 4.5, height: 4.5))

        ctx.setStrokeColor(inkColor.cgColor)
        ctx.setLineWidth(2.0)
        ctx.move(to: CGPoint(x: 56, y: 33))
        ctx.addQuadCurve(to: CGPoint(x: 61, y: 33), control: CGPoint(x: 58.5, y: 37))
        ctx.addQuadCurve(to: CGPoint(x: 66, y: 33), control: CGPoint(x: 63.5, y: 37))
        ctx.strokePath()
    }

    // MARK: - Helpers

    private static func renderPortrait(size: CGSize, draw: (CGContext, CGRect) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 2.0
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).image { rctx in
            draw(rctx.cgContext, CGRect(origin: .zero, size: size))
        }
    }

    private static func drawPortraitBackdrop(ctx: CGContext, rect: CGRect, accent: UIColor) {
        let bg = UIBezierPath(ovalIn: rect.insetBy(dx: 3, dy: 3))
        accent.withAlphaComponent(0.22).setFill()
        bg.fill()
        inkColor.setStroke()
        bg.lineWidth = 3.0
        bg.stroke()
    }

    private static func outfitColor(_ outfit: OutfitID) -> UIColor {
        switch outfit {
        case .classicHoodie: return UIColor(red: 0.34, green: 0.42, blue: 0.56, alpha: 1)
        case .doomerBeanie: return UIColor(red: 0.21, green: 0.23, blue: 0.28, alpha: 1)
        case .cafeApron: return UIColor(red: 0.90, green: 0.85, blue: 0.76, alpha: 1)
        case .officeSuit: return UIColor(red: 0.19, green: 0.24, blue: 0.34, alpha: 1)
        case .gymTank: return UIColor(red: 0.85, green: 0.34, blue: 0.28, alpha: 1)
        case .chefMaster: return UIColor(red: 0.96, green: 0.95, blue: 0.92, alpha: 1)
        case .coolShades: return UIColor(red: 0.16, green: 0.16, blue: 0.20, alpha: 1)
        }
    }

    private static func pantsColor(for outfit: OutfitID) -> UIColor {
        switch outfit {
        case .officeSuit: return UIColor(red: 0.15, green: 0.19, blue: 0.28, alpha: 1)
        case .gymTank: return UIColor(red: 0.22, green: 0.24, blue: 0.28, alpha: 1)
        default: return UIColor(red: 0.25, green: 0.30, blue: 0.40, alpha: 1)
        }
    }

    private static func npcAccentColor(_ id: NPCID) -> UIColor {
        switch id {
        case .dusk: return UIColor(red: 0.22, green: 0.24, blue: 0.31, alpha: 1)
        case .sunny: return UIColor(red: 0.94, green: 0.78, blue: 0.42, alpha: 1)
        case .giga: return UIColor(red: 0.30, green: 0.48, blue: 0.38, alpha: 1)
        case .bomer: return UIColor(red: 0.56, green: 0.46, blue: 0.36, alpha: 1)
        case .mimi: return UIColor(red: 0.74, green: 0.46, blue: 0.76, alpha: 1)
        case .wagie: return UIColor(red: 0.46, green: 0.58, blue: 0.74, alpha: 1)
        case .mochi: return UIColor(red: 0.96, green: 0.67, blue: 0.34, alpha: 1)
        }
    }

    private static func npcDefaultFace(_ id: NPCID) -> WokMoodFace {
        switch id {
        case .dusk: return .tired
        case .sunny: return .happy
        case .giga: return .smug
        case .bomer: return .neutral
        case .mimi: return .happy
        case .wagie: return .stressed
        case .mochi: return .happy
        }
    }
}
