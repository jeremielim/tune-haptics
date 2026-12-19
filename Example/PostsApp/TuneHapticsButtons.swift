import SwiftUI

/// The app's own button for each haptic, live at the top of the tuner. Written as a
/// `#Preview` would be: sample data, so a tap sends and saves nothing.
struct TuneHapticsButtons: View {
    let name: String
    @State private var post = Post.samples[0]

    var body: some View {
        switch name {
        case "like": LikeButton(post: $post)
        case "bookmark": BookmarkButton(isSaved: $post.isSaved)
        case "dotLands": SendButton()
        // "sent" has no button of its own: the tuner shows its graph
        default: EmptyView()
        }
    }
}
