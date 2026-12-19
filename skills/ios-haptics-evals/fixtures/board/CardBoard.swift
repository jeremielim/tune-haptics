import SwiftUI

/// Drag the card over the slot and let go. The card then springs into the slot.
struct CardBoard: View {
    @State private var offset = CGSize.zero
    @State private var isDragging = false
    @State private var isInSlot = false

    private let slotOffset = CGSize(width: 0, height: -220)

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [6]))
                .frame(width: 160, height: 100)
                .offset(slotOffset)
            RoundedRectangle(cornerRadius: 16)
                .fill(.blue)
                .frame(width: 160, height: 100)
                .scaleEffect(isDragging ? 1.05 : 1)
                .offset(isInSlot ? slotOffset : offset)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            isDragging = true
                            isInSlot = false
                            offset = value.translation
                        }
                        .onEnded { value in
                            isDragging = false
                            let nearSlot = abs(value.translation.height - slotOffset.height) < 60
                            // The card takes 0.4 s to reach the slot.
                            withAnimation(.spring(duration: 0.4)) {
                                isInSlot = nearSlot
                                offset = .zero
                            }
                        }
                )
        }
    }
}
