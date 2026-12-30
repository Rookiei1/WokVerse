import UIKit
import SpriteKit

/// Original hand-inked procedural character renderer inspired by warm 2D storybook & indie comic aesthetics.
/// All linework, shading, and color geometry are 100% original CoreGraphics paths rendered natively at Retina scale.
enum WokCharacterRenderer {
    private static var textureCache: [String: SKTexture] = [:]
    private static var portraitCache: [String: UIImage] = [:]

    // Warm espresso-charcoal ink & cozy storybook skin palette that harmonizes with hand-painted scenes
    private static let inkColor = UIColor(red: 0.16, green: 0.13, blue: 0.14, alpha: 1.0)
    private static let paperSkin = UIColor(red: 0.99, green: 0.95, blue: 0.90, alpha: 1.0)
    private static let warmSkinShade = UIColor(red: 0.90, green: 0.82, blue: 0.74, alpha: 0.65)
    private static let softShade = UIColor(red: 0.88, green: 0.82, blue: 0.76, alpha: 1.0)

    // MARK: - Public SpriteKit Texture Builders

    static func playerTexture(outfit: OutfitID, face: WokMoodFace, walkPhase: Int) -> SKTexture {
        let normalizedPhase = ((walkPhase % 4) + 4) % 4
        let key = "player_v2_\(outfit.rawValue)_\(face.rawValue)_\(normalizedPhase)"
        if let cached = textureCache[key] { return cached }
        let image = renderPlayerSprite(outfit: outfit, face: face, walkPhase: normalizedPhase, size: CGSize(width: 112, height: 152))
        let tex = SKTexture(image: image)
        tex.filteringMode = .linear
        textureCache[key] = tex
        return tex
    }

    static func npcTexture(id: NPCID, walkPhase: Int = 0) -> SKTexture {
        let normalizedPhase = ((walkPhase % 4) + 4) % 4
        let key = "npc_v2_\(id.rawValue)_\(normalizedPhase)"
        if let cached = textureCache[key] { return cached }
        let size = id == .mochi ? CGSize(width: 92, height: 78) : CGSize(width: 112, height: 152)
        let image = renderNPCSprite(id: id, walkPhase: normalizedPhase, size: size)
        let tex = SKTexture(image: image)
        tex.filteringMode = .linear
        textureCache[key] = tex
        return tex
    }

    // MARK: - Public SwiftUI Portrait Builders

    static func playerPortrait(outfit: OutfitID, face: WokMoodFace) -> UIImage {
        let key = "portrait_v2_player_\(outfit.rawValue)_\(face.rawValue)"
        if let cached = portraitCache[key] { return cached }
        let img = renderPortrait(size: CGSize(width: 120, height: 120)) { ctx, rect in
            drawPortraitBackdrop(ctx: ctx, rect: rect, accent: outfitColor(outfit))
            ctx.saveGState()
            ctx.translateBy(x: 4, y: 12)
            ctx.scaleBy(x: 1.06, y: 1.06)
            drawHeadAndAccessory(ctx: ctx, outfit: outfit, face: face, isPlayer: true, npcID: nil)
            ctx.restoreGState()
        }
        portraitCache[key] = img
        return img
    }

    static func npcPortrait(id: NPCID) -> UIImage {
        let key = "portrait_v2_npc_\(id.rawValue)"
        if let cached = portraitCache[key] { return cached }
        let img = renderPortrait(size: CGSize(width: 120, height: 120)) { ctx, rect in
            drawPortraitBackdrop(ctx: ctx, rect: rect, accent: npcAccentColor(id))
            if id == .mochi {
                ctx.saveGState()
                ctx.translateBy(x: 14, y: 23)
                drawMochiCat(ctx: ctx, walkPhase: 0)
                ctx.restoreGState()
            } else {
                ctx.saveGState()
                ctx.translateBy(x: 4, y: 12)
                ctx.scaleBy(x: 1.06, y: 1.06)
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
            let bobY: CGFloat = walkBobOffset(for: walkPhase)
            let tiltAngle: CGFloat = walkTiltAngle(for: walkPhase)

            ctx.saveGState()
            ctx.translateBy(x: 56, y: 108 + bobY)
            ctx.rotate(by: tiltAngle)
            ctx.translateBy(x: -56, y: -108)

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
                drawMochiCat(ctx: ctx, walkPhase: walkPhase)
                return
            }

            let bobY: CGFloat = walkBobOffset(for: walkPhase)
            ctx.saveGState()
            ctx.translateBy(x: 0, y: bobY)
            drawLegs(ctx: ctx, walkPhase: walkPhase, pantsColor: npcPantsColor(id))
            drawTorso(ctx: ctx, torsoColor: npcAccentColor(id), outfit: nil, npcID: id, walkPhase: walkPhase)
            drawHeadAndAccessory(ctx: ctx, outfit: .classicHoodie, face: npcDefaultFace(id), isPlayer: false, npcID: id)
            ctx.restoreGState()
        }
    }

    private static func walkBobOffset(for walkPhase: Int) -> CGFloat {
        switch walkPhase {
        case 1, 3: return -3.2
        case 2: return -1.0
        default: return 0
        }
    }

    private static func walkTiltAngle(for walkPhase: Int) -> CGFloat {
        switch walkPhase {
        case 1: return 0.025
        case 3: return -0.025
        default: return 0
        }
    }

    private static func strideAmount(for walkPhase: Int) -> CGFloat {
        switch walkPhase {
        case 1: return -9.0
        case 2: return 0.0
        case 3: return 9.0
        default: return 0.0
        }
    }

