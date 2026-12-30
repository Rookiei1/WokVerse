import SwiftUI

// MARK: - 1. Shop, Room Upgrades & Outfits Sheet

struct ShopUpgradesSheet: View {
    @ObservedObject var engine: GameEngine
    @Environment(\.dismiss) private var dismiss
    @State private var segment = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("", selection: $segment) {
                    Text(L10n.tr("shop.tab.items")).tag(0)
                    Text(L10n.tr("shop.tab.upgrades")).tag(1)
                    Text(L10n.tr("shop.tab.outfits")).tag(2)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                List {
                    if segment == 0 {
                        ForEach(GameCatalog.items) { item in
                            HStack(spacing: 12) {
                                Image(systemName: item.iconName)
                                    .font(.title3)
                                    .foregroundStyle(.orange)
                                    .frame(width: 30)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.tr(item.id.nameKey)).font(.subheadline.bold())
                                    Text(L10n.tr(item.id.descKey)).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("$\(item.price)") {
                                    engine.buyItem(item.id)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(engine.state.cash >= item.price ? .orange : .gray)
                                .disabled(engine.state.cash < item.price)
                            }
                        }
                    } else if segment == 1 {
                        ForEach(GameCatalog.upgrades) { upg in
                            let owned = engine.state.ownedUpgrades.contains(upg.id)
                            let reqMet = upg.requires == nil || engine.state.ownedUpgrades.contains(upg.requires!)
                            HStack(spacing: 12) {
                                Image(systemName: upg.iconName)
                                    .font(.title3)
                                    .foregroundStyle(owned ? .green : .indigo)
                                    .frame(width: 30)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.tr(upg.id.nameKey)).font(.subheadline.bold())
                                    Text(L10n.tr(upg.id.descKey)).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if owned {
                                    Text(L10n.tr("common.owned"))
                                        .font(.caption.bold())
                                        .foregroundStyle(.green)
                                } else {
                                    Button("$\(upg.price)") {
                                        engine.buyUpgrade(upg.id)
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint((reqMet && engine.state.cash >= upg.price) ? .orange : .gray)
                                    .disabled(!reqMet || engine.state.cash < upg.price)
                                }
                            }
                        }
                    } else {
                        ForEach(OutfitID.allCases) { outfit in
                            let owned = engine.state.ownedOutfits.contains(outfit)
                            let equipped = engine.state.equippedOutfit == outfit
                            HStack(spacing: 12) {
                                Image(uiImage: WokCharacterRenderer.playerPortrait(outfit: outfit, face: .happy))
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 44, height: 44)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.tr(outfit.nameKey)).font(.subheadline.bold())
                                    Text(L10n.tr(outfit.descKey)).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                if equipped {
                                    Text(L10n.tr("common.equipped"))
                                        .font(.caption.bold())
                                        .foregroundStyle(.green)
                                } else if owned {
                                    Button(L10n.tr("common.equip")) {
                                        engine.buyOrEquipOutfit(outfit)
                                    }
                                    .buttonStyle(.bordered)
                                } else {
                                    Button("$\(outfit.price)") {
                                        engine.buyOrEquipOutfit(outfit)
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(engine.state.cash >= outfit.price ? .orange : .gray)
                                    .disabled(engine.state.cash < outfit.price)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(L10n.format("shop.titleWithCash", engine.state.cash))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.tr("common.done")) { dismiss() }
                }
            }
        }
    }
}

// MARK: - 2. Town NPCs & Skills Sheet

