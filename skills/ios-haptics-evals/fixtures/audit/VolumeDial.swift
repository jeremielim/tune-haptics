import SwiftUI

/// A custom dial. Drag up or down to change the level in steps.
struct VolumeDial: View {
    @State private var level = 5
    @State private var dragStart = 5

    var body: some View {
        Text(level, format: .number)
            .font(.system(size: 56, weight: .semibold))
            .frame(maxWidth: .infinity, minHeight: 200)
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { value in
                        level = min(10, max(0, dragStart + Int(-value.translation.height / 24)))
                    }
                    .onEnded { _ in dragStart = level }
            )
            .sensoryFeedback(.selection, trigger: level)
    }
}
