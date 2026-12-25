import SwiftUI

/// Hold the button for 1.2 s to delete the project. The bar fills while the finger is down.
struct DeleteProjectButton: View {
    @State private var isHolding = false
    @State private var isDeleted = false

    var body: some View {
        Text(isDeleted ? "Project deleted" : "Hold to delete")
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(alignment: .leading) {
                Rectangle()
                    .fill(.red.opacity(0.3))
                    .scaleEffect(x: isHolding ? 1 : 0, anchor: .leading)
                    .animation(.linear(duration: isHolding ? 1.2 : 0.2), value: isHolding)
            }
            .onLongPressGesture(minimumDuration: 1.2) {
                isHolding = false
                isDeleted = true
            } onPressingChanged: { pressing in
                isHolding = pressing
            }
    }
}
