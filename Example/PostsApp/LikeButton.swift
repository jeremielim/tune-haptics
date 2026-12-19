import SwiftUI

struct LikeButton: View {
    @Binding var post: Post

    var body: some View {
        Button(action: toggleLike) {
            Label("\(post.likes)", systemImage: post.isLiked ? "heart.fill" : "heart")
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.bordered)
        .tint(post.isLiked ? .pink : .primary)
        .accessibilityLabel(post.isLiked ? "Unlike" : "Like")
        .accessibilityValue("\(post.likes) likes")
    }

    private func toggleLike() {
        post.isLiked.toggle()
        post.likes += post.isLiked ? 1 : -1
        if post.isLiked { Haptic.like() }
    }
}
