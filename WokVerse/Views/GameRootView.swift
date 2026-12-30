import SwiftUI
import UIKit

enum ActiveSheet: Identifiable {
    case shop
    case town
    case bag
    case journal

    var id: Int { hashValue }
}

/// Tactile bouncy game-button press style for cozy indie-game responsiveness.
private struct TactileGameButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .brightness(configuration.isPressed ? -0.04 : 0.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

struct GameRootView: View {
    @ObservedObject var engine: GameEngine
    @State private var activeSheet: ActiveSheet?

    // Cozy warm espresso-mahogany & amber-gold indie game palette
    private let bgTop = Color(red: 0.09, green: 0.08, blue: 0.13)
    private let bgBottom = Color(red: 0.15, green: 0.12, blue: 0.18)
    private let cardSurface = Color(red: 0.16, green: 0.14, blue: 0.21)
    private let cardSurfaceElevated = Color(red: 0.21, green: 0.18, blue: 0.26)
    private let warmCream = Color(red: 0.99, green: 0.96, blue: 0.90)
    private let warmMuted = Color(red: 0.78, green: 0.74, blue: 0.69)
    private let warmBorder = Color(red: 1.0, green: 0.86, blue: 0.62)
    private let accentAmber = Color(red: 0.96, green: 0.57, blue: 0.24)
    private let accentTerracotta = Color(red: 0.84, green: 0.36, blue: 0.20)
    private let cashEmerald = Color(red: 0.42, green: 0.90, blue: 0.62)

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [bgTop, bgBottom],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 9) {
                // 1. Cozy Warm Glass Top Status HUD
                topStatusHUD
                    .padding(.horizontal, 12)
                    .padding(.top, 4)

                // 2. Interactive Hand-Painted 2D SpriteKit Stage (or Fiery Wok Toss Mini-Game)
                ZStack(alignment: .top) {
                    if engine.isPlayingWokToss {
                        WokTossMiniGameContainer(soundEnabled: engine.soundEnabled) { score, combo in
                            engine.completeWokTossMiniGame(score: score, maxCombo: combo)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [Color(red: 1.0, green: 0.82, blue: 0.36), accentTerracotta],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 2.2
                                )
                        )
                        .shadow(color: accentAmber.opacity(0.28), radius: 14, y: 4)
                        .overlay(alignment: .bottomTrailing) {
                            Button {
                                triggerHaptic(.light)
                                engine.cancelWokTossMiniGame()
                            } label: {
                                Text(L10n.tr("common.skip"))
                                    .font(.caption.bold())
                                    .foregroundStyle(warmCream)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color.black.opacity(0.62), in: Capsule())
                                    .overlay(Capsule().stroke(warmBorder.opacity(0.35), lineWidth: 1))
                            }
                            .buttonStyle(TactileGameButtonStyle())
                            .padding(10)
                        }
                    } else {
                        SpriteWorldContainer(engine: engine)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .strokeBorder(warmBorder.opacity(0.34), lineWidth: 1.5)
                            )
                            .shadow(color: Color.black.opacity(0.45), radius: 14, y: 6)

                        // Floating Frosted Location Pill & Walk Hint
                        HStack(spacing: 8) {
                            Label(L10n.tr(engine.state.currentLocation.titleKey), systemImage: engine.state.currentLocation.iconName)
                                .font(.caption.bold())
                                .foregroundStyle(warmCream)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 5.5)
                                .background(
                                    Capsule()
                                        .fill(Color(red: 0.10, green: 0.08, blue: 0.14).opacity(0.76))
                                )
                                .overlay(
                                    Capsule()
                                        .stroke(warmBorder.opacity(0.38), lineWidth: 1)
                                )

                            Spacer()

                            Text(L10n.tr("hud.tapWalkHint"))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(warmCream.opacity(0.92))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(
                                    Capsule()
                                        .fill(Color(red: 0.10, green: 0.08, blue: 0.14).opacity(0.60))
                                )
                                .overlay(
                                    Capsule()
                                        .stroke(warmBorder.opacity(0.22), lineWidth: 0.8)
                                )
                        }
                        .padding(10)
                    }

                    // Toast Feedback Banner
                    if let banner = engine.lastBannerText, !engine.isPlayingWokToss {
                        Text(banner)
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 6.5)
                            .background(
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: engine.lastBannerPositive
                                                ? [Color(red: 0.16, green: 0.58, blue: 0.42), Color(red: 0.12, green: 0.44, blue: 0.34)]
                                                : [Color(red: 0.82, green: 0.28, blue: 0.24), Color(red: 0.64, green: 0.20, blue: 0.18)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                            )
                            .overlay(Capsule().stroke(Color.white.opacity(0.28), lineWidth: 1))
                            .shadow(color: Color.black.opacity(0.35), radius: 6, y: 3)
                            .padding(.top, 42)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .frame(maxHeight: .infinity)
                .padding(.horizontal, 12)

                // 3. 5-Location Tactile Quick Travel Bar
                locationBar

                // 4. Contextual Scene Actions + Present NPCs
                actionDeck
                    .padding(.horizontal, 12)

                // 5. Floating Glass Bottom Navigation Dock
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
        .animation(.easeInOut(duration: 0.22), value: engine.isPlayingWokToss)
        .animation(.spring(response: 0.32, dampingFraction: 0.82), value: engine.activeEvent?.id)
        .animation(.easeInOut(duration: 0.22), value: engine.lastBannerText)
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
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                // Framed Hand-Inked Wok Avatar Medallion
                Image(uiImage: WokCharacterRenderer.playerPortrait(
                    outfit: engine.state.equippedOutfit,
                    face: engine.state.currentMoodFace
                ))
                .resizable()
                .scaledToFit()
                .frame(width: 46, height: 46)
                .clipShape(Circle())
                .overlay(
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.86, blue: 0.50), accentAmber],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 2.0
                        )
                )
                .shadow(color: accentAmber.opacity(0.28), radius: 5, y: 1)
                .onTapGesture {
                    triggerHaptic(.light)
                    activeSheet = .journal
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(engine.state.playerName)
                            .font(.subheadline.bold())
                            .foregroundStyle(warmCream)
                        Text(L10n.tr(engine.state.lifeStage.titleKey))
                            .font(.caption2.bold())
                            .foregroundStyle(Color(red: 1.0, green: 0.90, blue: 0.62))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(accentAmber.opacity(0.22), in: Capsule())
                            .overlay(Capsule().stroke(accentAmber.opacity(0.45), lineWidth: 0.8))
                    }
                    HStack(spacing: 8) {
                        Text(L10n.format("hud.dayClock", engine.state.day, engine.state.timeSlot.clockText))
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .foregroundStyle(warmCream.opacity(0.84))
                        Text(L10n.format("hud.rentCountdown", engine.state.daysUntilRent, engine.state.weeklyRentAmount))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(
                                engine.state.daysUntilRent <= 1
                                    ? Color(red: 1.0, green: 0.48, blue: 0.44)
                                    : warmMuted
                            )
                    }
                }

                Spacer(minLength: 4)

                VStack(alignment: .trailing, spacing: 3) {
                    Text("$\(engine.state.cash)")
                        .font(.headline.monospacedDigit().bold())
                        .foregroundStyle(cashEmerald)
                    Label("\(engine.state.fame)", systemImage: "star.fill")
                        .font(.caption2.bold())
                        .foregroundStyle(Color(red: 1.0, green: 0.82, blue: 0.36))
                }
            }

            // 3 Glowing Vital Bars
            HStack(spacing: 9) {
                VitalBarView(
                    icon: "bolt.fill",
                    label: L10n.tr("stat.energy"),
                    value: engine.state.energy,
                    tint: Color(red: 1.0, green: 0.66, blue: 0.24)
                )
                VitalBarView(
                    icon: "fork.knife",
                    label: L10n.tr("stat.hunger"),
                    value: engine.state.hunger,
                    tint: Color(red: 0.34, green: 0.82, blue: 0.54)
                )
                VitalBarView(
                    icon: "face.smiling",
                    label: L10n.tr("stat.mood"),
                    value: engine.state.mood,
                    tint: Color(red: 0.42, green: 0.72, blue: 1.0)
                )
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [cardSurfaceElevated, cardSurface],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(warmBorder.opacity(0.24), lineWidth: 1.2)
        )
        .shadow(color: Color.black.opacity(0.32), radius: 10, y: 4)
    }

    // MARK: - Location Switcher

    private var locationBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(LocationID.allCases) { loc in
                    let selected = (loc == engine.state.currentLocation)
                    Button {
                        triggerHaptic(.light)
                        engine.travel(to: loc)
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: loc.iconName)
                                .font(.caption.weight(.semibold))
                            Text(L10n.tr(loc.titleKey))
                                .font(.caption.bold())
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .foregroundStyle(selected ? Color.white : warmCream.opacity(0.86))
                        .background(
                            Capsule()
                                .fill(
                                    selected
                                        ? LinearGradient(
                                            colors: [accentAmber, accentTerracotta],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                        : LinearGradient(
                                            colors: [cardSurfaceElevated, cardSurface],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                )
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(
                                    selected ? Color(red: 1.0, green: 0.88, blue: 0.56).opacity(0.75) : warmBorder.opacity(0.20),
                                    lineWidth: selected ? 1.3 : 1.0
                                )
                        )
                        .shadow(color: selected ? accentAmber.opacity(0.36) : Color.black.opacity(0.22), radius: selected ? 6 : 3, y: 2)
                    }
                    .buttonStyle(TactileGameButtonStyle())
                    .disabled(engine.isPlayingWokToss)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 2)
        }
    }

    // MARK: - Contextual Action Deck

    private var actionDeck: some View {
        let actions = GameCatalog.actions(for: engine.state.currentLocation)
        let localNPCs = GameCatalog.npcs(at: engine.state.currentLocation)

        return VStack(spacing: 7) {
            if !localNPCs.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(localNPCs) { npc in
                            Button {
                                triggerHaptic(.light)
                                engine.interactWithNPC(npc.id)
                            } label: {
                                HStack(spacing: 6) {
                                    Image(uiImage: WokCharacterRenderer.npcPortrait(id: npc.id))
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 26, height: 26)
                                        .clipShape(Circle())
                                        .overlay(Circle().stroke(warmBorder.opacity(0.4), lineWidth: 1))
                                    Text(L10n.tr(npc.id.nameKey))
                                        .font(.caption.bold())
                                        .foregroundStyle(warmCream)
                                    Text("♥\(engine.state.npcHearts(for: npc.id))")
                                        .font(.caption2.bold())
                                        .foregroundStyle(Color(red: 1.0, green: 0.50, blue: 0.62))
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(cardSurfaceElevated, in: Capsule())
                                .overlay(Capsule().stroke(warmBorder.opacity(0.24), lineWidth: 1))
                            }
                            .buttonStyle(TactileGameButtonStyle())
                            .disabled(engine.isPlayingWokToss)
                        }
                    }
                }
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(actions) { action in
                    Button {
                        triggerHaptic(action.launchesMiniGame ? .medium : .light)
                        engine.perform(action: action)
                    } label: {
                        HStack(spacing: 9) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(
                                        action.launchesMiniGame
                                            ? LinearGradient(
                                                colors: [accentAmber, accentTerracotta],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                            : LinearGradient(
                                                colors: [warmBorder.opacity(0.18), accentAmber.opacity(0.10)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                    )
                                    .frame(width: 34, height: 34)
                                Image(systemName: action.iconName)
                                    .font(.callout.bold())
                                    .foregroundStyle(action.launchesMiniGame ? Color.white : Color(red: 1.0, green: 0.84, blue: 0.52))
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(L10n.tr(action.titleKey))
                                    .font(.caption.bold())
                                    .foregroundStyle(warmCream)
                                    .lineLimit(1)
                                Text(L10n.tr(action.subtitleKey))
                                    .font(.caption2)
                                    .foregroundStyle(warmMuted)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 9)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(
                                    action.launchesMiniGame
                                        ? LinearGradient(
                                            colors: [Color(red: 0.34, green: 0.19, blue: 0.16), Color(red: 0.24, green: 0.14, blue: 0.15)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                        : LinearGradient(
                                            colors: [cardSurfaceElevated, cardSurface],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(
                                    action.launchesMiniGame ? accentAmber.opacity(0.75) : warmBorder.opacity(0.22),
                                    lineWidth: action.launchesMiniGame ? 1.5 : 1.0
                                )
                        )
                        .shadow(color: Color.black.opacity(0.26), radius: 5, y: 2)
                    }
                    .buttonStyle(TactileGameButtonStyle())
                    .disabled(engine.isPlayingWokToss)
                }
            }
        }
    }

    // MARK: - Bottom Dock

    private var bottomDock: some View {
        HStack(spacing: 6) {
            dockButton(title: L10n.tr("tab.shop"), icon: "cart.fill", sheet: .shop)
            dockButton(title: L10n.tr("tab.town"), icon: "person.2.fill", sheet: .town)
            dockButton(title: L10n.tr("tab.bag"), icon: "backpack.fill", sheet: .bag)
            dockButton(title: L10n.tr("tab.journal"), icon: "book.closed.fill", sheet: .journal)
        }
        .padding(5)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(cardSurface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(warmBorder.opacity(0.22), lineWidth: 1.1)
        )
        .shadow(color: Color.black.opacity(0.32), radius: 8, y: 3)
    }

    private func dockButton(title: String, icon: String, sheet: ActiveSheet) -> some View {
        Button {
            SoundEffectsService.shared.playTap(enabled: engine.soundEnabled)
            activeSheet = sheet
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.subheadline.bold())
                    .foregroundStyle(Color(red: 1.0, green: 0.84, blue: 0.56))
                Text(title)
                    .font(.caption2.bold())
                    .foregroundStyle(warmCream.opacity(0.92))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(cardSurfaceElevated.opacity(0.75))
            )
        }
        .buttonStyle(TactileGameButtonStyle())
        .disabled(engine.isPlayingWokToss)
    }

    private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let gen = UIImpactFeedbackGenerator(style: style)
        gen.impactOccurred()
    }
}