    // MARK: - Body Parts

    private static func drawLegs(ctx: CGContext, walkPhase: Int, pantsColor: UIColor) {
        let leftSwing = strideAmount(for: walkPhase)
        let rightSwing = -leftSwing
        let leftLift: CGFloat = walkPhase == 1 ? -2.5 : 0
        let rightLift: CGFloat = walkPhase == 3 ? -2.5 : 0

        let drawSingleLeg: (CGFloat, CGFloat, CGFloat, Bool) -> Void = { baseX, swing, lift, isFront in
            ctx.saveGState()
            let hip = CGPoint(x: baseX + 6, y: 108)
            ctx.translateBy(x: hip.x, y: hip.y)
            ctx.rotate(by: -swing * 0.022)
            ctx.translateBy(x: -hip.x, y: -hip.y)

            let legRect = CGRect(x: baseX, y: 106 + lift, width: 12.5, height: 29)
            let leg = UIBezierPath(roundedRect: legRect, cornerRadius: 5.5)
            let fillCol = isFront ? pantsColor : darken(pantsColor, amount: 0.14)
            fillCol.setFill()
            leg.fill()

            // Inner pant highlight
            ctx.saveGState()
            leg.addClip()
            UIColor.white.withAlphaComponent(0.10).setFill()
            ctx.fill(CGRect(x: legRect.minX + 1.5, y: legRect.minY, width: 3.5, height: legRect.height))
            ctx.restoreGState()

            inkColor.setStroke()
            leg.lineWidth = 2.4
            leg.stroke()

            // Cozy detailed sneaker with sole stripe
            let shoeRect = CGRect(x: baseX - 2.5, y: 131 + lift, width: 19, height: 9)
            let shoe = UIBezierPath(roundedRect: shoeRect, cornerRadius: 4.5)
            let shoeTop = UIColor(red: 0.96, green: 0.93, blue: 0.88, alpha: 1.0)
            shoeTop.setFill()
            shoe.fill()

            ctx.saveGState()
            shoe.addClip()
            UIColor(red: 0.84, green: 0.44, blue: 0.28, alpha: 0.88).setFill()
            ctx.fill(CGRect(x: shoeRect.minX, y: shoeRect.maxY - 3.0, width: shoeRect.width, height: 3.0))
            ctx.restoreGState()

            inkColor.setStroke()
            shoe.lineWidth = 2.2
            shoe.stroke()

            ctx.restoreGState()
        }

        // Back leg first, then front leg for natural depth
        drawSingleLeg(41, leftSwing, leftLift, walkPhase != 3)
        drawSingleLeg(58.5, rightSwing, rightLift, walkPhase == 3)
    }

