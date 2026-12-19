import TuneHaptics
import SwiftUI

struct BookmarkButton: View {
    @Binding var isSaved: Bool

    var body: some View {
        Button(isSaved ? "Remove bookmark" : "Bookmark", systemImage: isSaved ? "bookmark.fill" : "bookmark") {
            isSaved.toggle()
        }
        .labelStyle(.iconOnly)
        .buttonStyle(.bordered)
        .tint(.primary)
        // a system haptic from SwiftUI: the tuner's pick, or `.selection` in a Release build
        .tuneHapticsFeedback("bookmark", .selection, trigger: isSaved)
    }
}
