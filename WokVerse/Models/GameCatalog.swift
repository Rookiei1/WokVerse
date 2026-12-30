import Foundation

enum GameCatalog {

    // MARK: - NPCs

    static let npcs: [NPCDefinition] = [
        NPCDefinition(id: .dusk, homeLocation: .rooftop, favoriteItem: .icedLatte, worldX: 430, isPet: false),
        NPCDefinition(id: .sunny, homeLocation: .street, favoriteItem: .artisanPastry, worldX: 520, isPet: false),
        NPCDefinition(id: .giga, homeLocation: .street, favoriteItem: .energyDrink, worldX: 790, isPet: false),
        NPCDefinition(id: .bomer, homeLocation: .street, favoriteItem: .freshVeggies, worldX: 225, isPet: false),
        NPCDefinition(id: .mimi, homeLocation: .nightMarket, favoriteItem: .sketchbook, worldX: 600, isPet: false),
        NPCDefinition(id: .wagie, homeLocation: .office, favoriteItem: .icedLatte, worldX: 460, isPet: false),
        NPCDefinition(id: .mochi, homeLocation: .rooftop, favoriteItem: .catTreats, worldX: 210, isPet: true)
    ]

    static func npc(_ id: NPCID) -> NPCDefinition {
        npcs.first { $0.id == id } ?? npcs[0]
    }

    static func npcs(at location: LocationID) -> [NPCDefinition] {
        npcs.filter { $0.homeLocation == location }
    }

    // MARK: - Items

    static let items: [ItemDefinition] = [
        ItemDefinition(id: .instantNoodles, price: 12, hungerDelta: 24, energyDelta: 4, moodDelta: -1, isConsumable: true, iconName: "takeoutbag.and.cup.and.straw.fill"),
        ItemDefinition(id: .freshVeggies, price: 24, hungerDelta: 32, energyDelta: 8, moodDelta: 6, isConsumable: true, iconName: "leaf.fill"),
        ItemDefinition(id: .icedLatte, price: 18, hungerDelta: 6, energyDelta: 24, moodDelta: 10, isConsumable: true, iconName: "cup.and.saucer.fill"),
        ItemDefinition(id: .energyDrink, price: 22, hungerDelta: 2, energyDelta: 36, moodDelta: -3, isConsumable: true, iconName: "bolt.fill"),
        ItemDefinition(id: .artisanPastry, price: 28, hungerDelta: 28, energyDelta: 10, moodDelta: 14, isConsumable: true, iconName: "birthday.cake.fill"),
        ItemDefinition(id: .catTreats, price: 15, hungerDelta: 0, energyDelta: 0, moodDelta: 8, isConsumable: false, iconName: "pawprint.fill"),
        ItemDefinition(id: .vinylRecord, price: 45, hungerDelta: 0, energyDelta: 0, moodDelta: 14, isConsumable: false, iconName: "opticaldisc.fill"),
        ItemDefinition(id: .sketchbook, price: 36, hungerDelta: 0, energyDelta: 0, moodDelta: 12, isConsumable: false, iconName: "paintbrush.pointed.fill")
    ]

    static func item(_ id: ItemID) -> ItemDefinition {
        items.first { $0.id == id } ?? items[0]
    }

    // MARK: - Upgrades & Passive Businesses

    static let upgrades: [UpgradeDefinition] = [
        UpgradeDefinition(id: .bedLv2, price: 190, requires: nil, dailyPassiveIncome: 0, dailyMoodBonus: 3, iconName: "bed.double.fill"),
        UpgradeDefinition(id: .bedLv3, price: 460, requires: .bedLv2, dailyPassiveIncome: 0, dailyMoodBonus: 6, iconName: "cloud.fill"),
        UpgradeDefinition(id: .deskLv2, price: 240, requires: nil, dailyPassiveIncome: 0, dailyMoodBonus: 2, iconName: "desktopcomputer"),
        UpgradeDefinition(id: .deskLv3, price: 580, requires: .deskLv2, dailyPassiveIncome: 25, dailyMoodBonus: 4, iconName: "cpu.fill"),
        UpgradeDefinition(id: .kitchenLv2, price: 210, requires: nil, dailyPassiveIncome: 0, dailyMoodBonus: 3, iconName: "flame.fill"),
        UpgradeDefinition(id: .kitchenLv3, price: 520, requires: .kitchenLv2, dailyPassiveIncome: 0, dailyMoodBonus: 5, iconName: "fork.knife"),
        UpgradeDefinition(id: .plantDecor, price: 85, requires: nil, dailyPassiveIncome: 0, dailyMoodBonus: 4, iconName: "camera.macro"),
        UpgradeDefinition(id: .fairyLights, price: 110, requires: nil, dailyPassiveIncome: 0, dailyMoodBonus: 5, iconName: "sparkles"),
        UpgradeDefinition(id: .vinylPlayer, price: 175, requires: nil, dailyPassiveIncome: 0, dailyMoodBonus: 6, iconName: "hifispeaker.fill"),
        UpgradeDefinition(id: .wokStallLicense, price: 680, requires: .kitchenLv2, dailyPassiveIncome: 65, dailyMoodBonus: 4, iconName: "cart.fill"),
        UpgradeDefinition(id: .indieStudioLease, price: 1150, requires: .deskLv2, dailyPassiveIncome: 110, dailyMoodBonus: 6, iconName: "building.2.fill")
    ]