    private static func drawTorso(ctx: CGContext, torsoColor: UIColor, outfit: OutfitID?, npcID: NPCID?, walkPhase: Int) {
        let armSwing: CGFloat = -strideAmount(for: walkPhase) * 0.85

        // Back arm with rotation from shoulder
        drawArm(
            ctx: ctx,
            shoulder: CGPoint(x: 31, y: 74),
            angle: armSwing * 0.032,
            sleeveColor: darken(torsoColor, amount: 0.08),
            isSleeveless: outfit == .gymTank
        )

        // Main torso (broader build for Giga)
        let isBroad = (npcID == .giga)
        let torsoRect = isBroad
            ? CGRect(x: 28, y: 66, width: 56, height: 46)
            : CGRect(x: 33, y: 68, width: 46, height: 44)
        let torso = UIBezierPath(roundedRect: torsoRect, cornerRadius: 14)
        torsoColor.setFill()
        torso.fill()

        // Painterly warm shading & top-left rim light clipped inside torso
        ctx.saveGState()
        torso.addClip()
        // Top-left warm sunlight highlight
        UIColor(red: 1.0, green: 0.96, blue: 0.86, alpha: 0.18).setFill()
        ctx.fillEllipse(in: CGRect(x: torsoRect.minX - 6, y: torsoRect.minY - 4, width: torsoRect.width * 0.72, height: torsoRect.height * 0.62))
        // Bottom-right soft warm shadow
        UIColor(red: 0.14, green: 0.10, blue: 0.18, alpha: 0.16).setFill()
        ctx.fill(CGRect(x: torsoRect.maxX - 13, y: torsoRect.minY, width: 15, height: torsoRect.height))
        ctx.fill(CGRect(x: torsoRect.minX, y: torsoRect.maxY - 7, width: torsoRect.width, height: 9))
        ctx.restoreGState()

        inkColor.setStroke()
        torso.lineWidth = 2.6
        torso.stroke()

        // Outfit details
        if outfit == .officeSuit || npcID == .wagie {
            // Crisp shirt collar V + tie + suit lapels + pocket square
            let shirt = UIBezierPath()
            shirt.move(to: CGPoint(x: 46, y: 68))
            shirt.addLine(to: CGPoint(x: 56, y: 90))
            shirt.addLine(to: CGPoint(x: 66, y: 68))
            shirt.close()
            UIColor(red: 0.98, green: 0.97, blue: 0.95, alpha: 1).setFill()
            shirt.fill()
            shirt.lineWidth = 1.8
            shirt.stroke()

            let tie = UIBezierPath()
            tie.move(to: CGPoint(x: 56, y: 71))
            tie.addLine(to: CGPoint(x: 53, y: 95))
            tie.addLine(to: CGPoint(x: 56, y: 101))
            tie.addLine(to: CGPoint(x: 59, y: 95))
            tie.close()
            let tieColor = npcID == .wagie
                ? UIColor(red: 0.24, green: 0.52, blue: 0.84, alpha: 1)
                : UIColor(red: 0.84, green: 0.28, blue: 0.24, alpha: 1)
            tieColor.setFill()
            tie.fill()
            tie.lineWidth = 1.6
            tie.stroke()

            // Pocket square
            let pocket = UIBezierPath(roundedRect: CGRect(x: 64, y: 82, width: 8, height: 3.5), cornerRadius: 1.5)
            UIColor(red: 0.98, green: 0.92, blue: 0.78, alpha: 0.95).setFill()
            pocket.fill()
        } else if outfit == .cafeApron || npcID == .sunny {
            // Barista apron + front pocket
            let apron = UIBezierPath(roundedRect: CGRect(x: 40, y: 75, width: 32, height: 36), cornerRadius: 6)
            UIColor(red: 0.20, green: 0.47, blue: 0.37, alpha: 1).setFill()
            apron.fill()
            apron.lineWidth = 2.0
            apron.stroke()

            let pocket = UIBezierPath(roundedRect: CGRect(x: 47, y: 94, width: 18, height: 11), cornerRadius: 3)
            UIColor(red: 0.16, green: 0.38, blue: 0.30, alpha: 1).setFill()
            pocket.fill()
            pocket.lineWidth = 1.5
            pocket.stroke()
        } else if outfit == .chefMaster {
            // Red chef neckerchief + double-breasted coat buttons
            let kerchief = UIBezierPath()
            kerchief.move(to: CGPoint(x: 45, y: 68))
            kerchief.addLine(to: CGPoint(x: 56, y: 79))
            kerchief.addLine(to: CGPoint(x: 67, y: 68))
            kerchief.close()
            UIColor(red: 0.88, green: 0.30, blue: 0.24, alpha: 1).setFill()
            kerchief.fill()
            kerchief.lineWidth = 1.6
            kerchief.stroke()

            UIColor(red: 0.22, green: 0.22, blue: 0.26, alpha: 1).setFill()
            for row in 0..<3 {
                ctx.fillEllipse(in: CGRect(x: 47, y: 81 + row * 8, width: 4, height: 4))
                ctx.fillEllipse(in: CGRect(x: 61, y: 81 + row * 8, width: 4, height: 4))
            }
        } else if outfit == .gymTank {
            // Athletic stripe
            let stripe = UIBezierPath(roundedRect: CGRect(x: 40, y: 80, width: 32, height: 5), cornerRadius: 2.5)
            UIColor(red: 1.0, green: 0.88, blue: 0.62, alpha: 0.92).setFill()
            stripe.fill()
        } else if outfit == .coolShades {
            // Streetwear jacket zip
            ctx.setStrokeColor(UIColor(red: 0.82, green: 0.72, blue: 0.50, alpha: 0.9).cgColor)
            ctx.setLineWidth(2.0)
            ctx.move(to: CGPoint(x: 56, y: 70))
            ctx.addLine(to: CGPoint(x: 56, y: 110))
            ctx.strokePath()
        } else if outfit == .classicHoodie || outfit == .doomerBeanie || npcID == .dusk {
            // Cozy hoodie collar rim, kangaroo pocket & cream drawstrings
            let hoodCollar = UIBezierPath(roundedRect: CGRect(x: 42, y: 66, width: 28, height: 7), cornerRadius: 3.5)
            darken(torsoColor, amount: 0.14).setFill()
            hoodCollar.fill()
            inkColor.setStroke()
            hoodCollar.lineWidth = 1.6
            hoodCollar.stroke()

            let pocket = UIBezierPath(roundedRect: CGRect(x: 42, y: 95, width: 28, height: 13), cornerRadius: 5)
            darken(torsoColor, amount: 0.12).setFill()
            pocket.fill()
            inkColor.setStroke()
            pocket.lineWidth = 1.6
            pocket.stroke()

            ctx.setStrokeColor(UIColor(red: 0.96, green: 0.92, blue: 0.84, alpha: 0.95).cgColor)
            ctx.setLineWidth(2.0)
            ctx.setLineCap(.round)
            ctx.move(to: CGPoint(x: 50, y: 72))
            ctx.addLine(to: CGPoint(x: 49, y: 88))
            ctx.move(to: CGPoint(x: 62, y: 72))
            ctx.addLine(to: CGPoint(x: 63, y: 88))
            ctx.strokePath()
        } else if npcID == .mimi {
            // Cozy knitted artist scarf with dangling tail
            let scarfTail = UIBezierPath(roundedRect: CGRect(x: 58, y: 73, width: 11, height: 22), cornerRadius: 4)
            UIColor(red: 0.86, green: 0.36, blue: 0.44, alpha: 1).setFill()
            scarfTail.fill()
            scarfTail.lineWidth = 1.8
            scarfTail.stroke()

            let scarf = UIBezierPath(roundedRect: CGRect(x: 37, y: 66, width: 38, height: 11), cornerRadius: 5)
            UIColor(red: 0.92, green: 0.40, blue: 0.46, alpha: 1).setFill()
            scarf.fill()
            scarf.lineWidth = 2.0
            scarf.stroke()
        }

        // Front arm
        drawArm(
            ctx: ctx,
            shoulder: CGPoint(x: 81, y: 74),
            angle: -armSwing * 0.032,
            sleeveColor: torsoColor,
            isSleeveless: outfit == .gymTank
        )
    }

