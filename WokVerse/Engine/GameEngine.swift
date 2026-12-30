import Foundation
import CoreGraphics
import Combine

// MARK: - Persistence Protocol

protocol GameStatePersisting {
    func load() -> GameState?
    func save(_ state: GameState)
    func clear()
}

final class FileGamePersistence: GameStatePersisting {
    private let fileURL: URL

    init(filename: String = "wokverse_save_v1.json") {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        self.fileURL = dir.appendingPathComponent(filename)
    }

    func load() -> GameState? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(GameState.self, from: data)
    }

    func save(_ state: GameState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    func clear() {
        try? FileManager.default.removeItem(at: fileURL)
    }
}

final class InMemoryGamePersistence: GameStatePersisting {
    var stored: GameState?
    func load() -> GameState? { stored }
    func save(_ state: GameState) { stored = state }
    func clear() { stored = nil }
}

// MARK: - World Bridge Delegate

@MainActor
protocol WokWorldCommandHandler: AnyObject {
    func transitionToLocation(_ location: LocationID, state: GameState)
    func movePlayerTo(x: CGFloat, actionHint: String?)
    func refreshVisualState(_ state: GameState)
    func showSpeechBubble(text: String, forNPC npc: NPCID?)
    func spawnFeedbackPopup(text: String, positive: Bool, atX: CGFloat?)
    func startWokTossMiniGame()
}

// MARK: - Main Life-Sim Game Engine