    static func upgrade(_ id: UpgradeID) -> UpgradeDefinition {
        upgrades.first { $0.id == id } ?? upgrades[0]
    }

    // MARK: - Scene Actions

    static let actions: [GameActionDefinition] = [
        // Apartment
        GameActionDefinition(
            id: .sleep, location: .apartment,
            titleKey: "action.sleep.title", subtitleKey: "action.sleep.sub",
            iconName: "bed.double.fill",
            energyCost: 0, hungerCost: 14, timeAdvance: 0,
            baseCashReward: 0, moodDelta: 12, fameDelta: 0,
            skillType: nil, skillXP: 0, worldTargetX: 115,
            launchesMiniGame: false, requiredUpgrade: nil
        ),
        GameActionDefinition(
            id: .cookMeal, location: .apartment,
            titleKey: "action.cook.title", subtitleKey: "action.cook.sub",
            iconName: "flame.fill",
            energyCost: 10, hungerCost: 0, timeAdvance: 1,
            baseCashReward: 0, moodDelta: 10, fameDelta: 1,
            skillType: .cooking, skillXP: 28, worldTargetX: 430,
            launchesMiniGame: false, requiredUpgrade: nil
        ),
        GameActionDefinition(
            id: .codeSideProject, location: .apartment,
            titleKey: "action.code.title", subtitleKey: "action.code.sub",
            iconName: "laptopcomputer",
            energyCost: 22, hungerCost: 12, timeAdvance: 1,
            baseCashReward: 58, moodDelta: 3, fameDelta: 6,
            skillType: .tech, skillXP: 34, worldTargetX: 280,
            launchesMiniGame: false, requiredUpgrade: nil
        ),
        GameActionDefinition(
            id: .chillDecor, location: .apartment,
            titleKey: "action.chill.title", subtitleKey: "action.chill.sub",
            iconName: "headphones",
            energyCost: -12, hungerCost: 6, timeAdvance: 1,
            baseCashReward: 0, moodDelta: 22, fameDelta: 0,
            skillType: nil, skillXP: 0, worldTargetX: 200,
            launchesMiniGame: false, requiredUpgrade: nil
        ),

        // Wok Street
        GameActionDefinition(
            id: .partTimeMart, location: .street,
            titleKey: "action.mart.title", subtitleKey: "action.mart.sub",
            iconName: "bag.fill",
            energyCost: 24, hungerCost: 14, timeAdvance: 1,
            baseCashReward: 68, moodDelta: -4, fameDelta: 2,
            skillType: .charisma, skillXP: 22, worldTargetX: 210,
            launchesMiniGame: false, requiredUpgrade: nil
        ),
        GameActionDefinition(
            id: .cafeHangout, location: .street,
            titleKey: "action.cafe.title", subtitleKey: "action.cafe.sub",
            iconName: "cup.and.saucer.fill",
            energyCost: -14, hungerCost: -10, timeAdvance: 1,
            baseCashReward: -16, moodDelta: 24, fameDelta: 3,
            skillType: .charisma, skillXP: 28, worldTargetX: 500,
            launchesMiniGame: false, requiredUpgrade: nil
        ),
        GameActionDefinition(
            id: .gymWorkout, location: .street,
            titleKey: "action.gym.title", subtitleKey: "action.gym.sub",
            iconName: "figure.strengthtraining.traditional",
            energyCost: 26, hungerCost: 18, timeAdvance: 1,
            baseCashReward: -10, moodDelta: 16, fameDelta: 2,
            skillType: .fitness, skillXP: 38, worldTargetX: 775,
            launchesMiniGame: false, requiredUpgrade: nil
        ),

        // Tech Office
        GameActionDefinition(
            id: .officeShift, location: .office,
            titleKey: "action.officeShift.title", subtitleKey: "action.officeShift.sub",
            iconName: "briefcase.fill",
            energyCost: 28, hungerCost: 16, timeAdvance: 1,
            baseCashReward: 96, moodDelta: -7, fameDelta: 4,
            skillType: .tech, skillXP: 30, worldTargetX: 285,
            launchesMiniGame: false, requiredUpgrade: nil
        ),
        GameActionDefinition(
            id: .officeOvertime, location: .office,
            titleKey: "action.officeOvertime.title", subtitleKey: "action.officeOvertime.sub",
            iconName: "bolt.badge.clock.fill",
            energyCost: 40, hungerCost: 22, timeAdvance: 2,
            baseCashReward: 165, moodDelta: -15, fameDelta: 8,
            skillType: .tech, skillXP: 48, worldTargetX: 465,
            launchesMiniGame: false, requiredUpgrade: nil
        ),

        // Night Market
        GameActionDefinition(
            id: .nightMarketWokToss, location: .nightMarket,
            titleKey: "action.wokToss.title", subtitleKey: "action.wokToss.sub",
            iconName: "flame.circle.fill",
            energyCost: 22, hungerCost: 12, timeAdvance: 1,
            baseCashReward: 85, moodDelta: 8, fameDelta: 9,
            skillType: .cooking, skillXP: 36, worldTargetX: 260,
            launchesMiniGame: true, requiredUpgrade: nil
        ),
        GameActionDefinition(
            id: .nightMarketQuickStall, location: .nightMarket,
            titleKey: "action.quickStall.title", subtitleKey: "action.quickStall.sub",
            iconName: "dollarsign.circle.fill",
            energyCost: 20, hungerCost: 12, timeAdvance: 1,
            baseCashReward: 78, moodDelta: 4, fameDelta: 5,
            skillType: .cooking, skillXP: 24, worldTargetX: 310,
            launchesMiniGame: false, requiredUpgrade: nil
        ),

        // Rooftop
        GameActionDefinition(
            id: .rooftopReflect, location: .rooftop,
            titleKey: "action.reflect.title", subtitleKey: "action.reflect.sub",
            iconName: "moon.stars.fill",
            energyCost: -8, hungerCost: 6, timeAdvance: 1,
            baseCashReward: 0, moodDelta: 26, fameDelta: 2,
            skillType: .charisma, skillXP: 18, worldTargetX: 390,
            launchesMiniGame: false, requiredUpgrade: nil
        ),
        GameActionDefinition(
            id: .feedMochi, location: .rooftop,
            titleKey: "action.feedMochi.title", subtitleKey: "action.feedMochi.sub",
            iconName: "pawprint.fill",
            energyCost: 4, hungerCost: 2, timeAdvance: 1,
            baseCashReward: 18, moodDelta: 20, fameDelta: 4,
            skillType: .charisma, skillXP: 20, worldTargetX: 210,
            launchesMiniGame: false, requiredUpgrade: nil
        )
    ]