    private static func drawArm(ctx: CGContext, shoulder: CGPoint, angle: CGFloat, sleeveColor: UIColor, isSleeveless: Bool) {
        ctx.saveGState()
        ctx.translateBy(x: shoulder.x, y: shoulder.y)
        ctx.rotate(by: angle)
        ctx.translateBy(x: -shoulder.x, y: -shoulder.y)

        let armRect = CGRect(x: shoulder.x - 5.5, y: shoulder.y - 2, width: 11, height: 29)
        let arm = UIBezierPath(roundedRect: armRect, cornerRadius: 5.5)
        (isSleeveless ? paperSkin : sleeveColor).setFill()
        arm.fill()
        inkColor.setStroke()
        arm.lineWidth = 2.3
        arm.stroke()

        // Warm round hand
        let hand = UIBezierPath(ovalIn: CGRect(x: shoulder.x - 5, y: shoulder.y + 24, width: 10, height: 10))
        paperSkin.setFill()
        hand.fill()
        inkColor.setStroke()
        hand.lineWidth = 2.0
        hand.stroke()

        ctx.restoreGState()
    }

    private static func drawHeadAndAccessory(
        ctx: CGContext,
        outfit: OutfitID,
        face: WokMoodFace,
        isPlayer: Bool,
        npcID: NPCID?
    ) {
        // Neck with soft shadow
        let neck = UIBezierPath(roundedRect: CGRect(x: 49, y: 58, width: 14, height: 13), cornerRadius: 3)
        softShade.setFill()
        neck.fill()
        inkColor.setStroke()
        neck.lineWidth = 2.2
        neck.stroke()

        // Ears (behind head rim)
        let earXs: [CGFloat] = [26.5, 79.5]
        for ex in earXs {
            let ear = UIBezierPath(ovalIn: CGRect(x: ex, y: 34, width: 6.5, height: 10.5))
            paperSkin.setFill()
            ear.fill()
            inkColor.setStroke()
            ear.lineWidth = 2.0
            ear.stroke()
        }

        // Head shape (chiseled jaw for Giga, soft expressive Wok oval for everyone else)
        let headRect = CGRect(x: 30, y: 12, width: 52, height: 52)
        let headPath: UIBezierPath
        if npcID == .giga {
            headPath = UIBezierPath(roundedRect: headRect, cornerRadius: 18)
        } else {
            headPath = UIBezierPath(ovalIn: headRect)
        }
        paperSkin.setFill()
        headPath.fill()

        // Painterly warm crescent shadow & subtle brow highlight clipped inside head
        ctx.saveGState()
        headPath.addClip()
        warmSkinShade.setFill()
        let shadowCrescent = UIBezierPath(ovalIn: CGRect(x: 36, y: 20, width: 52, height: 50))
        shadowCrescent.fill()
        paperSkin.setFill()
        let innerLight = UIBezierPath(ovalIn: CGRect(x: 26, y: 9, width: 50, height: 50))
        innerLight.fill()
        UIColor(red: 1.0, green: 0.99, blue: 0.94, alpha: 0.55).setFill()
        ctx.fillEllipse(in: CGRect(x: 36, y: 15, width: 22, height: 11))
        ctx.restoreGState()

        inkColor.setStroke()
        headPath.lineWidth = 2.6
        headPath.stroke()

        // Face features
        drawFace(ctx: ctx, face: face, npcID: npcID, wearShades: isPlayer && outfit == .coolShades)

        // Hair / Hats / Headgear
        if isPlayer {
            switch outfit {
            case .doomerBeanie:
                drawBeanie(
                    ctx: ctx,
                    bodyColor: UIColor(red: 0.20, green: 0.22, blue: 0.28, alpha: 1),
                    tagColor: UIColor(red: 0.94, green: 0.52, blue: 0.24, alpha: 1)
                )
            case .chefMaster:
                drawChefHat(ctx: ctx)
            case .gymTank:
                drawHeadband(ctx: ctx, color: UIColor(red: 0.92, green: 0.34, blue: 0.26, alpha: 1))
            case .cafeApron:
                drawCap(ctx: ctx, color: UIColor(red: 0.22, green: 0.48, blue: 0.39, alpha: 1))
            default:
                ctx.setStrokeColor(inkColor.cgColor)
                ctx.setLineWidth(2.3)
                ctx.setLineCap(.round)
                ctx.move(to: CGPoint(x: 49, y: 12))
                ctx.addQuadCurve(to: CGPoint(x: 56, y: 5.5), control: CGPoint(x: 49.5, y: 5.5))
                ctx.move(to: CGPoint(x: 55, y: 12))
                ctx.addQuadCurve(to: CGPoint(x: 63, y: 7.5), control: CGPoint(x: 58.5, y: 6.5))
                ctx.strokePath()
            }
        } else if let npc = npcID {
            switch npc {
            case .dusk:
                drawBeanie(
                    ctx: ctx,
                    bodyColor: UIColor(red: 0.16, green: 0.17, blue: 0.22, alpha: 1),
                    tagColor: UIColor(red: 0.52, green: 0.58, blue: 0.72, alpha: 1)
                )
            case .sunny:
                drawHeadband(ctx: ctx, color: UIColor(red: 0.96, green: 0.68, blue: 0.28, alpha: 1))
            case .giga:
                let hair = UIBezierPath()
                hair.move(to: CGPoint(x: 31, y: 26))
                hair.addQuadCurve(to: CGPoint(x: 56, y: 6), controlPoint: CGPoint(x: 40, y: 7))
                hair.addQuadCurve(to: CGPoint(x: 82, y: 24), controlPoint: CGPoint(x: 74, y: 7))
                hair.addLine(to: CGPoint(x: 76, y: 28))
                hair.addQuadCurve(to: CGPoint(x: 35, y: 28), controlPoint: CGPoint(x: 56, y: 18))
                hair.close()
                UIColor(red: 0.22, green: 0.19, blue: 0.18, alpha: 1).setFill()
                hair.fill()
                hair.lineWidth = 2.2
                hair.stroke()
            case .bomer:
                UIColor(red: 0.68, green: 0.70, blue: 0.74, alpha: 1).setFill()
                let leftTuft = UIBezierPath(ovalIn: CGRect(x: 26, y: 24, width: 10, height: 15))
                let rightTuft = UIBezierPath(ovalIn: CGRect(x: 76, y: 24, width: 10, height: 15))
                leftTuft.fill(); leftTuft.lineWidth = 1.9; leftTuft.stroke()
                rightTuft.fill(); rightTuft.lineWidth = 1.9; rightTuft.stroke()
            case .mimi:
                let bangs = UIBezierPath(roundedRect: CGRect(x: 31, y: 15, width: 50, height: 14), cornerRadius: 7)
                UIColor(red: 0.26, green: 0.21, blue: 0.27, alpha: 1).setFill()
                bangs.fill()
                bangs.lineWidth = 2.0
                bangs.stroke()

                let beret = UIBezierPath(ovalIn: CGRect(x: 26, y: 5, width: 56, height: 18))
                UIColor(red: 0.87, green: 0.35, blue: 0.45, alpha: 1).setFill()
                beret.fill()
                beret.lineWidth = 2.2
                beret.stroke()
            case .wagie:
                let messy = UIBezierPath()
                messy.move(to: CGPoint(x: 33, y: 23))
                messy.addLine(to: CGPoint(x: 42, y: 9))
                messy.addLine(to: CGPoint(x: 50, y: 16))
                messy.addLine(to: CGPoint(x: 60, y: 8))
                messy.addLine(to: CGPoint(x: 68, y: 16))
                messy.addLine(to: CGPoint(x: 79, y: 22))
                messy.addQuadCurve(to: CGPoint(x: 33, y: 23), controlPoint: CGPoint(x: 56, y: 18))
                messy.close()
                UIColor(red: 0.28, green: 0.25, blue: 0.23, alpha: 1).setFill()
                messy.fill()
                messy.lineWidth = 2.0
                messy.stroke()
            case .mochi:
                break
            }
        }
    }

