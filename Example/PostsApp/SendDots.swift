import SwiftUI

/// Three dots that fill one by one after Send.
struct SendDots: View {
    let landed: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...3, id: \.self) { dot in
                Circle()
                    .fill(.blue)
                    .frame(width: 8, height: 8)
                    .opacity(dot <= landed ? 1 : 0.2)
                    .scaleEffect(dot <= landed ? 1 : 0.6)
            }
        }
        .accessibilityHidden(true)
    }
}
