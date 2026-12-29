#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if !os(macOS) && !os(watchOS)
        import CalderUIKit
        import Foundation
        import Testing
        import UIKit

        @MainActor struct UIViewRtlTests {

            // MARK: - isLayoutRtL Tests

            @Test(arguments: [
                (UISemanticContentAttribute.unspecified, true),
                (.playback, false),
                (.spatial, false),
                (.forceLeftToRight, false),
                (.forceRightToLeft, true)
            ])
            func `is layout RtL in a right to left hierarchy`(attribute: UISemanticContentAttribute, expected: Bool) {
                let view = makeView(attribute: attribute, inheriting: .rightToLeft)

                #expect(view.isLayoutRtL == expected)
                #expect((view.effectiveUserInterfaceLayoutDirection == .rightToLeft) == expected)
            }

            @Test(arguments: [
                (UISemanticContentAttribute.unspecified, false),
                (.playback, false),
                (.spatial, false),
                (.forceLeftToRight, false),
                (.forceRightToLeft, true)
            ])
            func `is layout RtL in a left to right hierarchy`(attribute: UISemanticContentAttribute, expected: Bool) {
                let view = makeView(attribute: attribute, inheriting: .leftToRight)

                #expect(view.isLayoutRtL == expected)
                #expect((view.effectiveUserInterfaceLayoutDirection == .rightToLeft) == expected)
            }

            @Test func `is layout RtL follows a direction overridden on the view`() {
                let view = makeView(attribute: .unspecified, inheriting: .rightToLeft)

                view.traitOverrides.layoutDirection = .leftToRight
                view.updateTraitsIfNeeded()

                #expect(!view.isLayoutRtL)
            }

            /// Returns a view with `attribute` whose superview has the layout direction `direction`.
            private func makeView(attribute: UISemanticContentAttribute, inheriting direction: UITraitEnvironmentLayoutDirection) -> UIView {
                let superview = UIView()
                superview.traitOverrides.layoutDirection = direction
                let view = UIView()
                view.semanticContentAttribute = attribute
                superview.addSubview(view)
                superview.updateTraitsIfNeeded()
                return view
            }
        }
    #endif

#endif
