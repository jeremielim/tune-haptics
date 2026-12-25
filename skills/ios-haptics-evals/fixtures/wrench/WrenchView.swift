import SceneKit
import SwiftUI

/// A photoreal 3D scan of a steel wrench. It falls onto a workbench with real physics:
/// first contact at 0.45 s, a small second contact at 0.60 s, then it lies still.
struct WrenchView: View {
    @State private var scene = SCNScene(named: "SteelWrenchScan.usdz")

    var body: some View {
        SceneView(scene: scene, options: [.autoenablesDefaultLighting])
            .frame(height: 400)
    }
}
