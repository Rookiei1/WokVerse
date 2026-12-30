import SwiftUI
import SpriteKit

/// Bridges the persistent 2D SpriteKit WokWorldScene into SwiftUI without recreating the scene on state updates.
struct SpriteWorldContainer: UIViewRepresentable {
    @ObservedObject var engine: GameEngine

    func makeCoordinator() -> Coordinator {
        Coordinator(engine: engine)
    }

    func makeUIView(context: Context) -> SKView {
        let view = SKView()
        view.ignoresSiblingOrder = false
        view.allowsTransparency = false
        view.preferredFramesPerSecond = 60

        let scene = context.coordinator.worldScene
        scene.scaleMode = .resizeFill
        scene.gameEngine = engine
        engine.worldHandler = scene
        view.presentScene(scene)
        return view
    }

    func updateUIView(_ uiView: SKView, context: Context) {
        if engine.worldHandler == nil {
            engine.worldHandler = context.coordinator.worldScene
        }
        context.coordinator.worldScene.refreshVisualState(engine.state)
    }

    final class Coordinator {
        let worldScene: WokWorldScene

        init(engine: GameEngine) {
            let scene = WokWorldScene(size: CGSize(width: 400, height: 320))
            scene.gameEngine = engine
            self.worldScene = scene
        }
    }
}

/// Hosts the 15-second interactive Wok Toss Rush SpriteKit mini-game.
struct WokTossMiniGameContainer: UIViewRepresentable {
    let soundEnabled: Bool
    let onFinish: (Int, Int) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> SKView {
        let view = SKView()
        view.preferredFramesPerSecond = 60
        let scene = WokTossGameScene(size: CGSize(width: 390, height: 320))
        scene.scaleMode = .resizeFill
        scene.soundEnabled = soundEnabled
        scene.onFinish = { score, combo in
            DispatchQueue.main.async {
                onFinish(score, combo)
            }
        }
        context.coordinator.scene = scene
        view.presentScene(scene)
        return view
    }

    func updateUIView(_ uiView: SKView, context: Context) {
        context.coordinator.scene?.soundEnabled = soundEnabled
    }

    final class Coordinator {
        var scene: WokTossGameScene?
    }
}