    private static func drawFace(ctx: CGContext, face: WokMoodFace, npcID: NPCID?, wearShades: Bool) {
        // Warm rosy cheek blush
        let blushAlpha: CGFloat = (face == .happy || npcID == .sunny || npcID == .mimi) ? 0.46 : 0.24
        ctx.setFillColor(UIColor(red: 0.96, green: 0.52, blue: 0.48, alpha: blushAlpha).cgColor)
        ctx.fillEllipse(in: CGRect(x: 33.5, y: 40, width: 11, height: 6.5))
        ctx.fillEllipse(in: CGRect(x: 67.5, y: 40, width: 11, height: 6.5))

        let leftEyeRect = CGRect(x: 39, y: 31, width: 11, height: 8.5)
        let rightEyeRect = CGRect(x: 62, y: 31, width: 11, height: 8.5)

        if wearShades {
            let leftLens = UIBezierPath(roundedRect: CGRect(x: 36, y: 29, width: 17, height: 11.5), cornerRadius: 3.5)
            let rightLens = UIBezierPath(roundedRect: CGRect(x: 59, y: 29, width: 17, height: 11.5), cornerRadius: 3.5)
            UIColor(red: 0.14, green: 0.14, blue: 0.20, alpha: 1).setFill()
            leftLens.fill(); leftLens.lineWidth = 2.0; leftLens.stroke()
            rightLens.fill(); rightLens.lineWidth = 2.0; rightLens.stroke()

            // Glossy diagonal reflection streaks
            ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.38).cgColor)
            ctx.setLineWidth(1.6)
            ctx.move(to: CGPoint(x: 39, y: 38)); ctx.addLine(to: CGPoint(x: 45, y: 31))
            ctx.move(to: CGPoint(x: 62, y: 38)); ctx.addLine(to: CGPoint(x: 68, y: 31))
            ctx.strokePath()

