import Foundation
import CoreGraphics

// MARK: - World Locations

enum LocationID: String, CaseIterable, Codable, Identifiable {
    case apartment
    case street
    case office
    case nightMarket
    case rooftop

    var id: String { rawValue }

    var titleKey: String { "loc.\(rawValue).title" }
    var subtitleKey: String { "loc.\(rawValue).subtitle" }

    var iconName: String {
        switch self {
        case .apartment: return "house.fill"
        case .street: return "storefront.fill"
        case .office: return "desktopcomputer"
        case .nightMarket: return "flame.fill"
        case .rooftop: return "moon.stars.fill"
        }
    }

    /// World width in SpriteKit points for 2D flat side-scrolling
    var worldWidth: CGFloat {
        switch self {
        case .apartment: return 540
        case .street: return 960
        case .office: return 680
        case .nightMarket: return 820
        case .rooftop: return 620
        }
    }
}

// MARK: - Time & Day Cycle

enum TimeSlot: Int, CaseIterable, Codable, Comparable {
    case morning = 0
    case noon = 1
    case evening = 2
    case night = 3
    case lateNight = 4

    static func < (lhs: TimeSlot, rhs: TimeSlot) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var clockText: String {
        switch self {
        case .morning: return "08:00"
        case .noon: return "12:30"
        case .evening: return "17:30"
        case .night: return "21:00"
        case .lateNight: return "00:30"
        }
    }

    var titleKey: String {
        switch self {
        case .morning: return "time.morning"
        case .noon: return "time.noon"
        case .evening: return "time.evening"
        case .night: return "time.night"
        case .lateNight: return "time.lateNight"
        }
    }

    var isDark: Bool {
        self == .night || self == .lateNight
    }
}

// MARK: - Original Wok Character Appearance & Expressions

enum WokMoodFace: String, CaseIterable, Codable {
    case neutral
    case happy
    case tired
    case stressed
    case focused
    case smug
}

enum OutfitID: String, CaseIterable, Codable, Identifiable {
    case classicHoodie
    case doomerBeanie
    case cafeApron
    case officeSuit
    case gymTank
    case chefMaster
    case coolShades

    var id: String { rawValue }
    var nameKey: String { "outfit.\(rawValue).name" }
    var descKey: String { "outfit.\(rawValue).desc" }

    var price: Int {
        switch self {
        case .classicHoodie: return 0
        case .doomerBeanie: return 65
        case .cafeApron: return 95
        case .gymTank: return 110
        case .officeSuit: return 180
        case .chefMaster: return 240
        case .coolShades: return 320
        }
    }

    /// Passive bonus applied when worn
    var moodBonus: Int {
        switch self {
        case .coolShades, .chefMaster: return 4
        case .cafeApron, .doomerBeanie: return 2
        default: return 0
        }
    }

    var payMultiplier: Double {
        switch self {
        case .officeSuit: return 1.12
        case .chefMaster: return 1.15
        case .cafeApron: return 1.08
        default: return 1.0
        }
    }
}

// MARK: - Skills

enum SkillType: String, CaseIterable, Codable, Identifiable {
    case cooking
    case tech
    case fitness
    case charisma

    var id: String { rawValue }
    var nameKey: String { "skill.\(rawValue)" }

    var iconName: String {
        switch self {
        case .cooking: return "flame"
        case .tech: return "chevron.left.forwardslash.chevron.right"
        case .fitness: return "figure.strengthtraining.traditional"
        case .charisma: return "sparkles"
        }
    }
}

// MARK: - NPCs

enum NPCID: String, CaseIterable, Codable, Identifiable {
    case dusk
    case sunny
    case giga
    case bomer
    case mimi
    case wagie
    case mochi

    var id: String { rawValue }
    var nameKey: String { "npc.\(rawValue).name" }
    var roleKey: String { "npc.\(rawValue).role" }
    var perkKey: String { "npc.\(rawValue).perk" }
    var line1Key: String { "npc.\(rawValue).line1" }
    var line2Key: String { "npc.\(rawValue).line2" }
    var line3Key: String { "npc.\(rawValue).line3" }
}

struct NPCDefinition: Identifiable {
    let id: NPCID
    let homeLocation: LocationID
    let favoriteItem: ItemID
    let worldX: CGFloat
    let isPet: Bool
}

// MARK: - Shop Items & Room Upgrades

