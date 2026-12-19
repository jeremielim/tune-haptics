import SwiftUI

enum Haptic {
    case saved
    var feedback: SensoryFeedback {
        switch self {
        case .saved: .success
        }
    }
}

extension View {
    func haptic<T: Equatable>(_ haptic: Haptic, trigger: T) -> some View {
        sensoryFeedback(haptic.feedback, trigger: trigger)
    }
}
