#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if !os(macOS) && !os(watchOS)
        import CalderUIKit
        import Combine
        import Foundation
        import Testing
        import UIKit

        /// Posts keyboard notifications to the shared notification center, so the tests must not overlap.
        @Suite(.serialized)
        @MainActor struct UIScrollViewExtTests {

            // MARK: - scrollToSubview Tests

            @Test func `scroll to subview reveals a subview below the visible area`() async throws {
                let scrollView = UIScrollView(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
                scrollView.contentSize = CGSize(width: 200, height: 1000)

                let subview = UIView(frame: CGRect(x: 50, y: 800, width: 100, height: 100))
                scrollView.addSubview(subview)

                scrollView.scrollToSubview(subview)

                // The subview's bottom edge (900) aligns with the bottom of the 200 point viewport.
                try await waitUntil { scrollView.contentOffset.y == 700 }
            }

            @Test func `scroll to subview reveals a subview above the visible area`() async throws {
                let scrollView = UIScrollView(frame: CGRect(x: 0, y: 0, width: 200, height: 200))
                scrollView.contentSize = CGSize(width: 200, height: 1000)
                scrollView.contentOffset = CGPoint(x: 0, y: 500)

                let subview = UIView(frame: CGRect(x: 0, y: 0, width: 50, height: 50))
                scrollView.addSubview(subview)

                scrollView.scrollToSubview(subview)

                try await waitUntil { scrollView.contentOffset.y == 0 }
            }

            #if !os(tvOS) && !os(visionOS)
                private final class AccessoryView: UIView {
                    private let accessory = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 44))

                    override var inputAccessoryView: UIView? {
                        accessory
                    }
                }

                /// The accessory view covers the last 44 points of the 400 point viewport when scrolling down.
                @Test(arguments: [(start: 1000.0, end: 300.0), (start: 0.0, end: 0.0)])
                func `scroll to subview shows a field with an accessory view above it`(offset: (start: Double, end: Double)) async throws {
                    let scrollView = UIScrollView(frame: CGRect(x: 0, y: 0, width: 200, height: 400))
                    scrollView.contentSize = CGSize(width: 200, height: 2000)
                    scrollView.contentOffset.y = offset.start
                    let field = AccessoryView(frame: CGRect(x: 0, y: 300, width: 200, height: 34))
                    scrollView.addSubview(field)

                    scrollView.scrollToSubview(field)

                    try await waitUntil { scrollView.contentOffset.y == offset.end }
                }

                @Test func `scroll to subview shows a field with an accessory view below the visible area`() async throws {
                    let scrollView = UIScrollView(frame: CGRect(x: 0, y: 0, width: 200, height: 400))
                    scrollView.contentSize = CGSize(width: 200, height: 2000)
                    let field = AccessoryView(frame: CGRect(x: 0, y: 1000, width: 200, height: 34))
                    scrollView.addSubview(field)

                    scrollView.scrollToSubview(field)

                    // The accessory's bottom edge (1000 + 34 + 44) aligns with the bottom of the viewport.
                    try await waitUntil { scrollView.contentOffset.y == 678 }
                }

                @Test func `scroll to subview shows a tall field whose accessory view doesn't fit`() async throws {
                    let scrollView = UIScrollView(frame: CGRect(x: 0, y: 0, width: 200, height: 400))
                    scrollView.contentSize = CGSize(width: 200, height: 2000)
                    let field = AccessoryView(frame: CGRect(x: 0, y: 1000, width: 200, height: 380))
                    scrollView.addSubview(field)

                    scrollView.scrollToSubview(field)

                    try await waitUntil { scrollView.contentOffset.y == 1000 }
                }
            #endif

            // MARK: - adjustInset Tests

            @Test func `adjust inset to center vertically`() {
                let scrollView = UIScrollView(frame: CGRect(x: 0, y: 0, width: 300, height: 500))
                scrollView.contentSize = CGSize(width: 300, height: 200)

                scrollView.adjustInset(toCenterVertically: 0)

                // (500 - 200) / 2
                #expect(scrollView.contentInset.top == 150)
            }

            @Test func `adjust inset to center vertically with bottom delta`() {
                let scrollView = UIScrollView(frame: CGRect(x: 0, y: 0, width: 300, height: 500))
                scrollView.contentSize = CGSize(width: 300, height: 200)

                scrollView.adjustInset(toCenterVertically: 100)

                // (500 - 200 - 100) / 2
                #expect(scrollView.contentInset.top == 100)
            }

            @Test func `adjust inset content larger than bounds`() {
                let scrollView = UIScrollView(frame: CGRect(x: 0, y: 0, width: 300, height: 200))
                scrollView.contentInset.top = 40
                scrollView.contentSize = CGSize(width: 300, height: 500)

                scrollView.adjustInset(toCenterVertically: 0)

                #expect(scrollView.contentInset.top == 0)
            }

            @Test func `adjust inset centers the content in the safe area`() {
                let hosted = HostedScrollView(contentHeight: 200, safeArea: UIEdgeInsets(top: 100, left: 0, bottom: 40, right: 0))
                defer { hosted.close() }

                hosted.scrollView.adjustInset(toCenterVertically: 0)

                #expect(abs(hosted.spaceAboveContent - hosted.spaceBelowContent(covered: 0)) < 1)
            }

            @Test func `adjust inset counts the safe area below a keyboard once`() {
                let hosted = HostedScrollView(contentHeight: 200, safeArea: UIEdgeInsets(top: 100, left: 0, bottom: 40, right: 0))
                defer { hosted.close() }

                hosted.scrollView.adjustInset(toCenterVertically: 300)

                #expect(abs(hosted.spaceAboveContent - hosted.spaceBelowContent(covered: 300)) < 1)
            }

            // MARK: - setupKeyboardAutoAdjustment Tests

            #if !os(tvOS)
                @Test func `keyboard auto adjustment insets the bottom by the covered height`() {
                    let scrollView = UIScrollView(frame: CGRect(x: 0, y: 0, width: 300, height: 500))
                    scrollView.contentInset.bottom = 10
                    scrollView.contentSize = CGSize(width: 300, height: 100)
                    let cancellable = scrollView.setupKeyboardAutoAdjustment(keepCentered: false)
                    defer { cancellable?.cancel() }

                    // The notification applies immediately, without waiting for a run loop mode such as scroll tracking.
                    postKeyboardFrame(CGRect(x: 0, y: 300, width: 300, height: 200))
                    #expect(scrollView.contentInset.bottom == 210)
                    #expect(scrollView.contentInset.top == 0)
                }

                @Test func `keyboard auto adjustment keep centered`() {
                    let scrollView = UIScrollView(frame: CGRect(x: 0, y: 0, width: 300, height: 500))
                    scrollView.contentSize = CGSize(width: 300, height: 100)
                    let cancellable = scrollView.setupKeyboardAutoAdjustment(keepCentered: true)
                    defer { cancellable?.cancel() }

                    // The top inset centers the content above the keyboard: (500 - 100 - 200) / 2.
                    postKeyboardFrame(CGRect(x: 0, y: 300, width: 300, height: 200))
                    #expect(scrollView.contentInset.top == 100)
                    #expect(scrollView.contentInset.bottom == 200)
                }

                #if !os(visionOS)
                    @Test(arguments: [0.0, 200.0]) func `keyboard adjustment covers the keyboard wherever the window is`(windowTop: Double) {
                        let window = UIWindow(frame: CGRect(x: 0, y: windowTop, width: 300, height: 800 - windowTop))
                        window.isHidden = false
                        defer { window.isHidden = true }
                        let scrollView = UIScrollView(frame: window.bounds)
                        scrollView.contentInsetAdjustmentBehavior = .never
                        window.addSubview(scrollView)
                        let cancellable = scrollView.setupKeyboardAutoAdjustment(keepCentered: false)
                        defer { cancellable?.cancel() }

                        // The keyboard's frame is in screen coordinates: it covers the last 300 points of the window.
                        postKeyboardFrame(CGRect(x: 0, y: 500, width: 300, height: 300))

                        #expect(scrollView.contentInset.bottom == 300)
                    }
                #endif

                @Test func `cancelling with the keyboard up removes its inset`() {
                    let hosted = HostedScrollView(contentHeight: 100, safeArea: .zero)
                    defer { hosted.close() }
                    let scrollView = hosted.scrollView
                    scrollView.contentInset.bottom = 10
                    let first = scrollView.setupKeyboardAutoAdjustment(keepCentered: true)
                    postKeyboardFrame(shownKeyboard)
                    #expect(scrollView.contentInset.bottom == 210)

                    first?.cancel()
                    #expect(scrollView.contentInset == UIEdgeInsets(top: 0, left: 0, bottom: 10, right: 0))

                    let second = scrollView.setupKeyboardAutoAdjustment(keepCentered: true)
                    postKeyboardFrame(shownKeyboard)
                    #expect(scrollView.contentInset.bottom == 210)
                    postKeyboardFrame(hiddenKeyboard)
                    #expect(scrollView.contentInset == UIEdgeInsets(top: 0, left: 0, bottom: 10, right: 0))
                    second?.cancel()
                }

                @Test func `releasing the cancellable with the keyboard up removes its inset`() {
                    let hosted = HostedScrollView(contentHeight: 100, safeArea: .zero)
                    defer { hosted.close() }
                    let scrollView = hosted.scrollView
                    scrollView.contentInset.bottom = 10
                    var cancellable = scrollView.setupKeyboardAutoAdjustment(keepCentered: false)
                    postKeyboardFrame(shownKeyboard)
                    #expect(cancellable != nil)
                    cancellable = nil
                    #expect(scrollView.contentInset.bottom == 10)
                }

                @Test func `keyboard adjustment counts the safe area once`() {
                    let hosted = HostedScrollView(contentHeight: 2000, safeArea: UIEdgeInsets(top: 0, left: 0, bottom: 34, right: 0))
                    defer { hosted.close() }
                    hosted.scrollView.contentInset.bottom = 10
                    let cancellable = hosted.scrollView.setupKeyboardAutoAdjustment(keepCentered: false)
                    defer { cancellable?.cancel() }

                    postKeyboardFrame(CGRect(x: 0, y: 500, width: 300, height: 300))
                    // The 300 points the keyboard covers, and the caller's 10.
                    #expect(hosted.scrollView.adjustedContentInset.bottom == 310)

                    // A keyboard within the safe area, such as a floating shortcut bar, covers nothing more.
                    postKeyboardFrame(CGRect(x: 0, y: 780, width: 300, height: 20))
                    #expect(hosted.scrollView.contentInset.bottom == 10)
                }

                @Test func `short content counts the safe area once above the keyboard`() {
                    let hosted = HostedScrollView(contentHeight: 600, safeArea: UIEdgeInsets(top: 0, left: 0, bottom: 34, right: 0))
                    defer { hosted.close() }
                    let cancellable = hosted.scrollView.setupKeyboardAutoAdjustment(keepCentered: false)
                    defer { cancellable?.cancel() }

                    postKeyboardFrame(CGRect(x: 0, y: 500, width: 300, height: 300))

                    #expect(hosted.scrollView.adjustedContentInset.bottom == 300)
                }

                @Test func `keyboard adjustment keeps insets changed after setup`() {
                    let hosted = HostedScrollView(contentHeight: 100, safeArea: .zero)
                    defer { hosted.close() }
                    let scrollView = hosted.scrollView
                    scrollView.contentInset.bottom = 10
                    let cancellable = scrollView.setupKeyboardAutoAdjustment(keepCentered: false)
                    defer { cancellable?.cancel() }

                    scrollView.contentInset.bottom = 100
                    postKeyboardFrame(shownKeyboard)
                    #expect(scrollView.contentInset.bottom == 300)

                    // Added to the current value, with the keyboard up.
                    scrollView.contentInset.bottom += 50
                    postKeyboardFrame(hiddenKeyboard)
                    #expect(scrollView.contentInset.bottom == 150)

                    // Assigned, with the keyboard up.
                    postKeyboardFrame(shownKeyboard)
                    scrollView.contentInset.bottom = 40
                    postKeyboardFrame(hiddenKeyboard)
                    #expect(scrollView.contentInset.bottom == 40)
                }

                @Test func `keep centered restores the top inset`() {
                    let hosted = HostedScrollView(contentHeight: 100, safeArea: .zero)
                    defer { hosted.close() }
                    let scrollView = hosted.scrollView
                    scrollView.contentInset.bottom = 0
                    scrollView.contentInset.top = 20
                    let cancellable = scrollView.setupKeyboardAutoAdjustment(keepCentered: true)

                    // (800 - 100 - 200) / 2
                    postKeyboardFrame(shownKeyboard)
                    #expect(scrollView.contentInset.top == 250)
                    postKeyboardFrame(hiddenKeyboard)
                    #expect(scrollView.contentInset.top == 20)

                    postKeyboardFrame(shownKeyboard)
                    scrollView.contentInset.top = 30
                    postKeyboardFrame(hiddenKeyboard)
                    #expect(scrollView.contentInset.top == 30)

                    postKeyboardFrame(shownKeyboard)
                    cancellable?.cancel()
                    #expect(scrollView.contentInset.top == 30)
                }

                @Test func `keep centered centers between the safe area and the keyboard`() {
                    let hosted = HostedScrollView(contentHeight: 200, safeArea: UIEdgeInsets(top: 100, left: 0, bottom: 40, right: 0))
                    defer { hosted.close() }
                    let cancellable = hosted.scrollView.setupKeyboardAutoAdjustment(keepCentered: true)
                    defer { cancellable?.cancel() }

                    postKeyboardFrame(CGRect(x: 0, y: 500, width: 300, height: 300))

                    #expect(abs(hosted.spaceAboveContent - hosted.spaceBelowContent(covered: 300)) < 1)
                }

                /// Covers the last 200 points of a `HostedScrollView`.
                private let shownKeyboard = CGRect(x: 0, y: 600, width: 300, height: 200)
                private let hiddenKeyboard = CGRect(x: 0, y: 800, width: 300, height: 200)

                private func postKeyboardFrame(_ frame: CGRect) {
                    NotificationCenter.default.post(
                        name: UIResponder.keyboardWillChangeFrameNotification,
                        object: nil,
                        userInfo: [UIResponder.keyboardFrameEndUserInfoKey: NSValue(cgRect: frame)]
                    )
                }
            #endif

            // MARK: - Helpers

            /// A scroll view that fills an 800 point window with a safe area.
            @MainActor private final class HostedScrollView {
                let scrollView = UIScrollView()
                private let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 800))

                init(contentHeight: CGFloat, safeArea: UIEdgeInsets) {
                    let controller = UIViewController()
                    scrollView.frame = window.bounds
                    controller.view.addSubview(scrollView)
                    window.rootViewController = controller
                    window.isHidden = false
                    // The window has a safe area of its own.
                    let own = controller.view.safeAreaInsets
                    controller.additionalSafeAreaInsets = UIEdgeInsets(
                        top: safeArea.top - own.top,
                        left: safeArea.left - own.left,
                        bottom: safeArea.bottom - own.bottom,
                        right: safeArea.right - own.right
                    )
                    window.layoutIfNeeded()
                    scrollView.contentSize = CGSize(width: 300, height: contentHeight)
                    #expect(scrollView.safeAreaInsets == safeArea)
                }

                /// The space between the top of the safe area and the content, at rest.
                var spaceAboveContent: CGFloat {
                    scrollView.adjustedContentInset.top - scrollView.safeAreaInsets.top
                }

                /// The space between the content, at rest, and the bottom of the safe area or the keyboard.
                func spaceBelowContent(covered: CGFloat) -> CGFloat {
                    800 - max(scrollView.safeAreaInsets.bottom, covered) - scrollView.adjustedContentInset.top - scrollView.contentSize.height
                }

                func close() {
                    window.isHidden = true
                }
            }

            private func waitUntil(_ condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async throws {
                let deadline = ContinuousClock.now.advanced(by: .seconds(10))
                while !condition(), ContinuousClock.now < deadline {
                    try await Task.sleep(for: .milliseconds(10))
                }
                #expect(condition(), sourceLocation: sourceLocation)
            }
        }
    #endif

#endif
