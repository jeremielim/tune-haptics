import SwiftUI

struct ProfileView: View {
    @State private var name = ""
    @State private var savedCount = 0

    var body: some View {
        Form {
            TextField("Name", text: $name)
            Button("Save profile") { savedCount += 1 }
            if savedCount > 0 { Label("Saved", systemImage: "checkmark") }
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: savedCount)
    }
}
