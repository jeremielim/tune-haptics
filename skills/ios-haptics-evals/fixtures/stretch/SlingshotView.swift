import SwiftUI

/// Pull the ball back and let go to shoot it. The band gets longer with the pull.
struct SlingshotView: View {
    @State private var pull: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            Rectangle().fill(.brown).frame(width: 4, height: 80 + pull)
            Circle().fill(.orange).frame(width: 64, height: 64)
        }
        .gesture(
            DragGesture()
                .onChanged { pull = min(160, max(0, $0.translation.height)) }
                .onEnded { _ in withAnimation(.spring(duration: 0.25)) { pull = 0 } }
        )
    }
}
