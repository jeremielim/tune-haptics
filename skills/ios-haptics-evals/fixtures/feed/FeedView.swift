import SwiftUI

struct Post: Identifiable, Equatable {
    let id: Int
    var text: String
    var liked = false
}

struct FeedView: View {
    @State private var posts: [Post] = []
    @State private var isLoading = false

    var body: some View {
        NavigationStack {
            List($posts) { $post in
                PostRow(post: $post)
            }
            .overlay { if isLoading && posts.isEmpty { ProgressView() } }
            .navigationTitle("Feed")
            .refreshable { await load() }
            .task { await load() }
        }
    }

    private func load() async {
        isLoading = true
        try? await Task.sleep(for: .seconds(1))
        posts = (1...20).map { Post(id: $0, text: "Post \($0)") }
        isLoading = false
    }
}

struct PostRow: View {
    @Binding var post: Post

    var body: some View {
        HStack {
            Text(post.text)
            Spacer()
            Button {
                post.liked.toggle()
            } label: {
                Image(systemName: post.liked ? "heart.fill" : "heart")
                    .foregroundStyle(post.liked ? .red : .secondary)
                    .symbolEffect(.bounce, value: post.liked)
            }
            .buttonStyle(.plain)
        }
    }
}
