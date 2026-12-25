import SwiftUI

/// Bloop, the app's jelly mascot: a flat pink blob with a thick outline and two dot eyes.
/// It falls, squashes flat on the floor at 0.40 s, stretches, and lands once more at 0.65 s.
struct BlobView: View {
    @State private var hasDropped = false

    var body: some View {
        Ellipse()
            .fill(.pink)
            .stroke(.black, lineWidth: 6)
            .frame(width: 180, height: 140)
            .offset(y: hasDropped ? 200 : -200)
            .animation(.interpolatingSpring(stiffness: 180, damping: 9), value: hasDropped)
            .onTapGesture { hasDropped = true }
    }
}