            ctx.setStrokeColor(inkColor.cgColor)
            ctx.setLineWidth(2.2)
            ctx.move(to: CGPoint(x: 53, y: 34))
            ctx.addLine(to: CGPoint(x: 59, y: 34))
            ctx.strokePath()
        } else {
            // Eye whites
            UIColor.white.setFill()
            let le = UIBezierPath(ovalIn: leftEyeRect)
            let re = UIBezierPath(ovalIn: rightEyeRect)
            inkColor.setStroke()
            le.fill(); le.lineWidth = 1.9; le.stroke()
            re.fill(); re.lineWidth = 1.9; re.stroke()

            // Expressive pupils + tiny white catchlight sparkle!
            inkColor.setFill()
            ctx.fillEllipse(in: CGRect(x: 42.5, y: 32.8, width: 4.8, height: 4.8))
            ctx.fillEllipse(in: CGRect(x: 65.5, y: 32.8, width: 4.8, height: 4.8))

            UIColor.white.setFill()
            ctx.fillEllipse(in: CGRect(x: 43.3, y: 33.4, width: 1.7, height: 1.7))
            ctx.fillEllipse(in: CGRect(x: 66.3, y: 33.4, width: 1.7, height: 1.7))

            // Glasses for Wagie / Bomer
            if npcID == .wagie || npcID == .bomer {
                let lg = UIBezierPath(roundedRect: CGRect(x: 37, y: 29, width: 15, height: 12), cornerRadius: 4)
                let rg = UIBezierPath(roundedRect: CGRect(x: 60, y: 29, width: 15, height: 12), cornerRadius: 4)
                inkColor.setStroke()
                lg.lineWidth = 1.7; lg.stroke()
                rg.lineWidth = 1.7; rg.stroke()
                ctx.setLineWidth(1.7)
                ctx.move(to: CGPoint(x: 52, y: 35))
                ctx.addLine(to: CGPoint(x: 60, y: 35))
                ctx.strokePath()
            }
        }

        // Subtle eyebags for tired / stressed / Dusk / Wagie
        if face == .tired || face == .stressed || npcID == .dusk || npcID == .wagie {
            ctx.setStrokeColor(UIColor(red: 0.48, green: 0.42, blue: 0.46, alpha: 0.78).cgColor)
            ctx.setLineWidth(1.5)
            ctx.addArc(center: CGPoint(x: 44.5, y: 38.5), radius: 5.2, startAngle: 0.25, endAngle: .pi - 0.25, clockwise: false)
            ctx.strokePath()
            ctx.addArc(center: CGPoint(x: 67.5, y: 38.5), radius: 5.2, startAngle: 0.25, endAngle: .pi - 0.25, clockwise: false)
            ctx.strokePath()
        }

        // Eyebrows
        ctx.setStrokeColor(inkColor.cgColor)
        ctx.setLineWidth(2.1)
        ctx.setLineCap(.round)
        switch face {
        case .focused, .smug:
            ctx.move(to: CGPoint(x: 38, y: 26.5)); ctx.addLine(to: CGPoint(x: 50, y: 28.8))
            ctx.move(to: CGPoint(x: 74, y: 26.5)); ctx.addLine(to: CGPoint(x: 62, y: 28.8))
        case .stressed, .tired:
            ctx.move(to: CGPoint(x: 38, y: 29)); ctx.addLine(to: CGPoint(x: 50, y: 26))
            ctx.move(to: CGPoint(x: 74, y: 29)); ctx.addLine(to: CGPoint(x: 62, y: 26))
        default:
            ctx.move(to: CGPoint(x: 39, y: 27)); ctx.addLine(to: CGPoint(x: 50, y: 26.5))
            ctx.move(to: CGPoint(x: 62, y: 26.5)); ctx.addLine(to: CGPoint(x: 73, y: 27))
        }
        ctx.strokePath()

        // Minimal classic storybook nose
        ctx.setLineWidth(1.8)
        ctx.move(to: CGPoint(x: 56, y: 36.5))
        ctx.addLine(to: CGPoint(x: 58, y: 43))
        ctx.addLine(to: CGPoint(x: 54.5, y: 44))
        ctx.strokePath()

        // Mustache for Bomer
        if npcID == .bomer {
            let stache = UIBezierPath(roundedRect: CGRect(x: 45, y: 46, width: 22, height: 6), cornerRadius: 3)
            UIColor(red: 0.56, green: 0.58, blue: 0.62, alpha: 1).setFill()
            stache.fill()
            stache.lineWidth = 1.6
            stache.stroke()
        }

        // Mouth
        ctx.setLineWidth(2.1)
        switch face {
        case .happy, .smug:
            ctx.move(to: CGPoint(x: 46.5, y: 50))
            ctx.addQuadCurve(to: CGPoint(x: 65.5, y: 50), control: CGPoint(x: 56, y: 57.5))
        case .tired:
            ctx.move(to: CGPoint(x: 48.5, y: 53))
            ctx.addLine(to: CGPoint(x: 63.5, y: 53))
        case .stressed:
            ctx.move(to: CGPoint(x: 47, y: 54))
            ctx.addQuadCurve(to: CGPoint(x: 65, y: 54), control: CGPoint(x: 56, y: 48.5))
        case .focused:
            ctx.move(to: CGPoint(x: 49, y: 52))
            ctx.addQuadCurve(to: CGPoint(x: 64, y: 50.5), control: CGPoint(x: 57, y: 53))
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
            drop.lineWidth = 1.4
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
        dome.lineWidth = 2.4
        dome.stroke()

        let cuff = UIBezierPath(roundedRect: CGRect(x: 27, y: 16, width: 58, height: 11), cornerRadius: 5)
        darken(bodyColor, amount: 0.08).setFill()
        cuff.fill()
        cuff.lineWidth = 2.3
        cuff.stroke()

        ctx.setStrokeColor(UIColor.white.withAlphaComponent(0.14).cgColor)
        ctx.setLineWidth(1.2)
        for rx in stride(from: CGFloat(35), to: 77, by: 7) {
            ctx.move(to: CGPoint(x: rx, y: 17))
            ctx.addLine(to: CGPoint(x: rx, y: 26))
        }
        ctx.strokePath()

        let tag = UIBezierPath(roundedRect: CGRect(x: 66, y: 19, width: 10, height: 5), cornerRadius: 2)
        tagColor.setFill()
        tag.fill()
    }

    private static func drawChefHat(ctx: CGContext) {
        let creamWhite = UIColor(red: 0.99, green: 0.98, blue: 0.95, alpha: 1)
        creamWhite.setFill()
        inkColor.setStroke()
        let puffXs: [CGFloat] = [41.0, 56.0, 71.0]
        for cx in puffXs {
            let puff = UIBezierPath(ovalIn: CGRect(x: cx - 12.5, y: 0, width: 25, height: 22))
            puff.fill()
            puff.lineWidth = 2.2
            puff.stroke()
        }
        let band = UIBezierPath(roundedRect: CGRect(x: 33, y: 13, width: 46, height: 11), cornerRadius: 3)
        creamWhite.setFill()
        band.fill()
        band.lineWidth = 2.2
        band.stroke()
    }

    private static func drawHeadband(ctx: CGContext, color: UIColor) {
        let band = UIBezierPath(roundedRect: CGRect(x: 29, y: 18, width: 54, height: 7), cornerRadius: 3.5)
        color.setFill()
        band.fill()
        inkColor.setStroke()
        band.lineWidth = 1.9
        band.stroke()
    }

    private static func drawCap(ctx: CGContext, color: UIColor) {
        let dome = UIBezierPath()
        dome.addArc(withCenter: CGPoint(x: 56, y: 21), radius: 26, startAngle: .pi, endAngle: 0, clockwise: true)
        dome.close()
        color.setFill()
        dome.fill()
        inkColor.setStroke()
        dome.lineWidth = 2.2
        dome.stroke()

        let brim = UIBezierPath(roundedRect: CGRect(x: 48, y: 18, width: 40, height: 6), cornerRadius: 3)
        darken(color, amount: 0.1).setFill()
        brim.fill()
        brim.lineWidth = 2.0
        brim.stroke()
    }

    private static func drawMochiCat(ctx: CGContext, walkPhase: Int) {
        let orange = UIColor(red: 0.96, green: 0.66, blue: 0.34, alpha: 1)
        let deepOrange = UIColor(red: 0.86, green: 0.52, blue: 0.22, alpha: 1)
        let cream = UIColor(red: 0.99, green: 0.95, blue: 0.86, alpha: 1)
        let stripe = UIColor(red: 0.74, green: 0.40, blue: 0.16, alpha: 1)
        let innerEar = UIColor(red: 0.97, green: 0.66, blue: 0.62, alpha: 1)

        // Curled fluffy tail
        let tailLift: CGFloat = (walkPhase == 1 || walkPhase == 3) ? -3.5 : 0
        ctx.setStrokeColor(inkColor.cgColor)
        ctx.setLineWidth(10)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: 20, y: 45))
        ctx.addQuadCurve(to: CGPoint(x: 10, y: 20 + tailLift), control: CGPoint(x: 4, y: 36))
        ctx.strokePath()

        ctx.setStrokeColor(orange.cgColor)
        ctx.setLineWidth(6.5)
        ctx.move(to: CGPoint(x: 20, y: 45))
        ctx.addQuadCurve(to: CGPoint(x: 10, y: 20 + tailLift), control: CGPoint(x: 4, y: 36))
        ctx.strokePath()

        // Chubby tabby loaf body
        let body = UIBezierPath(roundedRect: CGRect(x: 16, y: 30, width: 54, height: 34), cornerRadius: 16)
        orange.setFill()
        body.fill()

        ctx.saveGState()
        body.addClip()
        deepOrange.withAlphaComponent(0.35).setFill()
        ctx.fill(CGRect(x: 16, y: 52, width: 54, height: 14))
        stripe.withAlphaComponent(0.7).setFill()
        for bx in [26.0, 35.0, 44.0] as [CGFloat] {
            ctx.fill(CGRect(x: bx, y: 28, width: 4.5, height: 11))
        }
        ctx.restoreGState()

        inkColor.setStroke()
        body.lineWidth = 2.4
        body.stroke()

        // Cream belly + tucked white paws
        let belly = UIBezierPath(ovalIn: CGRect(x: 34, y: 44, width: 25, height: 17))
        cream.setFill()
        belly.fill()

        for px in [43.0, 56.0] as [CGFloat] {
            let paw = UIBezierPath(ovalIn: CGRect(x: px, y: 57, width: 10, height: 7))
            cream.setFill()
            paw.fill()
            inkColor.setStroke()
            paw.lineWidth = 1.8
            paw.stroke()
        }

        // Head
        let head = UIBezierPath(ovalIn: CGRect(x: 46, y: 15, width: 35, height: 30))
        orange.setFill()
        head.fill()
        inkColor.setStroke()
        head.lineWidth = 2.4
        head.stroke()

        // Ears + pink inner ears
        let catEars: [(CGFloat, CGFloat, CGFloat)] = [(50.0, 54.0, 60.0), (67.0, 74.0, 77.0)]
        for (x0, x1, x2) in catEars {
            let ear = UIBezierPath()
            ear.move(to: CGPoint(x: x0, y: 19))
            ear.addLine(to: CGPoint(x: x1, y: 7))
            ear.addLine(to: CGPoint(x: x2, y: 18))
            ear.close()
            orange.setFill()
            ear.fill()
            ear.lineWidth = 2.1
            ear.stroke()

            let inner = UIBezierPath()
            inner.move(to: CGPoint(x: x0 + 2.5, y: 17))
            inner.addLine(to: CGPoint(x: x1, y: 10.5))
            inner.addLine(to: CGPoint(x: x2 - 2.0, y: 17))
            inner.close()
            innerEar.setFill()
            inner.fill()
        }

        // Forehead stripes
        ctx.setStrokeColor(stripe.cgColor)
        ctx.setLineWidth(1.9)
        ctx.setLineCap(.round)
        for sx in [59.0, 63.5, 68.0] as [CGFloat] {
            ctx.move(to: CGPoint(x: sx, y: 17))
            ctx.addLine(to: CGPoint(x: sx, y: 22.5))
        }
        ctx.strokePath()

        // Cozy rosy cheeks
        ctx.setFillColor(UIColor(red: 0.96, green: 0.50, blue: 0.46, alpha: 0.45).cgColor)
        ctx.fillEllipse(in: CGRect(x: 49, y: 31, width: 7, height: 4.5))
        ctx.fillEllipse(in: CGRect(x: 70, y: 31, width: 7, height: 4.5))

        // Happy cozy eyes + `:3` mouth + whiskers
        inkColor.setFill()
        ctx.fillEllipse(in: CGRect(x: 54, y: 26, width: 4.6, height: 4.6))
        ctx.fillEllipse(in: CGRect(x: 68, y: 26, width: 4.6, height: 4.6))
        UIColor.white.setFill()
        ctx.fillEllipse(in: CGRect(x: 54.8, y: 26.6, width: 1.5, height: 1.5))
        ctx.fillEllipse(in: CGRect(x: 68.8, y: 26.6, width: 1.5, height: 1.5))

        ctx.setStrokeColor(inkColor.cgColor)
        ctx.setLineWidth(1.9)
        ctx.move(to: CGPoint(x: 58, y: 34))
        ctx.addQuadCurve(to: CGPoint(x: 63, y: 34), control: CGPoint(x: 60.5, y: 38))
        ctx.addQuadCurve(to: CGPoint(x: 68, y: 34), control: CGPoint(x: 65.5, y: 38))
        ctx.strokePath()

        // Tiny whiskers
        ctx.setStrokeColor(inkColor.withAlphaComponent(0.6).cgColor)
        ctx.setLineWidth(1.2)
        ctx.move(to: CGPoint(x: 47, y: 31)); ctx.addLine(to: CGPoint(x: 41, y: 30))
        ctx.move(to: CGPoint(x: 47, y: 34)); ctx.addLine(to: CGPoint(x: 41, y: 35))
        ctx.move(to: CGPoint(x: 80, y: 31)); ctx.addLine(to: CGPoint(x: 86, y: 30))
        ctx.move(to: CGPoint(x: 80, y: 34)); ctx.addLine(to: CGPoint(x: 86, y: 35))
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
        let circle = UIBezierPath(ovalIn: rect.insetBy(dx: 3, dy: 3))
        ctx.saveGState()
        circle.addClip()
        let topCol = UIColor(red: 0.99, green: 0.95, blue: 0.87, alpha: 1).cgColor
        let botCol = accent.withAlphaComponent(0.32).cgColor
        let locs: [CGFloat] = [0.0, 1.0]
        if let grad = CGGradient(
            colorsSpace: CGColorSpaceCreateDeviceRGB(),
            colors: [topCol, botCol] as CFArray,
            locations: locs
        ) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: rect.midX, y: rect.minY),
                end: CGPoint(x: rect.midX, y: rect.maxY),
                options: []
            )
        } else {
            accent.withAlphaComponent(0.24).setFill()
            circle.fill()
        }
        ctx.restoreGState()

        inkColor.setStroke()
        circle.lineWidth = 2.8
        circle.stroke()
    }

    private static func darken(_ color: UIColor, amount: CGFloat) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard color.getRed(&r, green: &g, blue: &b, alpha: &a) else { return color }
        return UIColor(
            red: max(0, r - amount),
            green: max(0, g - amount),
            blue: max(0, b - amount),
            alpha: a
        )
    }

    private static func outfitColor(_ outfit: OutfitID) -> UIColor {
        switch outfit {
        case .classicHoodie: return UIColor(red: 0.34, green: 0.45, blue: 0.60, alpha: 1)
        case .doomerBeanie: return UIColor(red: 0.22, green: 0.24, blue: 0.30, alpha: 1)
        case .cafeApron: return UIColor(red: 0.92, green: 0.86, blue: 0.76, alpha: 1)
        case .officeSuit: return UIColor(red: 0.20, green: 0.26, blue: 0.36, alpha: 1)
        case .gymTank: return UIColor(red: 0.86, green: 0.36, blue: 0.28, alpha: 1)
        case .chefMaster: return UIColor(red: 0.97, green: 0.95, blue: 0.91, alpha: 1)
        case .coolShades: return UIColor(red: 0.18, green: 0.17, blue: 0.22, alpha: 1)
        }
    }

    private static func pantsColor(for outfit: OutfitID) -> UIColor {
        switch outfit {
        case .officeSuit: return UIColor(red: 0.16, green: 0.20, blue: 0.29, alpha: 1)
        case .gymTank: return UIColor(red: 0.22, green: 0.24, blue: 0.29, alpha: 1)
        default: return UIColor(red: 0.26, green: 0.32, blue: 0.42, alpha: 1)
        }
    }

    private static func npcPantsColor(_ id: NPCID) -> UIColor {
        switch id {
        case .bomer: return UIColor(red: 0.32, green: 0.28, blue: 0.25, alpha: 1)
        case .mimi: return UIColor(red: 0.24, green: 0.20, blue: 0.30, alpha: 1)
        default: return UIColor(red: 0.23, green: 0.25, blue: 0.32, alpha: 1)
        }
    }

    private static func npcAccentColor(_ id: NPCID) -> UIColor {
        switch id {
        case .dusk: return UIColor(red: 0.24, green: 0.26, blue: 0.34, alpha: 1)
        case .sunny: return UIColor(red: 0.94, green: 0.78, blue: 0.42, alpha: 1)
        case .giga: return UIColor(red: 0.28, green: 0.50, blue: 0.40, alpha: 1)
        case .bomer: return UIColor(red: 0.58, green: 0.46, blue: 0.36, alpha: 1)
        case .mimi: return UIColor(red: 0.76, green: 0.46, blue: 0.74, alpha: 1)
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