// MARK: - Glowing Tactile Vital Bar Component

private struct VitalBarView: View {
    let icon: String
    let label: String
    let value: Int
    let tint: Color

    private var activeTint: Color {
        value <= 25 ? Color(red: 1.0, green: 0.36, blue: 0.34) : tint
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.caption2.bold())
                    .foregroundStyle(activeTint)
                Text(label)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color(red: 0.90, green: 0.87, blue: 0.82))
                    .lineLimit(1)
                Spacer(minLength: 2)
                Text("\(value)")
                    .font(.caption2.monospacedDigit().bold())
                    .foregroundStyle(Color.white)
            }
            GeometryReader { geo in
                let fraction = CGFloat(min(100, max(0, value))) / 100.0
                let fillWidth = max(6, geo.size.width * fraction)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.black.opacity(0.38))
                        .overlay(
                            Capsule()
                                .stroke(Color.white.opacity(0.08), lineWidth: 0.8)
                        )
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [activeTint.opacity(0.95), activeTint.opacity(0.72)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: fillWidth)
                        .overlay(
                            Capsule()
                                .fill(Color.white.opacity(0.26))
                                .frame(height: 2.2)
                                .padding(.horizontal, 3)
                                .offset(y: -1.5),
                            alignment: .center
                        )
                        .shadow(color: activeTint.opacity(0.45), radius: 4, y: 0)
                }
            }
            .frame(height: 7.5)
        }
    }
}
