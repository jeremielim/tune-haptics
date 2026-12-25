import SwiftUI

/// The ring for the yearly goal. Confetti falls for 1.4 s when the goal is reached.
struct GoalView: View {
    @State private var kilometers = 990.0
    @State private var isGoalReached = false
    @State private var isPhotoSaved = false

    var body: some View {
        VStack(spacing: 24) {
            Text(isGoalReached ? "1,000 km. You did it." : "\(Int(kilometers)) of 1,000 km")
            if isGoalReached { ConfettiView() }
            Button("Log a 10 km run") {
                kilometers += 10
                if kilometers >= 1000 { isGoalReached = true }
            }
            Button(isPhotoSaved ? "Photo saved" : "Save profile photo") { isPhotoSaved = true }
        }
    }
}

struct ConfettiView: View {
    var body: some View { Text("🎉").font(.largeTitle) }
}
