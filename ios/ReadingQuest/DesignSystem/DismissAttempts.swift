import SwiftUI
import UIKit

/// Calls `onAttempt` when the reader swipes down a sheet that `interactiveDismissDisabled` keeps up. SwiftUI has
/// no hook for this; UIKit's `presentationControllerDidAttemptToDismiss` does. SwiftUI's own delegate keeps
/// getting every other call.
struct DismissAttempts: UIViewControllerRepresentable {
    var onAttempt: () -> Void

    func makeUIViewController(context _: Context) -> Hook {
        Hook(onAttempt: onAttempt)
    }

    func updateUIViewController(_ hook: Hook, context _: Context) {
        hook.relay.onAttempt = onAttempt
    }

    final class Hook: UIViewController {
        let relay: Relay

        init(onAttempt: @escaping () -> Void) {
            relay = Relay(onAttempt: onAttempt)
            super.init(nibName: nil, bundle: nil)
        }

        @available(*, unavailable)
        required init?(coder _: NSCoder) { nil }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            // The sheet's presentation controller, found from inside the sheet.
            guard let controller = parent?.presentationController ?? presentingSheet?.presentationController,
                  controller.delegate !== relay
            else { return }
            relay.original = controller.delegate
            controller.delegate = relay
        }

        private var presentingSheet: UIViewController? {
            var current: UIViewController? = self
            while let next = current?.parent {
                current = next
            }
            return current
        }
    }

    /// Answers the dismiss attempt and forwards everything else to SwiftUI's delegate.
    final class Relay: NSObject, UIAdaptivePresentationControllerDelegate {
        var onAttempt: () -> Void
        weak var original: UIAdaptivePresentationControllerDelegate?

        init(onAttempt: @escaping () -> Void) {
            self.onAttempt = onAttempt
        }

        func presentationControllerDidAttemptToDismiss(_ controller: UIPresentationController) {
            original?.presentationControllerDidAttemptToDismiss?(controller)
            onAttempt()
        }

        override func responds(to selector: Selector?) -> Bool {
            super.responds(to: selector) || (selector.map { original?.responds(to: $0) ?? false } ?? false)
        }

        override func forwardingTarget(for selector: Selector?) -> Any? {
            selector.map { original?.responds(to: $0) ?? false } == true ? original : super
                .forwardingTarget(for: selector)
        }
    }
}
