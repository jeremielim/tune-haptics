import SwiftUI

enum Haptic {
    case amountStepped
    var feedback: SensoryFeedback? {
        switch self {
        case .amountStepped: .selection
        }
    }
}

extension View {
    func haptic<T: Equatable>(_ haptic: Haptic, trigger: T) -> some View {
        self.haptic(trigger: trigger) { _ in haptic }
    }

    func haptic<T: Equatable>(trigger: T, _ choose: @escaping (T) -> Haptic?) -> some View {
        sensoryFeedback(trigger: trigger) { _, new in choose(new)?.feedback }
    }
}