enum ItemID: String, CaseIterable, Codable, Identifiable {
    case instantNoodles
    case freshVeggies
    case icedLatte
    case energyDrink
    case artisanPastry
    case catTreats
    case vinylRecord
    case sketchbook

    var id: String { rawValue }
    var nameKey: String { "item.\(rawValue).name" }
    var descKey: String { "item.\(rawValue).desc" }
}

struct ItemDefinition: Identifiable {
    let id: ItemID
    let price: Int
    let hungerDelta: Int
    let energyDelta: Int
    let moodDelta: Int
    let isConsumable: Bool
    let iconName: String
}

enum UpgradeID: String, CaseIterable, Codable, Identifiable {
    case bedLv2
    case bedLv3
    case deskLv2
    case deskLv3
    case kitchenLv2
    case kitchenLv3
    case plantDecor
    case fairyLights
    case vinylPlayer
    case wokStallLicense
    case indieStudioLease

    var id: String { rawValue }
    var nameKey: String { "upgrade.\(rawValue).name" }
    var descKey: String { "upgrade.\(rawValue).desc" }
}

struct UpgradeDefinition: Identifiable {
    let id: UpgradeID
    let price: Int
    let requires: UpgradeID?
    let dailyPassiveIncome: Int
    let dailyMoodBonus: Int
    let iconName: String
}

// MARK: - Life Progression Stages

enum LifeStage: Int, CaseIterable, Codable, Comparable {
    case basementSurvivor = 0
    case streetRegular = 1
    case sideHustlePro = 2
    case wokBoss = 3
    case wokVerseLegend = 4

    static func < (lhs: LifeStage, rhs: LifeStage) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var titleKey: String {
        switch self {
        case .basementSurvivor: return "stage.basement"
        case .streetRegular: return "stage.street"
        case .sideHustlePro: return "stage.hustle"
        case .wokBoss: return "stage.boss"
        case .wokVerseLegend: return "stage.legend"
        }
    }
}

// MARK: - Actions

enum ActionKind: String, Codable {
    case sleep
    case cookMeal
    case codeSideProject
    case chillDecor
    case partTimeMart
    case cafeHangout
    case gymWorkout
    case officeShift
    case officeOvertime
    case nightMarketWokToss
    case nightMarketQuickStall
    case rooftopReflect
    case feedMochi
}

struct GameActionDefinition: Identifiable {
    let id: ActionKind
    let location: LocationID
    let titleKey: String
    let subtitleKey: String
    let iconName: String
    let energyCost: Int
    let hungerCost: Int
    let timeAdvance: Int
    let baseCashReward: Int
    let moodDelta: Int
    let fameDelta: Int
    let skillType: SkillType?
    let skillXP: Int
    let worldTargetX: CGFloat
    let launchesMiniGame: Bool
    let requiredUpgrade: UpgradeID?
}

// MARK: - Interactive Slice-of-Life Events

struct LifeEventChoice: Identifiable, Codable, Equatable {
    let id: String
    let labelKey: String
    let outcomeKey: String
    let cashDelta: Int
    let energyDelta: Int
    let hungerDelta: Int
    let moodDelta: Int
    let fameDelta: Int
    let skillType: SkillType?
    let skillXP: Int
}

struct LifeEvent: Identifiable, Codable, Equatable {
    let id: String
    let titleKey: String
    let bodyKey: String
    let speakerNPC: NPCID?
    let choices: [LifeEventChoice]
}

// MARK: - Journal & Toast Feedback

struct JournalEntry: Identifiable, Codable, Equatable {
    let id: UUID
    let day: Int
    let timeText: String
    let message: String

    init(id: UUID = UUID(), day: Int, timeText: String, message: String) {
        self.id = id
        self.day = day
        self.timeText = timeText
        self.message = message
    }
}

struct FloatingFeedback: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let isPositive: Bool
    let worldX: CGFloat
}

// MARK: - Persistent Game State

struct GameState: Codable, Equatable {
    var version: Int = 1
    var playerName: String = "Wok"
    var day: Int = 1
    var timeSlot: TimeSlot = .morning
    var currentLocation: LocationID = .apartment

    // Core Vitals (0...100)
    var energy: Int = 88
    var hunger: Int = 82
    var mood: Int = 72
    var cash: Int = 140
    var fame: Int = 5