struct TownSkillsSheet: View {
    @ObservedObject var engine: GameEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section(L10n.tr("section.skills")) {
                    ForEach(SkillType.allCases) { skill in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Label(L10n.tr(skill.nameKey), systemImage: skill.iconName)
                                    .font(.subheadline.bold())
                                Spacer()
                                Text("Lv.\(engine.state.skillLevel(for: skill))")
                                    .font(.caption.bold())
                                    .foregroundStyle(.orange)
                            }
                            ProgressView(value: engine.state.skillProgress(for: skill))
                                .tint(.orange)
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section(L10n.tr("section.neighbors")) {
                    ForEach(GameCatalog.npcs) { npc in
                        let hearts = engine.state.npcHearts(for: npc.id)
                        HStack(spacing: 12) {
                            Image(uiImage: WokCharacterRenderer.npcPortrait(id: npc.id))
                                .resizable()
                                .scaledToFit()
                                .frame(width: 48, height: 48)
                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(L10n.tr(npc.id.nameKey)).font(.subheadline.bold())
                                    Text("· \(L10n.tr(npc.id.roleKey))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                HStack(spacing: 2) {
                                    ForEach(0..<5, id: \.self) { idx in
                                        Image(systemName: idx < hearts ? "heart.fill" : "heart")
                                            .font(.caption2)
                                            .foregroundStyle(.pink)
                                    }
                                    Text("· \(L10n.tr(npc.homeLocation.titleKey))")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Text(L10n.tr(npc.id.perkKey))
                                    .font(.caption2)
                                    .foregroundStyle(hearts >= 3 ? .green : .secondary)
                            }
                            Spacer()
                            Button(L10n.tr("common.visit")) {
                                engine.travel(to: npc.homeLocation)
                                dismiss()
                            }
                            .buttonStyle(.bordered)
                            .font(.caption)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .navigationTitle(L10n.tr("tab.town"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.tr("common.done")) { dismiss() }
                }
            }
        }
    }
}

// MARK: - 3. Bag / Inventory Sheet

struct BagSheet: View {
    @ObservedObject var engine: GameEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            let ownedItems = GameCatalog.items.filter { engine.state.inventory[$0.id, default: 0] > 0 }
            Group {
                if ownedItems.isEmpty {
                    ContentUnavailableView(
                        L10n.tr("bag.emptyTitle"),
                        systemImage: "backpack",
                        description: Text(L10n.tr("bag.emptyDesc"))
                    )
                } else {
                    List(ownedItems) { item in
                        let qty = engine.state.inventory[item.id, default: 0]
                        HStack(spacing: 12) {
                            Image(systemName: item.iconName)
                                .font(.title3)
                                .foregroundStyle(.orange)
                                .frame(width: 28)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(L10n.tr(item.id.nameKey)) ×\(qty)")
                                    .font(.subheadline.bold())
                                Text(L10n.tr(item.id.descKey))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if item.isConsumable {
                                Button(L10n.tr("common.use")) {
                                    engine.consumeItem(item.id)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.orange)
                            } else {
                                Text(L10n.tr("bag.giftHint"))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle(L10n.tr("tab.bag"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.tr("common.done")) { dismiss() }
                }
            }
        }
    }
}

// MARK: - 4. Journal & Settings Sheet

struct JournalSettingsSheet: View {
    @ObservedObject var engine: GameEngine
    @Environment(\.dismiss) private var dismiss
    @State private var nameDraft: String = ""
    @State private var showResetConfirm = false

    var body: some View {
        NavigationStack {
            List {
                Section(L10n.tr("section.profile")) {
                    HStack(spacing: 12) {
                        Image(uiImage: WokCharacterRenderer.playerPortrait(
                            outfit: engine.state.equippedOutfit,
                            face: engine.state.currentMoodFace
                        ))
                        .resizable()
                        .scaledToFit()
                        .frame(width: 58, height: 58)

                        VStack(alignment: .leading, spacing: 4) {
                            TextField(L10n.tr("settings.namePlaceholder"), text: $nameDraft)
                                .textFieldStyle(.roundedBorder)
                                .onSubmit { engine.updatePlayerName(nameDraft) }
                            Text(L10n.format("settings.statsSummary", engine.state.totalEarned, engine.state.wokTossBestScore, engine.state.mealsCooked))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Toggle(L10n.tr("settings.sound"), isOn: $engine.soundEnabled)
                }

                Section(L10n.tr("section.journal")) {
                    ForEach(engine.state.journal) { entry in
                        HStack(alignment: .top, spacing: 8) {
                            Text("D\(entry.day) \(entry.timeText)")
                                .font(.caption2.monospacedDigit().bold())
                                .foregroundStyle(.orange)
                                .frame(width: 64, alignment: .leading)
                            Text(entry.message)
                                .font(.caption)
                        }
                    }
                }

                Section(L10n.tr("section.about")) {
                    if let supportURL = URL(string: "https://kuris.cloud/wokverse/") {
                        Link(L10n.tr("settings.support"), destination: supportURL)
                    }
                    if let privacyURL = URL(string: "https://kuris.cloud/wokverse/privacy.html") {
                        Link(L10n.tr("settings.privacy"), destination: privacyURL)
                    }
                    Button(L10n.tr("settings.resetLife"), role: .destructive) {
                        showResetConfirm = true
                    }
                }
            }
            .onAppear { nameDraft = engine.state.playerName }
            .onDisappear { engine.updatePlayerName(nameDraft) }
            .alert(L10n.tr("settings.resetConfirmTitle"), isPresented: $showResetConfirm) {
                Button(L10n.tr("common.cancel"), role: .cancel) {}
                Button(L10n.tr("settings.resetLife"), role: .destructive) {
                    engine.resetLife()
                    dismiss()
                }
            } message: {
                Text(L10n.tr("settings.resetConfirmBody"))
            }
            .navigationTitle(L10n.tr("tab.journal"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.tr("common.done")) {
                        engine.updatePlayerName(nameDraft)
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - 5. NPC Quick Interaction Sheet

struct NPCInteractionSheet: View {
    let npcID: NPCID
    @ObservedObject var engine: GameEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let def = GameCatalog.npc(npcID)
        let hearts = engine.state.npcHearts(for: npcID)
        let ownedItems = GameCatalog.items.filter { engine.state.inventory[$0.id, default: 0] > 0 }

        NavigationStack {
            VStack(spacing: 14) {
                Image(uiImage: WokCharacterRenderer.npcPortrait(id: npcID))
                    .resizable()
                    .scaledToFit()
                    .frame(width: 96, height: 96)

                VStack(spacing: 4) {
                    Text(L10n.tr(npcID.nameKey))
                        .font(.title3.bold())
                    Text(L10n.tr(npcID.roleKey))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 4) {
                        ForEach(0..<5, id: \.self) { idx in
                            Image(systemName: idx < hearts ? "heart.fill" : "heart")
                                .foregroundStyle(.pink)
                        }
                    }
                    .padding(.top, 2)
                }

                Text("“\(engine.npcDialogue(for: npcID))”")
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color(red: 0.97, green: 0.95, blue: 0.90), in: RoundedRectangle(cornerRadius: 14))
                    .padding(.horizontal)

                Text(L10n.tr(npcID.perkKey))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(hearts >= 3 ? .green : .secondary)
                    .padding(.horizontal)

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.format("npc.favoriteHint", L10n.tr(def.favoriteItem.nameKey)))
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                        .padding(.horizontal)

                    if ownedItems.isEmpty {
                        Text(L10n.tr("bag.emptyDesc"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(ownedItems) { item in
                                    Button {
                                        engine.gift(item: item.id, to: npcID)
                                    } label: {
                                        Label("\(L10n.tr(item.id.nameKey)) ×\(engine.state.inventory[item.id, default: 0])", systemImage: item.iconName)
                                            .font(.caption.bold())
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(item.id == def.favoriteItem ? .pink : .orange)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
                Spacer()
            }
            .padding(.top, 12)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.tr("common.done")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - 6. Comic Slice-of-Life Event Modal

struct LifeEventOverlayCard: View {
    let event: LifeEvent
    @ObservedObject var engine: GameEngine

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()

            VStack(spacing: 14) {
                if let speaker = event.speakerNPC {
                    Image(uiImage: WokCharacterRenderer.npcPortrait(id: speaker))
                        .resizable()
                        .scaledToFit()
                        .frame(width: 78, height: 78)
                }

                Text(L10n.tr(event.titleKey))
                    .font(.headline.bold())
                    .multilineTextAlignment(.center)

                Text(L10n.tr(event.bodyKey))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                VStack(spacing: 8) {
                    ForEach(event.choices) { choice in
                        Button {
                            engine.resolveEvent(choice: choice)
                        } label: {
                            Text(L10n.tr(choice.labelKey))
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.orange)
                    }
                }
            }
            .padding(20)
            .background(Color(red: 0.99, green: 0.98, blue: 0.95), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color(red: 0.12, green: 0.12, blue: 0.16), lineWidth: 2.2)
            )
            .padding(.horizontal, 24)
        }
    }
}