@MainActor
final class GameEngine: ObservableObject {
    @Published private(set) var state: GameState
    @Published var activeEvent: LifeEvent?
    @Published var activeNPC: NPCID?
    @Published var isPlayingWokToss: Bool = false
    @Published var lastBannerText: String?
    @Published var lastBannerPositive: Bool = true
    @Published var soundEnabled: Bool {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: "wokverse.soundEnabled") }
    }

    weak var worldHandler: WokWorldCommandHandler?
    private let persistence: GameStatePersisting
    private var eventCooldown: Int = 1

    init(persistence: GameStatePersisting = FileGamePersistence()) {
        self.persistence = persistence
        if UserDefaults.standard.object(forKey: "wokverse.soundEnabled") == nil {
            self.soundEnabled = true
        } else {
            self.soundEnabled = UserDefaults.standard.bool(forKey: "wokverse.soundEnabled")
        }

        if let saved = persistence.load() {
            self.state = saved
        } else {
            var initial = GameState()
            initial.journal.append(
                JournalEntry(day: 1, timeText: TimeSlot.morning.clockText, message: L10n.tr("journal.welcome"))
            )
            self.state = initial
            persistence.save(initial)
        }
    }

    // MARK: - Navigation

    func travel(to location: LocationID) {
        guard location != state.currentLocation else { return }
        state.currentLocation = location
        activeNPC = nil
        persist()
        worldHandler?.transitionToLocation(location, state: state)
        SoundEffectsService.shared.playTap(enabled: soundEnabled)
    }

    // MARK: - Execute Scene Action

    @discardableResult
    func perform(action: GameActionDefinition) -> Bool {
        if let req = action.requiredUpgrade, !state.ownedUpgrades.contains(req) {
            emitBanner(L10n.tr("banner.upgradeRequired"), positive: false)
            return false
        }

        if action.energyCost > 0 && state.energy < action.energyCost {
            emitBanner(L10n.tr("banner.lowEnergy"), positive: false)
            worldHandler?.showSpeechBubble(text: L10n.tr("bubble.needSleep"), forNPC: nil)
            return false
        }

        if action.baseCashReward < 0 && state.cash < abs(action.baseCashReward) {
            emitBanner(L10n.tr("banner.notEnoughCash"), positive: false)
            return false
        }

        if action.launchesMiniGame {
            worldHandler?.movePlayerTo(x: action.worldTargetX, actionHint: L10n.tr(action.titleKey))
            isPlayingWokToss = true
            worldHandler?.startWokTossMiniGame()
            SoundEffectsService.shared.playSizzle(enabled: soundEnabled)
            return true
        }

        if action.id == .sleep {
            performSleep()
            return true
        }

        // Move character visually in 2D scene
        worldHandler?.movePlayerTo(x: action.worldTargetX, actionHint: L10n.tr(action.titleKey))

        // Calculate scaled cash & XP rewards
        var cashDelta = action.baseCashReward
        if cashDelta > 0 {
            let skillBonus: Double
            if let skill = action.skillType {
                skillBonus = 1.0 + Double(state.skillLevel(for: skill) - 1) * 0.14
            } else {
                skillBonus = 1.0
            }
            let deskBonus = (action.id == .codeSideProject) ? (1.0 + Double(state.deskLevel - 1) * 0.25) : 1.0
            let moodFactor = state.mood >= 70 ? 1.1 : (state.mood <= 25 ? 0.85 : 1.0)
            let outfitFactor = state.equippedOutfit.payMultiplier
            cashDelta = Int((Double(cashDelta) * skillBonus * deskBonus * moodFactor * outfitFactor).rounded())
        }

        // Fitness reduces stamina drain slightly
        let fitnessSavings = action.energyCost > 10 ? min(6, state.skillLevel(for: .fitness) - 1) : 0
        let actualEnergyDelta = action.energyCost > 0 ? -(action.energyCost - fitnessSavings) : -action.energyCost

        var actualHungerDelta = -action.hungerCost
        if action.id == .cookMeal {
            actualHungerDelta = 34 + (state.kitchenLevel - 1) * 12 + state.skillLevel(for: .cooking) * 2
            state.mealsCooked += 1
        }

        if action.id == .partTimeMart || action.id == .officeShift || action.id == .officeOvertime || action.id == .nightMarketQuickStall {
            state.shiftsWorked += 1
        }

        var moodDelta = action.moodDelta + state.equippedOutfit.moodBonus
        if action.id == .feedMochi {
            addAffinity(npc: .mochi, delta: 12)
        }
        if action.id == .cafeHangout {
            addAffinity(npc: .sunny, delta: 8)
        }
        if action.id == .gymWorkout {
            addAffinity(npc: .giga, delta: 8)
        }
        if action.id == .rooftopReflect {
            addAffinity(npc: .dusk, delta: 8)
        }
        if action.id == .officeShift || action.id == .officeOvertime {
            addAffinity(npc: .wagie, delta: 5)
        }
        if state.npcHearts(for: .giga) >= 3 && action.id == .gymWorkout {
            moodDelta += 5
        }

        var fameDelta = action.fameDelta
        if state.npcHearts(for: .mimi) >= 3 && fameDelta > 0 {
            fameDelta = Int((Double(fameDelta) * 1.4).rounded())
        }

        applyStatDeltas(
            cash: cashDelta,
            energy: actualEnergyDelta,
            hunger: actualHungerDelta,
            mood: moodDelta,
            fame: fameDelta
        )

        if let skill = action.skillType, action.skillXP > 0 {
            addSkillXP(skill, amount: action.skillXP)
        }

        // Visual feedback & SFX
        let popupText: String
        if cashDelta > 0 {
            popupText = "+$\(cashDelta)"
            SoundEffectsService.shared.playCoin(enabled: soundEnabled)
        } else if cashDelta < 0 {
            popupText = "-$\(abs(cashDelta))"
            SoundEffectsService.shared.playTap(enabled: soundEnabled)
        } else if actualHungerDelta > 0 {
            popupText = "+\(actualHungerDelta) 🍜"
            SoundEffectsService.shared.playSuccess(enabled: soundEnabled)
        } else {
            popupText = "+\(max(1, moodDelta)) ✨"
            SoundEffectsService.shared.playSuccess(enabled: soundEnabled)
        }

        worldHandler?.spawnFeedbackPopup(text: popupText, positive: cashDelta >= 0, atX: action.worldTargetX)
        emitBanner("\(L10n.tr(action.titleKey)) · \(popupText)", positive: true)
        logJournal("\(L10n.tr(action.titleKey)) (\(popupText))")

        advanceTime(by: action.timeAdvance)
        maybeTriggerLifeEvent()
        worldHandler?.refreshVisualState(state)
        persist()
        return true
    }

    // MARK: - Wok Toss Mini-Game Completion

    func completeWokTossMiniGame(score: Int, maxCombo: Int) {
        isPlayingWokToss = false
        let skillMult = 1.0 + Double(state.skillLevel(for: .cooking) - 1) * 0.14
        let stallMult = state.ownedUpgrades.contains(.wokStallLicense) ? 1.35 : 1.0
        let earned = max(45, Int((Double(55 + score * 9 + maxCombo * 6) * skillMult * stallMult * state.equippedOutfit.payMultiplier).rounded()))
        let fameGain = max(4, score / 2 + (maxCombo >= 5 ? 6 : 0))
        let xpGain = 24 + min(45, score * 3)

        if score > state.wokTossBestScore {
            state.wokTossBestScore = score
        }
        state.mealsCooked += 1
        state.shiftsWorked += 1

        applyStatDeltas(cash: earned, energy: -20, hunger: -10, mood: 14, fame: fameGain)
        addSkillXP(.cooking, amount: xpGain)
        addAffinity(npc: .mimi, delta: 6)

        let msg = L10n.format("banner.wokTossResult", score, earned)
        emitBanner(msg, positive: true)
        worldHandler?.spawnFeedbackPopup(text: "+$\(earned) 🔥", positive: true, atX: 260)
        logJournal(msg)
        SoundEffectsService.shared.playLevelUp(enabled: soundEnabled)

        advanceTime(by: 1)
        worldHandler?.refreshVisualState(state)
        persist()
    }

    func cancelWokTossMiniGame() {
        isPlayingWokToss = false
        worldHandler?.refreshVisualState(state)
    }

    // MARK: - Sleep & New Day / Rent Cycle

    func performSleep() {
        worldHandler?.movePlayerTo(x: 115, actionHint: L10n.tr("action.sleep.title"))

        let energyRecovery = 72 + (state.bedLevel - 1) * 14
        let sunnyBonus = state.npcHearts(for: .sunny) >= 3 ? 8 : 0
        let passive = state.dailyPassiveIncome
        let decorMood = state.dailyDecorMoodBonus

        state.day += 1
        state.timeSlot = .morning
        state.npcTalkedToday.removeAll()

        state.energy = clampVital(max(state.energy + energyRecovery + sunnyBonus, 78 + (state.bedLevel - 1) * 10))
        state.hunger = clampVital(state.hunger - 16)
        state.mood = clampVital(state.mood + 8 + decorMood)

        if passive > 0 {
            state.cash += passive
            state.totalEarned += passive
            logJournal(L10n.format("journal.passiveIncome", passive))
        }

        // Weekly Rent check on Day 7, 14, 21...
        if state.day > 1 && (state.day - 1) % 7 == 0 {
            let rent = state.weeklyRentAmount
            if state.cash >= rent {
                state.cash -= rent
                state.daysRentPaid += 1
                state.rentGracePending = false
                addAffinity(npc: .bomer, delta: 8)
                let rentMsg = L10n.format("journal.rentPaid", rent)
                logJournal(rentMsg)
                emitBanner(rentMsg, positive: true)
            } else {
                // Cozy non-punishing grace mode: Bomer takes partial and reminds you kindly
                let paid = max(0, state.cash / 2)
                state.cash -= paid
                state.rentGracePending = true
                state.mood = clampVital(state.mood - 12)
                let graceMsg = L10n.format("journal.rentGrace", rent, paid)
                logJournal(graceMsg)
                emitBanner(graceMsg, positive: false)
            }
        } else {
            let morningMsg = L10n.format("banner.newDay", state.day)
            emitBanner(morningMsg, positive: true)
            logJournal(morningMsg)
        }

        SoundEffectsService.shared.playSuccess(enabled: soundEnabled)
        worldHandler?.spawnFeedbackPopup(text: "Zzz… ☀️", positive: true, atX: 115)
        worldHandler?.refreshVisualState(state)
        persist()
    }

    // MARK: - NPC Interaction

    func interactWithNPC(_ npcID: NPCID) {
        activeNPC = npcID
        let def = GameCatalog.npc(npcID)
        worldHandler?.movePlayerTo(x: max(60, def.worldX - 58), actionHint: nil)

        let line = npcDialogue(for: npcID)
        worldHandler?.showSpeechBubble(text: line, forNPC: npcID)

        if !state.npcTalkedToday.contains(npcID) {
            state.npcTalkedToday.insert(npcID)
            addAffinity(npc: npcID, delta: 7)
            applyStatDeltas(cash: 0, energy: 0, hunger: 0, mood: 6, fame: 1)
            addSkillXP(.charisma, amount: 12)
            worldHandler?.spawnFeedbackPopup(text: "❤️ +7", positive: true, atX: def.worldX)
            SoundEffectsService.shared.playSuccess(enabled: soundEnabled)
            persist()
        } else {
            SoundEffectsService.shared.playTap(enabled: soundEnabled)
        }
        worldHandler?.refreshVisualState(state)
    }

    func npcDialogue(for npcID: NPCID) -> String {
        let hearts = state.npcHearts(for: npcID)
        if hearts >= 4 { return L10n.tr(npcID.line3Key) }
        if hearts >= 2 { return L10n.tr(npcID.line2Key) }
        return L10n.tr(npcID.line1Key)
    }

    @discardableResult
    func gift(item: ItemID, to npcID: NPCID) -> Bool {
        let count = state.inventory[item, default: 0]
        guard count > 0 else {
            emitBanner(L10n.tr("banner.noItemInBag"), positive: false)
            return false
        }
        state.inventory[item] = count - 1
        let def = GameCatalog.npc(npcID)
        let isFav = (def.favoriteItem == item)
        let gain = isFav ? 22 : 10
        addAffinity(npc: npcID, delta: gain)
        applyStatDeltas(cash: 0, energy: 0, hunger: 0, mood: isFav ? 12 : 6, fame: isFav ? 3 : 1)
        addSkillXP(.charisma, amount: isFav ? 24 : 12)

        let msg = isFav
            ? L10n.format("banner.giftFavorite", L10n.tr(npcID.nameKey), gain)
            : L10n.format("banner.giftNormal", L10n.tr(npcID.nameKey), gain)
        emitBanner(msg, positive: true)
        worldHandler?.showSpeechBubble(text: isFav ? "✨ \(L10n.tr("bubble.lovedGift"))" : L10n.tr("bubble.thanksGift"), forNPC: npcID)
        worldHandler?.spawnFeedbackPopup(text: "❤️ +\(gain)", positive: true, atX: def.worldX)
        SoundEffectsService.shared.playLevelUp(enabled: soundEnabled)
        persist()
        return true
    }

    // MARK: - Shop, Inventory, Outfits & Upgrades

    @discardableResult
    func buyItem(_ itemID: ItemID) -> Bool {
        let def = GameCatalog.item(itemID)
        guard state.cash >= def.price else {
            emitBanner(L10n.tr("banner.notEnoughCash"), positive: false)
            return false
        }
        state.cash -= def.price
        state.inventory[itemID, default: 0] += 1
        emitBanner(L10n.format("banner.bought", L10n.tr(itemID.nameKey)), positive: true)
        SoundEffectsService.shared.playCoin(enabled: soundEnabled)
        persist()
        return true
    }

    @discardableResult
    func consumeItem(_ itemID: ItemID) -> Bool {
        let def = GameCatalog.item(itemID)
        guard def.isConsumable else { return false }
        let count = state.inventory[itemID, default: 0]
        guard count > 0 else { return false }

        state.inventory[itemID] = count - 1
        applyStatDeltas(cash: 0, energy: def.energyDelta, hunger: def.hungerDelta, mood: def.moodDelta, fame: 0)
        emitBanner(L10n.format("banner.usedItem", L10n.tr(itemID.nameKey)), positive: true)
        worldHandler?.spawnFeedbackPopup(text: "+\(max(def.hungerDelta, def.energyDelta))", positive: true, atX: nil)
        SoundEffectsService.shared.playSuccess(enabled: soundEnabled)
        worldHandler?.refreshVisualState(state)
        persist()
        return true
    }

    @discardableResult
    func buyOrEquipOutfit(_ outfit: OutfitID) -> Bool {
        if state.ownedOutfits.contains(outfit) {
            state.equippedOutfit = outfit
            emitBanner(L10n.format("banner.equipped", L10n.tr(outfit.nameKey)), positive: true)
            SoundEffectsService.shared.playTap(enabled: soundEnabled)
            worldHandler?.refreshVisualState(state)
            persist()
            return true
        }
        guard state.cash >= outfit.price else {
            emitBanner(L10n.tr("banner.notEnoughCash"), positive: false)
            return false
        }
        state.cash -= outfit.price
        state.ownedOutfits.insert(outfit)
        state.equippedOutfit = outfit
        applyStatDeltas(cash: 0, energy: 0, hunger: 0, mood: 10, fame: 4)
        emitBanner(L10n.format("banner.bought", L10n.tr(outfit.nameKey)), positive: true)
        logJournal(L10n.format("journal.newOutfit", L10n.tr(outfit.nameKey)))
        SoundEffectsService.shared.playLevelUp(enabled: soundEnabled)
        worldHandler?.refreshVisualState(state)
        persist()
        return true
    }

    @discardableResult
    func buyUpgrade(_ upgradeID: UpgradeID) -> Bool {
        guard !state.ownedUpgrades.contains(upgradeID) else { return false }
        let def = GameCatalog.upgrade(upgradeID)
        if let req = def.requires, !state.ownedUpgrades.contains(req) {
            emitBanner(L10n.tr("banner.upgradeRequired"), positive: false)
            return false
        }
        guard state.cash >= def.price else {
            emitBanner(L10n.tr("banner.notEnoughCash"), positive: false)
            return false
        }
        state.cash -= def.price
        state.ownedUpgrades.insert(upgradeID)
        applyStatDeltas(cash: 0, energy: 0, hunger: 0, mood: 14, fame: 8)
        let msg = L10n.format("banner.bought", L10n.tr(upgradeID.nameKey))
        emitBanner(msg, positive: true)
        logJournal(msg)
        SoundEffectsService.shared.playLevelUp(enabled: soundEnabled)
        worldHandler?.refreshVisualState(state)
        persist()
        return true
    }

    // MARK: - Random Life Events

    func resolveEvent(choice: LifeEventChoice) {
        guard let event = activeEvent else { return }
        applyStatDeltas(
            cash: choice.cashDelta,
            energy: choice.energyDelta,
            hunger: choice.hungerDelta,
            mood: choice.moodDelta,
            fame: choice.fameDelta
        )
        if let skill = choice.skillType, choice.skillXP > 0 {
            addSkillXP(skill, amount: choice.skillXP)
        }
        if let npc = event.speakerNPC {
            addAffinity(npc: npc, delta: 6)
        }
        let outcome = L10n.tr(choice.outcomeKey)
        emitBanner(outcome, positive: choice.cashDelta >= 0 && choice.moodDelta >= 0)
        logJournal(outcome)
        activeEvent = nil
        SoundEffectsService.shared.playSuccess(enabled: soundEnabled)
        worldHandler?.refreshVisualState(state)
        persist()
    }

    func updatePlayerName(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        state.playerName = String(trimmed.prefix(16))
        persist()
    }

    func resetLife() {
        persistence.clear()
        var fresh = GameState()
        fresh.journal.append(
            JournalEntry(day: 1, timeText: TimeSlot.morning.clockText, message: L10n.tr("journal.welcome"))
        )
        state = fresh
        activeEvent = nil
        activeNPC = nil
        isPlayingWokToss = false
        eventCooldown = 1
        persist()
        worldHandler?.transitionToLocation(.apartment, state: state)
        emitBanner(L10n.tr("banner.newLifeStarted"), positive: true)
    }

    // MARK: - Internal Helpers

    private func advanceTime(by steps: Int) {
        guard steps > 0 else { return }
        let nextRaw = state.timeSlot.rawValue + steps
        if nextRaw >= TimeSlot.allCases.count {
            // Stay at lateNight and gently nudge player to rest
            state.timeSlot = .lateNight
            if state.energy <= 18 {
                worldHandler?.showSpeechBubble(text: L10n.tr("bubble.lateNightTired"), forNPC: nil)
            }
        } else if let slot = TimeSlot(rawValue: nextRaw) {
            state.timeSlot = slot
        }
    }

    private func maybeTriggerLifeEvent() {
        guard activeEvent == nil else { return }
        if eventCooldown > 0 {
            eventCooldown -= 1
            return
        }
        // ~35% chance after cooldown expires
        if Int.random(in: 0..<100) < 35 {
            activeEvent = GameCatalog.lifeEvents.randomElement()
            eventCooldown = 2
        }
    }

    private func applyStatDeltas(cash: Int, energy: Int, hunger: Int, mood: Int, fame: Int) {
        let previousStage = state.lifeStage
        state.cash = max(0, state.cash + cash)
        if cash > 0 { state.totalEarned += cash }
        state.energy = clampVital(state.energy + energy)
        state.hunger = clampVital(state.hunger + hunger)
        state.mood = clampVital(state.mood + mood)
        state.fame = max(0, state.fame + fame)

        // Hungry penalty on mood
        if state.hunger <= 15 {
            state.mood = clampVital(state.mood - 6)
        }

        if state.lifeStage > previousStage {
            let promo = L10n.format("journal.stageUp", L10n.tr(state.lifeStage.titleKey))
            logJournal(promo)
            emitBanner(promo, positive: true)
            SoundEffectsService.shared.playLevelUp(enabled: soundEnabled)
        }
    }

    private func addSkillXP(_ skill: SkillType, amount: Int) {
        let before = state.skillLevel(for: skill)
        state.skillXP[skill, default: 0] = min(999, state.skillXP[skill, default: 0] + amount)
        let after = state.skillLevel(for: skill)
        if after > before {
            let msg = L10n.format("journal.skillUp", L10n.tr(skill.nameKey), after)
            logJournal(msg)
            emitBanner(msg, positive: true)
        }
    }

    private func addAffinity(npc: NPCID, delta: Int) {
        state.npcAffinity[npc, default: 0] = min(100, max(0, state.npcAffinity[npc, default: 0] + delta))
    }

    private func clampVital(_ value: Int) -> Int {
        min(100, max(0, value))
    }

    private func emitBanner(_ text: String, positive: Bool) {
        lastBannerText = text
        lastBannerPositive = positive
    }

    private func logJournal(_ text: String) {
        state.journal.insert(
            JournalEntry(day: state.day, timeText: state.timeSlot.clockText, message: text),
            at: 0
        )
        if state.journal.count > 40 {
            state.journal = Array(state.journal.prefix(40))
        }
    }

    private func persist() {
        persistence.save(state)
    }
}