    // Progression
    var totalEarned: Int = 140
    var daysRentPaid: Int = 0
    var wokTossBestScore: Int = 0
    var mealsCooked: Int = 0
    var shiftsWorked: Int = 0
    var rentGracePending: Bool = false

    // Appearance
    var equippedOutfit: OutfitID = .classicHoodie
    var ownedOutfits: Set<OutfitID> = [.classicHoodie]

    // Skills (XP; 100 XP per level up to Level 10)
    var skillXP: [SkillType: Int] = [
        .cooking: 10,
        .tech: 10,
        .fitness: 10,
        .charisma: 10
    ]

    // Inventory & Upgrades
    var inventory: [ItemID: Int] = [
        .instantNoodles: 2,
        .icedLatte: 1
    ]
    var ownedUpgrades: Set<UpgradeID> = []

    // Relationships (0...100 affinity; every 20 = 1 heart, max 5 hearts)
    var npcAffinity: [NPCID: Int] = [
        .dusk: 15,
        .sunny: 15,
        .giga: 10,
        .bomer: 10,
        .mimi: 10,
        .wagie: 15,
        .mochi: 20
    ]
    var npcTalkedToday: Set<NPCID> = []

    // Journal (keep latest 40)
    var journal: [JournalEntry] = []

    // Computed Helpers
    func skillLevel(for skill: SkillType) -> Int {
        let xp = skillXP[skill, default: 0]
        return min(10, max(1, (xp / 100) + 1))
    }

    func skillProgress(for skill: SkillType) -> Double {
        let xp = skillXP[skill, default: 0]
        if skillLevel(for: skill) >= 10 { return 1.0 }
        return Double(xp % 100) / 100.0
    }

    func npcHearts(for npc: NPCID) -> Int {
        let val = npcAffinity[npc, default: 0]
        return min(5, max(0, val / 20))
    }

    var currentMoodFace: WokMoodFace {
        if energy <= 24 { return .tired }
        if mood <= 28 || rentGracePending { return .stressed }
        if equippedOutfit == .coolShades && mood >= 60 { return .smug }
        if mood >= 78 { return .happy }
        if currentLocation == .office || currentLocation == .nightMarket { return .focused }
        return .neutral
    }

    var bedLevel: Int {
        if ownedUpgrades.contains(.bedLv3) { return 3 }
        if ownedUpgrades.contains(.bedLv2) { return 2 }
        return 1
    }

    var deskLevel: Int {
        if ownedUpgrades.contains(.deskLv3) { return 3 }
        if ownedUpgrades.contains(.deskLv2) { return 2 }
        return 1
    }

    var kitchenLevel: Int {
        if ownedUpgrades.contains(.kitchenLv3) { return 3 }
        if ownedUpgrades.contains(.kitchenLv2) { return 2 }
        return 1
    }

    var weeklyRentAmount: Int {
        let base = 240 + (bedLevel - 1) * 45 + (ownedUpgrades.contains(.indieStudioLease) ? 90 : 0)
        if npcHearts(for: .bomer) >= 3 {
            return Int(Double(base) * 0.85)
        }
        return base
    }

    var daysUntilRent: Int {
        let rem = day % 7
        return rem == 0 ? 0 : (7 - rem)
    }

    var lifeStage: LifeStage {
        let skillSum = SkillType.allCases.reduce(0) { $0 + skillLevel(for: $1) }
        if cash >= 3000 && fame >= 120 && ownedUpgrades.contains(.indieStudioLease) && ownedUpgrades.contains(.wokStallLicense) {
            return .wokVerseLegend
        }
        if ownedUpgrades.contains(.wokStallLicense) || ownedUpgrades.contains(.indieStudioLease) || cash >= 1400 {
            return .wokBoss
        }
        if totalEarned >= 900 || skillSum >= 12 || fame >= 45 {
            return .sideHustlePro
        }
        if day >= 5 || totalEarned >= 400 || shiftsWorked >= 4 {
            return .streetRegular
        }
        return .basementSurvivor
    }

    var dailyPassiveIncome: Int {
        GameCatalog.upgrades
            .filter { ownedUpgrades.contains($0.id) }
            .reduce(0) { $0 + $1.dailyPassiveIncome }
    }

    var dailyDecorMoodBonus: Int {
        GameCatalog.upgrades
            .filter { ownedUpgrades.contains($0.id) }
            .reduce(0) { $0 + $1.dailyMoodBonus }
    }
}
