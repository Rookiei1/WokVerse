import SwiftUI

enum ActiveSheet: Identifiable {
    case shop
    case town
    case bag
    case journal

    var id: Int { hashValue }
}

struct GameRootView: View {
    @ObservedObject var engine: GameEngine
    @State private var activeSheet: ActiveSheet?

    private let paperBg = Color(red: 0.96, green: 0.94, blue: 0.89)
    private let cardBg = Color(red: 0.99, green: 0.98, blue: 0.95)
    private let inkColor = Color(red: 0.12, green: 0.12, blue: 0.16)
    private let accentAmber = Color(red: 0.92, green: 0.49, blue: 0.21)

    var body: some View {
        ZStack {
            paperBg.ignoresSafeArea()

            VStack(spacing: 8) {
                // 1. Compact Sketchbook Top HUD
                topStatusHUD
                    .padding(.horizontal, 12)
                    .padding(.top, 4)

                // 2. Interactive 2D Flat SpriteKit Stage (or Wok Toss Mini-Game)
                ZStack(alignment: .top) {
                    if engine.isPlayingWokToss {
                        WokTossMiniGameContainer(soundEnabled: engine.soundEnabled) { score, combo in
                            engine.completeWokTossMiniGame(score: score, maxCombo: combo)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(accentAmber, lineWidth: 2.5)
                        )
                        .overlay(alignment: .bottomTrailing) {
                            Button {
                                engine.cancelWokTossMiniGame()
                            } label: {
                                Text(L10n.tr("common.skip"))
                                    .font(.caption.bold())
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(.ultraThinMaterial, in: Capsule())
                            }
                            .padding(10)
                        }
                    } else {
                        SpriteWorldContainer(engine: engine)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(inkColor, lineWidth: 2.2)
                            )

                        // Floating Location & Hint Overlay
                        HStack {
                            Label(L10n.tr(engine.state.currentLocation.titleKey), systemImage: engine.state.currentLocation.iconName)
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(inkColor.opacity(0.76), in: Capsule())

                            Spacer()

                            Text(L10n.tr("hud.tapWalkHint"))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.92))
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(inkColor.opacity(0.55), in: Capsule())
                        }
                        .padding(10)
                    }

                    // Toast Feedback Banner
                    if let banner = engine.lastBannerText, !engine.isPlayingWokToss {
                        Text(banner)
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(
                                (engine.lastBannerPositive ? Color(red: 0.16, green: 0.56, blue: 0.40) : Color(red: 0.80, green: 0.28, blue: 0.24)).opacity(0.94),
                                in: Capsule()
                            )
                            .padding(.top, 42)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .frame(maxHeight: .infinity)
                .padding(.horizontal, 12)

                // 3. 5-Location Quick Travel Bar
                locationBar

                // 4. Contextual Scene Actions + Present NPCs
                actionDeck
                    .padding(.horizontal, 12)

                // 5. Bottom Navigation Dock
                bottomDock
                    .padding(.horizontal, 12)
                    .padding(.bottom, 6)
            }

            // Random Slice-of-Life Event Modal
            if let event = engine.activeEvent {
                LifeEventOverlayCard(event: event, engine: engine)
                    .transition(.opacity.combined(with: .scale(scale: 0.94)))
                    .zIndex(50)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: engine.isPlayingWokToss)
        .animation(.easeInOut(duration: 0.22), value: engine.activeEvent?.id)
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .shop:
                ShopUpgradesSheet(engine: engine)
            case .town:
                TownSkillsSheet(engine: engine)
            case .bag:
                BagSheet(engine: engine)
            case .journal:
                JournalSettingsSheet(engine: engine)
            }
        }
        .sheet(item: Binding(
            get: { engine.activeNPC },
            set: { engine.activeNPC = $0 }
        )) { npcID in
            NPCInteractionSheet(npcID: npcID, engine: engine)
        }
    }

    // MARK: - Top Status HUD

    private var topStatusHUD: some View {
        VStack(spacing: 7) {
            HStack(spacing: 10) {
                // Live hand-inked Wok Avatar
                Image(uiImage: WokCharacterRenderer.playerPortrait(
                    outfit: engine.state.equippedOutfit,
                    face: engine.state.currentMoodFace
                ))
                .resizable()
                .scaledToFit()
                .frame(width: 44, height: 44)
                .onTapGesture { activeSheet = .journal }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(engine.state.playerName)
                            .font(.subheadline.bold())
                            .foregroundStyle(inkColor)
                        Text(L10n.tr(engine.state.lifeStage.titleKey))
                            .font(.caption2.bold())
                            .foregroundStyle(accentAmber)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(accentAmber.opacity(0.14), in: Capsule())
                    }
                    HStack(spacing: 8) {
                        Text(L10n.format("hud.dayClock", engine.state.day, engine.state.timeSlot.clockText))
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .foregroundStyle(inkColor.opacity(0.75))
                        Text(L10n.format("hud.rentCountdown", engine.state.daysUntilRent, engine.state.weeklyRentAmount))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(engine.state.daysUntilRent <= 1 ? .red : inkColor.opacity(0.65))
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("$\(engine.state.cash)")
                        .font(.headline.monospacedDigit().bold())
                        .foregroundStyle(Color(red: 0.14, green: 0.50, blue: 0.30))
                    Label("\(engine.state.fame)", systemImage: "star.fill")
                        .font(.caption2.bold())
                        .foregroundStyle(accentAmber)
                }
            }

            // 3 Vital Bars
            HStack(spacing: 8) {
                VitalBarView(icon: "bolt.fill", label: L10n.tr("stat.energy"), value: engine.state.energy, tint: .orange)
                VitalBarView(icon: "fork.knife", label: L10n.tr("stat.hunger"), value: engine.state.hunger, tint: Color(red: 0.24, green: 0.66, blue: 0.38))
                VitalBarView(icon: "face.smiling", label: L10n.tr("stat.mood"), value: engine.state.mood, tint: Color(red: 0.26, green: 0.52, blue: 0.88))
            }
        }
        .padding(10)
        .background(cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(inkColor.opacity(0.85), lineWidth: 1.8)
        )
    }

    // MARK: - Location Switcher

    private var locationBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(LocationID.allCases) { loc in
                    let selected = (loc == engine.state.currentLocation)
                    Button {
                        engine.travel(to: loc)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: loc.iconName)
                                .font(.caption)
                            Text(L10n.tr(loc.titleKey))
                                .font(.caption.bold())
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .foregroundStyle(selected ? .white : inkColor)
                        .background(selected ? inkColor : cardBg, in: Capsule())
                        .overlay(
                            Capsule().stroke(inkColor.opacity(0.8), lineWidth: 1.5)
                        )
                    }
                    .disabled(engine.isPlayingWokToss)
                }
            }
            .padding(.horizontal, 12)
        }
    }

    // MARK: - Contextual Action Deck

    private var actionDeck: some View {
        let actions = GameCatalog.actions(for: engine.state.currentLocation)
        let localNPCs = GameCatalog.npcs(at: engine.state.currentLocation)

        return VStack(spacing: 6) {
            if !localNPCs.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(localNPCs) { npc in
                            Button {
                                engine.interactWithNPC(npc.id)
                            } label: {
                                HStack(spacing: 6) {
                                    Image(uiImage: WokCharacterRenderer.npcPortrait(id: npc.id))
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 26, height: 26)
                                    Text(L10n.tr(npc.id.nameKey))
                                        .font(.caption.bold())
                                        .foregroundStyle(inkColor)
                                    Text("♥\(engine.state.npcHearts(for: npc.id))")
                                        .font(.caption2.bold())
                                        .foregroundStyle(.pink)
                                }
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(cardBg, in: Capsule())
                                .overlay(Capsule().stroke(inkColor.opacity(0.65), lineWidth: 1.3))
                            }
                            .disabled(engine.isPlayingWokToss)
                        }
                    }
                }
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(actions) { action in
                    Button {
                        engine.perform(action: action)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: action.iconName)
                                .font(.title3)
                                .foregroundStyle(action.launchesMiniGame ? accentAmber : inkColor)
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.tr(action.titleKey))
                                    .font(.caption.bold())
                                    .foregroundStyle(inkColor)
                                    .lineLimit(1)
                                Text(L10n.tr(action.subtitleKey))
                                    .font(.caption2)
                                    .foregroundStyle(inkColor.opacity(0.65))
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 10)
                        .background(action.launchesMiniGame ? accentAmber.opacity(0.14) : cardBg, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .stroke(action.launchesMiniGame ? accentAmber : inkColor.opacity(0.75), lineWidth: 1.6)
                        )
                    }
                    .disabled(engine.isPlayingWokToss)
                }
            }
        }
    }

    // MARK: - Bottom Dock

    private var bottomDock: some View {
        HStack(spacing: 8) {
            dockButton(title: L10n.tr("tab.shop"), icon: "cart.fill", sheet: .shop)
            dockButton(title: L10n.tr("tab.town"), icon: "person.2.fill", sheet: .town)
            dockButton(title: L10n.tr("tab.bag"), icon: "backpack.fill", sheet: .bag)
            dockButton(title: L10n.tr("tab.journal"), icon: "book.closed.fill", sheet: .journal)
        }
    }

    private func dockButton(title: String, icon: String, sheet: ActiveSheet) -> some View {
        Button {
            SoundEffectsService.shared.playTap(enabled: engine.soundEnabled)
            activeSheet = sheet
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.subheadline.bold())
                Text(title)
                    .font(.caption2.bold())
                    .lineLimit(1)
            }
            .foregroundStyle(inkColor)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(cardBg, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(inkColor.opacity(0.8), lineWidth: 1.6)
            )
        }
        .disabled(engine.isPlayingWokToss)
    }
}

// MARK: - Vital Bar Component

private struct VitalBarView: View {
    let icon: String
    let label: String
    let value: Int
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(tint)
                Text(label)
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                Spacer(minLength: 2)
                Text("\(value)")
                    .font(.caption2.monospacedDigit().bold())
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.black.opacity(0.10))
                    Capsule()
                        .fill(value <= 25 ? Color.red : tint)
                        .frame(width: max(4, geo.size.width * CGFloat(value) / 100.0))
                }
            }
            .frame(height: 6)
        }
    }
}
