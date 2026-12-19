import SwiftUI

struct FeedView: View {
    @State private var posts = Post.samples
    @State private var isComposing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 24) {
                    ForEach($posts) { $post in
                        PostRow(post: $post)
                    }
                }
                .padding(16)
            }
            .navigationTitle("Posts")
            .toolbar {
                Button("New post", systemImage: "square.and.pencil") {
                    isComposing = true
                }
            }
            .sheet(isPresented: $isComposing) {
                ComposeView()
            }
        }
    }
}

#Preview {
    FeedView()
}
