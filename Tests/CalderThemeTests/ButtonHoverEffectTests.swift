#if os(visionOS)
    import CalderTheme
    import SwiftUI
    import Testing
    import UIKit

    /// The themed and bar buttons take part in the system's hover effect, which shows what a person is looking at.
    @Suite(.serialized)
    @MainActor struct ButtonHoverEffectTests {
        @Test(arguments: ButtonVariantSample.allCases)
        func `every variant has a hover effect of its own size`(sample: ButtonVariantSample) {
            let effects = HoverEffectRecorder.sizes(in: sample.button)

            #expect(effects.count == 1)
            #expect(effects.allSatisfy { $0 == HoverEffectRecorder.size(of: sample.button) }, "\(effects)")
        }

        @Test func `the segments of a segmented control have a hover effect`() {
            let control = SegmentedControl<Int>(
                items: [.init(id: 1, title: "One"), .init(id: 2, title: "Twenty-two")],
                selectedItem: .constant(1)
            )

            #expect(HoverEffectRecorder.sizes(in: control).count == 2)
        }

        @Test func `the system's highlight has the shape of the button`() throws {
            let frame = CGSize(width: 100, height: 40)
            let label = Color.clear.frame(width: frame.width, height: frame.height)

            // A corner radius of half the height is a capsule.
            let capsule = Button(action: {}, label: { label }).applyThemedStyle(variant: .pill(bg: Color.blue, fg: Color.white))
            let highlight = try #require(HoverEffectRecorder.highlight(in: capsule))
            #expect(highlight.cornerRadius == highlight.bounds.height / 2)

            let bar = Button(action: {}, label: { label }).buttonStyle(BarButtonStyle(variant: .primary))
            let barHighlight = try #require(HoverEffectRecorder.highlight(in: bar))
            #expect(barHighlight.cornerRadius == barHighlight.bounds.height / 2)

            let rounded = Button(action: {}, label: { label }).applyThemedStyle()
            #expect(try #require(HoverEffectRecorder.highlight(in: rounded)).cornerRadius == 12)

            let link = Button(action: {}, label: { label }).applyThemedStyle(variant: .link())
            #expect(try #require(HoverEffectRecorder.highlight(in: link)).cornerRadius == 0)
        }
    }
#endif
