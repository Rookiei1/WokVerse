import XCTest
@testable import WokVerse

@MainActor
final class WokVerseTests: XCTestCase {

    func testInitialStateAndPersistenceRoundTrip() {
        let store = InMemoryGamePersistence()
        let engine = GameEngine(persistence: store)

        XCTAssertEqual(engine.state.day, 1)
        XCTAssertEqual(engine.state.timeSlot, .morning)
        XCTAssertEqual(engine.state.currentLocation, .apartment)
        XCTAssertEqual(engine.state.cash, 140)
        XCTAssertNotNil(store.stored)

        // Reload into a fresh engine instance
        engine.travel(to: .street)
        let reloaded = GameEngine(persistence: store)
        XCTAssertEqual(reloaded.state.currentLocation, .street)
    }

    func testWorkingShiftEarnsCashAndAdvancesTime() {
        let store = InMemoryGamePersistence()
        let engine = GameEngine(persistence: store)
        engine.travel(to: .street)

        let startCash = engine.state.cash
        let startEnergy = engine.state.energy
        let martAction = GameCatalog.actions.first { $0.id == .partTimeMart }!

        let ok = engine.perform(action: martAction)
        XCTAssertTrue(ok)
        XCTAssertGreaterThan(engine.state.cash, startCash)
        XCTAssertLessThan(engine.state.energy, startEnergy)
        XCTAssertEqual(engine.state.timeSlot, .noon)
        XCTAssertEqual(engine.state.shiftsWorked, 1)
    }

    func testSleepAdvancesDayAndWeeklyRentCycle() {
        let store = InMemoryGamePersistence()
        let engine = GameEngine(persistence: store)
        // Give player enough money to pay rent cleanly on Day 7
        engine.completeWokTossMiniGame(score: 30, maxCombo: 8)
        let cashBeforeRent = engine.state.cash
        XCTAssertGreaterThan(cashBeforeRent, engine.state.weeklyRentAmount)

        // Sleep 7 times to trigger Day 7 rent payment
        for _ in 1...7 {
            engine.performSleep()
        }
        XCTAssertEqual(engine.state.day, 8)
        XCTAssertEqual(engine.state.daysRentPaid, 1)
        XCTAssertFalse(engine.state.rentGracePending)
    }

    func testShopUpgradesAndOutfits() {
        let store = InMemoryGamePersistence()
        let engine = GameEngine(persistence: store)

        // Buy item
        XCTAssertTrue(engine.buyItem(.icedLatte))
        XCTAssertEqual(engine.state.inventory[.icedLatte], 2)

        // Buy outfit
        XCTAssertTrue(engine.buyOrEquipOutfit(.doomerBeanie))
        XCTAssertTrue(engine.state.ownedOutfits.contains(.doomerBeanie))
        XCTAssertEqual(engine.state.equippedOutfit, .doomerBeanie)

        // Prerequisite upgrade check: bedLv3 requires bedLv2
        XCTAssertFalse(engine.buyUpgrade(.bedLv3))
    }

    func testNPCGiftFavoriteIncreasesHeartsAndUnlocksBomerDiscount() {
        let store = InMemoryGamePersistence()
        let engine = GameEngine(persistence: store)
        let baseRent = engine.state.weeklyRentAmount

        // Gift Bomer favorite item (freshVeggies) 3 times to reach >= 3 hearts
        engine.completeWokTossMiniGame(score: 25, maxCombo: 5)
        for _ in 0..<3 {
            XCTAssertTrue(engine.buyItem(.freshVeggies))
            XCTAssertTrue(engine.gift(item: .freshVeggies, to: .bomer))
        }
        XCTAssertGreaterThanOrEqual(engine.state.npcHearts(for: .bomer), 3)
        XCTAssertLessThan(engine.state.weeklyRentAmount, baseRent)
    }

    func testWokTossMiniGameUpdatesHighScoreAndCookingXP() {
        let store = InMemoryGamePersistence()
        let engine = GameEngine(persistence: store)
        let initialXP = engine.state.skillXP[.cooking, default: 0]

        engine.completeWokTossMiniGame(score: 18, maxCombo: 6)
        XCTAssertEqual(engine.state.wokTossBestScore, 18)
        XCTAssertGreaterThan(engine.state.skillXP[.cooking, default: 0], initialXP)
        XCTAssertGreaterThan(engine.state.cash, 140)
    }

    func testProceduralWokCharacterRendererProducesImagesAndTextures() {
        for outfit in OutfitID.allCases {
            let portrait = WokCharacterRenderer.playerPortrait(outfit: outfit, face: .happy)
            XCTAssertGreaterThan(portrait.size.width, 0)
            let tex = WokCharacterRenderer.playerTexture(outfit: outfit, face: .neutral, walkPhase: 1)
            XCTAssertGreaterThan(tex.size().width, 0)
        }
        for npc in NPCID.allCases {
            let portrait = WokCharacterRenderer.npcPortrait(id: npc)
            XCTAssertGreaterThan(portrait.size.width, 0)
            let tex = WokCharacterRenderer.npcTexture(id: npc, walkPhase: 0)
            XCTAssertGreaterThan(tex.size().width, 0)
        }
    }

    func testResetLifeRestoresDayOne() {
        let store = InMemoryGamePersistence()
        let engine = GameEngine(persistence: store)
        engine.performSleep()
        engine.travel(to: .rooftop)
        XCTAssertEqual(engine.state.day, 2)

        engine.resetLife()
        XCTAssertEqual(engine.state.day, 1)
        XCTAssertEqual(engine.state.currentLocation, .apartment)
        XCTAssertEqual(engine.state.cash, 140)
    }
}
