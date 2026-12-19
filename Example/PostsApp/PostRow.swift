import SwiftUI

struct PostRow: View {
    @Binding var post: Post

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Circle()
                    .fill(.gray.opacity(0.3))
                    .frame(width: 32, height: 32)
                Text(post.author)
                    .font(.headline)
            }

            RoundedRectangle(cornerRadius: 16)
                .fill(.gray.opacity(0.2))
                .frame(height: 200)
                .accessibilityHidden(true)

            Text(post.text)

            HStack(spacing: 8) {
                LikeButton(post: $post)
                BookmarkButton(isSaved: $post.isSaved)
                SendButton()
            }
        }
    }
}
