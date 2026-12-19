import SwiftUI

enum PaymentState: Equatable {
    case idle, sending, sent, failed
}

struct CheckoutView: View {
    @State private var payment = PaymentState.idle
    @State private var checkScale = 0.6

    var body: some View {
        VStack(spacing: 24) {
            switch payment {
            case .sent:
                // The check mark pops in over 0.3 s.
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 64))
                    .scaleEffect(checkScale)
                    .onAppear { withAnimation(.spring(duration: 0.3)) { checkScale = 1 } }
                Text("Payment sent")
            case .failed:
                Image(systemName: "xmark.octagon.fill").font(.system(size: 64))
                Text("The card was declined")
            case .idle, .sending:
                Text("$24.00").font(.largeTitle)
            }
            Button(payment == .sending ? "Sending…" : "Pay") {
                Task { await pay() }
            }
            .buttonStyle(.borderedProminent)
            .disabled(payment == .sending)
        }
        .padding()
        .haptic(trigger: payment) { new in
            switch new {
            case .sent: .paymentSent
            case .failed: .paymentFailed
            case .idle, .sending: nil
            }
        }
    }

    private func pay() async {
        payment = .sending
        let ok = await PaymentService.charge(cents: 2400)
        payment = ok ? .sent : .failed
    }
}

enum PaymentService {
    static func charge(cents: Int) async -> Bool {
        try? await Task.sleep(for: .seconds(1.2))
        return cents > 0
    }
}
