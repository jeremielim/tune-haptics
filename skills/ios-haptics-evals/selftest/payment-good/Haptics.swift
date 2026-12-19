import SwiftUI

enum Haptic {
    case paymentSent, paymentFailed
    var feedback: SensoryFeedback {
        switch self {
        case .paymentSent: .success
        case .paymentFailed: .error
        }
    }
}

extension View {
    func haptic<T: Equatable>(trigger: T, _ choose: @escaping (T) -> Haptic?) -> some View {
        sensoryFeedback(trigger: trigger) { _, new in choose(new)?.feedback }
    }
}
