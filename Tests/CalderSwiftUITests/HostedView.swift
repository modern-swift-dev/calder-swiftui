#if canImport(SwiftUI) && !os(watchOS)
    import SwiftUI

    #if canImport(UIKit)
        import UIKit
    #else
        import AppKit
    #endif

    /// A view hosted in a window whose appearance can change while the view is displayed.
    @MainActor final class HostedView {
        #if canImport(UIKit)
            private let window: UIWindow
        #else
            private let window: NSWindow
        #endif

        init(_ view: some View, size: CGSize) {
            #if canImport(UIKit)
                let controller = UIHostingController(rootView: view)
                // The safe area of a TV is wider than a small window.
                controller.safeAreaRegions = []
                window = UIWindow(frame: CGRect(origin: .zero, size: size))
                window.rootViewController = controller
                window.isHidden = false
            #else
                _ = NSApplication.shared
                window = NSWindow(contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false
                window.contentView = NSHostingView(rootView: view)
            #endif
        }

        func close() {
            #if canImport(UIKit)
                window.isHidden = true
            #else
                window.close()
            #endif
        }

        /// Switches the appearance of the window, as the system does when the user turns on dark mode.
        func setAppearance(_ scheme: ColorScheme) {
            #if canImport(UIKit)
                window.overrideUserInterfaceStyle = scheme == .dark ? .dark : .light
            #else
                window.appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
            #endif
        }

        /// Lays out and draws the view until `condition` accepts its pixels.
        ///
        /// Returns the last bitmap drawn, accepted or not, and `nil` when the view can't be drawn.
        func bitmap(until condition: (RenderedBitmap) -> Bool) async -> RenderedBitmap? {
            var last: RenderedBitmap?
            for _ in 0 ..< 100 {
                last = draw().flatMap(RenderedBitmap.init(image:))
                if let last, condition(last) {
                    break
                }
                try? await Task.sleep(for: .milliseconds(10))
            }
            return last
        }

        private func draw() -> CGImage? {
            #if canImport(UIKit)
                window.layoutIfNeeded()
                let format = UIGraphicsImageRendererFormat()
                format.scale = 1
                return UIGraphicsImageRenderer(size: window.bounds.size, format: format).image { context in
                    window.layer.render(in: context.cgContext)
                }.cgImage
            #else
                guard let view = window.contentView, let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
                    return nil
                }
                view.layoutSubtreeIfNeeded()
                view.cacheDisplay(in: view.bounds, to: bitmap)
                return bitmap.cgImage
            #endif
        }
    }
#endif
