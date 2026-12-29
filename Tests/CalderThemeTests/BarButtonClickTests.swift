#if os(macOS)
    import AppKit
    import CalderTheme
    import SwiftUI
    import Testing

    @Suite(.serialized)
    @MainActor struct BarButtonClickTests {
        @Test(arguments: ButtonVariantSample.bar)
        func `a click anywhere within the padding activates the button`(sample: ButtonVariantSample) throws {
            var clicks = 0
            let button = sample.button(action: { clicks += 1 }, label: { Color.red.frame(width: 20, height: 20) })
            let size = NSHostingView(rootView: button).fittingSize
            // Every variant has horizontal padding.
            #expect(size.width >= 32)

            let window = NSWindow(contentRect: CGRect(x: 0, y: 0, width: 200, height: 200), styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: button.frame(width: 200, height: 200))
            window.orderFront(nil)
            window.contentView?.layoutSubtreeIfNeeded()
            defer { window.close() }

            let right = size.width / 2 - 1
            let top = size.height / 2 - 1
            for (x, y) in [(0, 0), (right, 0), (-right, 0), (0, top), (0, -top), (right, top), (-right, -top)] {
                clicks = 0
                try click(window, at: CGPoint(x: 100 + x, y: 100 + y))
                #expect(clicks == 1, "at (\(x), \(y)) from the center")
            }

            clicks = 0
            try click(window, at: CGPoint(x: 100 + size.width / 2 + 4, y: 100))
            #expect(clicks == 0, "outside the button")
        }

        private func click(_ window: NSWindow, at location: CGPoint) throws {
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                let event = try #require(NSEvent.mouseEvent(
                    with: type,
                    location: location,
                    modifierFlags: [],
                    timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: window.windowNumber,
                    context: nil,
                    eventNumber: 0,
                    clickCount: 1,
                    pressure: type == .leftMouseDown ? 1 : 0
                ))
                window.sendEvent(event)
            }
        }
    }
#endif
