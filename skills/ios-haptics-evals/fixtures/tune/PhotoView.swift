import SwiftUI

struct PhotoView: View {
    @State private var isFavorite = false

    var body: some View {
        VStack {
            RoundedRectangle(cornerRadius: 16).fill(.teal)
            FavoriteButton(isFavorite: $isFavorite)
        }
        .padding()
    }
}

struct FavoriteButton: View {
    @Binding var isFavorite: Bool

    var body: some View {
        Button {
            isFavorite.toggle()
        } label: {
            Image(systemName: isFavorite ? "star.fill" : "star")
        }
        .sensoryFeedback(trigger: isFavorite) { _, isOn in
            isOn ? .impact(weight: .light) : nil
        }
    }
}
