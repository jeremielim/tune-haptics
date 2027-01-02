import SwiftUI

/// A custom dial. Drag up or down to change the amount in steps of 5.
/// A fast drag passes 10 or more steps in a second.
struct AmountDial: View {
    @State private var amount = 50
    @State private var dragStart = 50

    var body: some View {
        Text(amount, format: .currency(code: "USD"))
            .font(.system(size: 56, weight: .semibold))
            .monospacedDigit()
            .frame(maxWidth: .infinity, minHeight: 240)
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { value in
                        let steps = Int(-value.translation.height / 12)
                        amount = min(500, max(0, dragStart + steps * 5))
                    }
                    .onEnded { _ in dragStart = amount }
            )
            .haptic(.amountStepped, trigger: amount)
            .haptic(.amountStepped, trigger: dragStart)
    }
}