    static func actions(for location: LocationID) -> [GameActionDefinition] {
        actions.filter { $0.location == location }
    }

    // MARK: - Random Slice-of-Life Events

    static let lifeEvents: [LifeEvent] = [
        LifeEvent(
            id: "midnight_thought",
            titleKey: "event.midnight.title",
            bodyKey: "event.midnight.body",
            speakerNPC: .dusk,
            choices: [
                LifeEventChoice(
                    id: "write_idea", labelKey: "event.midnight.c1", outcomeKey: "event.midnight.o1",
                    cashDelta: 0, energyDelta: -6, hungerDelta: 0, moodDelta: 12, fameDelta: 8,
                    skillType: .tech, skillXP: 32
                ),
                LifeEventChoice(
                    id: "sleep_early", labelKey: "event.midnight.c2", outcomeKey: "event.midnight.o2",
                    cashDelta: 0, energyDelta: 18, hungerDelta: 0, moodDelta: 8, fameDelta: 0,
                    skillType: nil, skillXP: 0
                )
            ]
        ),
        LifeEvent(
            id: "wokcoin_tip",
            titleKey: "event.wokcoin.title",
            bodyKey: "event.wokcoin.body",
            speakerNPC: .wagie,
            choices: [
                LifeEventChoice(
                    id: "skip_meme", labelKey: "event.wokcoin.c1", outcomeKey: "event.wokcoin.o1",
                    cashDelta: 25, energyDelta: 0, hungerDelta: 0, moodDelta: 10, fameDelta: 2,
                    skillType: .charisma, skillXP: 18
                ),
                LifeEventChoice(
                    id: "buy_small", labelKey: "event.wokcoin.c2", outcomeKey: "event.wokcoin.o2",
                    cashDelta: -40, energyDelta: 0, hungerDelta: 0, moodDelta: -6, fameDelta: 10,
                    skillType: .tech, skillXP: 24
                )
            ]
        ),
        LifeEvent(
            id: "viral_food_vlog",
            titleKey: "event.vlog.title",
            bodyKey: "event.vlog.body",
            speakerNPC: .mimi,
            choices: [
                LifeEventChoice(
                    id: "extra_flame", labelKey: "event.vlog.c1", outcomeKey: "event.vlog.o1",
                    cashDelta: 110, energyDelta: -10, hungerDelta: -5, moodDelta: 16, fameDelta: 18,
                    skillType: .cooking, skillXP: 36
                ),
                LifeEventChoice(
                    id: "stay_lowkey", labelKey: "event.vlog.c2", outcomeKey: "event.vlog.o2",
                    cashDelta: 45, energyDelta: 4, hungerDelta: 0, moodDelta: 10, fameDelta: 6,
                    skillType: .charisma, skillXP: 15
                )
            ]
        ),
        LifeEvent(
            id: "bomer_discount_deal",
            titleKey: "event.bomer.title",
            bodyKey: "event.bomer.body",
            speakerNPC: .bomer,
            choices: [
                LifeEventChoice(
                    id: "help_fix", labelKey: "event.bomer.c1", outcomeKey: "event.bomer.o1",
                    cashDelta: 85, energyDelta: -14, hungerDelta: -8, moodDelta: 6, fameDelta: 4,
                    skillType: .fitness, skillXP: 25
                ),
                LifeEventChoice(
                    id: "chat_tea", labelKey: "event.bomer.c2", outcomeKey: "event.bomer.o2",
                    cashDelta: 20, energyDelta: 6, hungerDelta: 6, moodDelta: 12, fameDelta: 2,
                    skillType: .charisma, skillXP: 24
                )
            ]
        ),
        LifeEvent(
            id: "mochi_lucky_ticket",
            titleKey: "event.mochi.title",
            bodyKey: "event.mochi.body",
            speakerNPC: .mochi,
            choices: [
                LifeEventChoice(
                    id: "scratch_it", labelKey: "event.mochi.c1", outcomeKey: "event.mochi.o1",
                    cashDelta: 90, energyDelta: 0, hungerDelta: 0, moodDelta: 18, fameDelta: 5,
                    skillType: nil, skillXP: 0
                ),
                LifeEventChoice(
                    id: "buy_cat_feast", labelKey: "event.mochi.c2", outcomeKey: "event.mochi.o2",
                    cashDelta: -15, energyDelta: 8, hungerDelta: 0, moodDelta: 26, fameDelta: 8,
                    skillType: .charisma, skillXP: 30
                )
            ]
        ),
        LifeEvent(
            id: "sunny_coffee_pop",
            titleKey: "event.sunny.title",
            bodyKey: "event.sunny.body",
            speakerNPC: .sunny,
            choices: [
                LifeEventChoice(
                    id: "join_tasting", labelKey: "event.sunny.c1", outcomeKey: "event.sunny.o1",
                    cashDelta: 0, energyDelta: 22, hungerDelta: 14, moodDelta: 18, fameDelta: 5,
                    skillType: .cooking, skillXP: 22
                ),
                LifeEventChoice(
                    id: "help_barista", labelKey: "event.sunny.c2", outcomeKey: "event.sunny.o2",
                    cashDelta: 65, energyDelta: -8, hungerDelta: 6, moodDelta: 14, fameDelta: 6,
                    skillType: .charisma, skillXP: 26
                )
            ]
        ),
        LifeEvent(
            id: "giga_pr_challenge",
            titleKey: "event.giga.title",
            bodyKey: "event.giga.body",
            speakerNPC: .giga,
            choices: [
                LifeEventChoice(
                    id: "push_limits", labelKey: "event.giga.c1", outcomeKey: "event.giga.o1",
                    cashDelta: 40, energyDelta: -16, hungerDelta: -10, moodDelta: 20, fameDelta: 10,
                    skillType: .fitness, skillXP: 45
                ),
                LifeEventChoice(
                    id: "stretch_chill", labelKey: "event.giga.c2", outcomeKey: "event.giga.o2",
                    cashDelta: 0, energyDelta: 10, hungerDelta: 0, moodDelta: 12, fameDelta: 2,
                    skillType: .fitness, skillXP: 18
                )
            ]
        ),
        LifeEvent(
            id: "rainy_alley_busk",
            titleKey: "event.rain.title",
            bodyKey: "event.rain.body",
            speakerNPC: .dusk,
            choices: [
                LifeEventChoice(
                    id: "jam_together", labelKey: "event.rain.c1", outcomeKey: "event.rain.o1",
                    cashDelta: 55, energyDelta: -6, hungerDelta: -4, moodDelta: 24, fameDelta: 12,
                    skillType: .charisma, skillXP: 32
                ),
                LifeEventChoice(
                    id: "share_umbrella", labelKey: "event.rain.c2", outcomeKey: "event.rain.o2",
                    cashDelta: 0, energyDelta: 8, hungerDelta: 0, moodDelta: 18, fameDelta: 4,
                    skillType: nil, skillXP: 0
                )
            ]
        )
    ]
}
