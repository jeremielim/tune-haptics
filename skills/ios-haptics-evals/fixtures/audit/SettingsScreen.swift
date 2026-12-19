import SwiftUI
import UIKit

struct SettingsScreen: View {
    @State private var notifications = true

    var body: some View {
        Form {
            Toggle("Notifications", isOn: $notifications)
                .sensoryFeedback(.selection, trigger: notifications)
            Button("Help") {
                UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            }
        }
    }
}
