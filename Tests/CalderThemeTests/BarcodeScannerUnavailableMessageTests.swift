#if os(iOS) && !targetEnvironment(macCatalyst)
    import AVFoundation
    @testable import CalderTheme
    import Testing
    import UIKit

    /// The camera-permission message at the size of the smallest iPhone screen.
    @Suite(.serialized)
    @MainActor struct BarcodeScannerUnavailableMessageTests {
        @Test(arguments: [true, false])
        func `the permission message scrolls at the largest text size`(isSelector: Bool) throws {
            let window = present(isSelector: isSelector, textSize: .accessibilityExtraExtraExtraLarge)
            defer { window.isHidden = true }

            let scrollView = try #require(scrollView(in: window))

            #expect(scrollView.contentSize.height > scrollView.bounds.height)
            #expect(scrollView.bounds.height <= 568)
            #expect(scrollView.isScrollEnabled)
        }

        @Test(arguments: [true, false])
        func `the permission message doesn't scroll when it fits`(isSelector: Bool) {
            let window = present(isSelector: isSelector, textSize: .large)
            defer { window.isHidden = true }

            #expect(scrollView(in: window) == nil)
        }

        private func present(isSelector: Bool, textSize: UIContentSizeCategory) -> UIWindow {
            let access = FakeCameraAccess(status: .denied, grantsAccess: false)
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 568))
            window.traitOverrides.preferredContentSizeCategory = textSize
            if isSelector {
                let selector = BarcodeSelectorViewController()
                selector.isScannerSupported = true
                selector.isScannerAvailable = { false }
                selector.cameraAccess = access.access
                window.rootViewController = selector
            } else {
                let scanner = BarcodeScannerViewController()
                scanner.cameraAccess = access.access
                window.rootViewController = scanner
            }
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
            return window
        }

        private func scrollView(in view: UIView) -> UIScrollView? {
            view as? UIScrollView ?? view.subviews.lazy.compactMap { scrollView(in: $0) }.first
        }
    }
#endif
