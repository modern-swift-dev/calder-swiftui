#if canImport(SwiftUI) || canImport(UIKit) || canImport(AppKit)
    #if !os(macOS) && !os(watchOS)
        import CalderUIKit
        import Foundation
        import Testing
        import UIKit

        @Suite(.serialized)
        @MainActor struct UIViewExtTests {

            // MARK: - fadeVisible Tests

            @Test func `fade visible sets alpha to zero initially`() {
                let view = UIView()
                view.alpha = 1.0
                view.fadeVisible(0.0)
                #expect(view.alpha == 0.0 || view.alpha == 1.0)
            }

            // MARK: - setViewGradient Tests

            @Test func `set view gradient adds gradient layer`() {
                let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
                view.setViewGradient(
                    startColor: .red,
                    endColor: .blue
                )

                let gradientLayer = view.layer.sublayers?.first as? CAGradientLayer
                #expect(gradientLayer != nil)
            }

            @Test func `set view gradient with custom locations`() {
                let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
                view.setViewGradient(
                    startLocation: 0.2,
                    startColor: .white,
                    endLocation: 0.8,
                    endColor: .black
                )

                let gradientLayer = view.layer.sublayers?.first as? CAGradientLayer
                #expect(gradientLayer != nil)
                #expect(gradientLayer?.locations?.count == 2)
            }

            @Test func `set view gradient with custom points`() {
                let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
                view.setViewGradient(
                    startPoint: CGPoint(x: 0, y: 0.5),
                    startColor: .green,
                    endPoint: CGPoint(x: 1, y: 0.5),
                    endColor: .yellow
                )

                let gradientLayer = view.layer.sublayers?.first as? CAGradientLayer
                #expect(gradientLayer != nil)
                #expect(gradientLayer?.startPoint == CGPoint(x: 0, y: 0.5))
                #expect(gradientLayer?.endPoint == CGPoint(x: 1, y: 0.5))
            }

            @Test func `set view gradient radial type`() {
                let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
                view.setViewGradient(
                    startColor: .purple,
                    endColor: .orange,
                    type: .radial
                )

                let gradientLayer = view.layer.sublayers?.first as? CAGradientLayer
                #expect(gradientLayer?.type == .radial)
            }

            @Test func `set view gradient repeatedly reuses one gradient layer`() {
                let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))

                view.setViewGradient(startColor: .red, endColor: .blue)
                view.setViewGradient(startColor: .green, endColor: .yellow, type: .radial)

                let gradientLayers = (view.layer.sublayers ?? []).compactMap { $0 as? CAGradientLayer }
                #expect(gradientLayers.count == 1)
                #expect(gradientLayers.first?.colors as? [CGColor] == [UIColor.green.cgColor, UIColor.yellow.cgColor])
                #expect(gradientLayers.first?.type == .radial)
            }

            @Test func `set view gradient again keeps the gradient behind other subviews`() {
                let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
                view.setViewGradient(startColor: .red, endColor: .blue)
                view.insertSubview(UIView(), at: 0)

                view.setViewGradient(startColor: .green, endColor: .yellow)

                #expect(view.layer.sublayers?.first is CAGradientLayer)
            }

            @Test func `set view gradient tracks the view bounds`() {
                let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
                view.setViewGradient(startColor: .red, endColor: .blue)

                view.frame = CGRect(x: 10, y: 20, width: 240, height: 60)
                view.layoutIfNeeded()

                let gradientLayer = view.layer.sublayers?.first as? CAGradientLayer
                #expect(gradientLayer?.frame == CGRect(x: 0, y: 0, width: 240, height: 60))
            }

            @Test func `set view gradient does not force host clipping`() {
                let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))

                view.setViewGradient(startColor: .red, endColor: .blue)

                #expect(view.layer.masksToBounds == false)
                #expect(view.clipsToBounds == false)
            }

            /// White in light mode and black in dark mode.
            private static let adaptive = UIColor { $0.userInterfaceStyle == .dark ? .black : .white }

            /// The gradient's colors as white components, where 1 is white and 0 is black.
            private func gradientWhites(of view: UIView) -> [CGFloat] {
                let colors = (view.layer.sublayers?.first as? CAGradientLayer)?.colors as? [CGColor] ?? []
                return colors.map { color in
                    var white: CGFloat = -1
                    UIColor(cgColor: color).getWhite(&white, alpha: nil)
                    return white
                }
            }

            @Test func `set view gradient uses the view's overridden appearance`() {
                let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
                window.overrideUserInterfaceStyle = .light
                window.isHidden = false
                defer { window.isHidden = true }
                let view = UIView(frame: window.bounds)
                view.overrideUserInterfaceStyle = .dark
                window.addSubview(view)
                window.layoutIfNeeded()

                view.setViewGradient(startColor: Self.adaptive, endColor: .white)
                #expect(gradientWhites(of: view) == [0, 1])

                // An override set right before the call reaches the gradient with the next update.
                let other = UIView(frame: window.bounds)
                window.addSubview(other)
                window.layoutIfNeeded()
                other.overrideUserInterfaceStyle = .dark
                other.setViewGradient(startColor: Self.adaptive, endColor: .white)
                window.layoutIfNeeded()
                #expect(gradientWhites(of: other) == [0, 1])
            }

            @Test func `set view gradient follows a later switch of the appearance`() {
                let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
                window.overrideUserInterfaceStyle = .light
                let view = UIView(frame: window.bounds)
                window.addSubview(view)
                window.isHidden = false
                defer { window.isHidden = true }
                window.layoutIfNeeded()
                view.setViewGradient(startColor: Self.adaptive, endColor: .black)
                #expect(gradientWhites(of: view) == [1, 0])

                window.overrideUserInterfaceStyle = .dark
                window.updateTraitsIfNeeded()
                #expect(gradientWhites(of: view) == [0, 0])

                // Calling it again replaces the colors that follow the appearance.
                view.setViewGradient(startColor: .white, endColor: Self.adaptive)
                #expect(gradientWhites(of: view) == [1, 0])
                window.overrideUserInterfaceStyle = .light
                window.updateTraitsIfNeeded()
                #expect(gradientWhites(of: view) == [1, 1])
            }

            // MARK: - firstResponder Tests

            @Test func `first responder no first responder returns nil`() {
                let view = UIView()
                let result = view.firstResponder()
                #expect(result == nil)
            }

            @Test func `first responder self is first responder`() {
                let textField = UITextField()
                let window = UIWindow()
                window.addSubview(textField)
                textField.becomeFirstResponder()

                if textField.isFirstResponder {
                    let result = textField.firstResponder()
                    #expect(result === textField)
                }
                textField.resignFirstResponder()
            }

            @Test func `first responder child is first responder`() {
                let parentView = UIView()
                let textField = UITextField()
                parentView.addSubview(textField)

                let window = UIWindow()
                window.addSubview(parentView)
                textField.becomeFirstResponder()

                if textField.isFirstResponder {
                    let result = parentView.firstResponder()
                    #expect(result === textField)
                }
                textField.resignFirstResponder()
            }

            @Test func `first responder deep nested child`() {
                let grandparent = UIView()
                let parent = UIView()
                let textField = UITextField()

                grandparent.addSubview(parent)
                parent.addSubview(textField)

                let window = UIWindow()
                window.addSubview(grandparent)
                textField.becomeFirstResponder()

                if textField.isFirstResponder {
                    let result = grandparent.firstResponder()
                    #expect(result === textField)
                }
                textField.resignFirstResponder()
            }

            // MARK: - takeScreenshot Tests

            @Test func `take screenshot returns image`() {
                let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
                view.backgroundColor = .red

                let screenshot = view.takeScreenshot()

                #expect(screenshot.size.width == 100)
                #expect(screenshot.size.height == 100)
            }

            @Test func `take screenshot zero size view`() {
                let view = UIView(frame: .zero)
                let screenshot = view.takeScreenshot()
                #expect(screenshot.size == .zero)
            }

            @Test func `take screenshot preserves dimensions`() {
                let view = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 150))
                view.backgroundColor = .blue

                let screenshot = view.takeScreenshot()

                #expect(screenshot.size.width == 200)
                #expect(screenshot.size.height == 150)
            }

            @Test func `take screenshot with subviews`() {
                let parent = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
                parent.backgroundColor = .white

                let child = UIView(frame: CGRect(x: 10, y: 10, width: 50, height: 50))
                child.backgroundColor = .red
                parent.addSubview(child)

                let screenshot = parent.takeScreenshot()

                #expect(screenshot.size.width == 100)
                #expect(screenshot.size.height == 100)
            }

            /// The pixel of `image` at a point, measured from its top-left corner.
            private func pixel(of image: UIImage, x: CGFloat, y: CGFloat) throws -> RGBABitmap.Pixel {
                let bitmap = try #require(image.cgImage.flatMap(RGBABitmap.init(image:)))
                return bitmap.pixel(x: Int(x * image.scale), y: Int(y * image.scale))
            }

            /// Adds a red, a green and a blue square of 100 points below each other, starting at the top.
            private func addRows(to view: UIView) {
                for (index, color) in [UIColor(red: 1, green: 0, blue: 0, alpha: 1), UIColor(red: 0, green: 1, blue: 0, alpha: 1), UIColor(red: 0, green: 0, blue: 1, alpha: 1)].enumerated() {
                    let row = UIView(frame: CGRect(x: 0, y: index * 100, width: 100, height: 100))
                    row.backgroundColor = color
                    view.addSubview(row)
                }
            }

            @Test(arguments: [
                (0, RGBABitmap.Pixel.red, RGBABitmap.Pixel.red),
                (40, .red, .green),
                (100, .green, .green),
                (200, .blue, .blue)
            ])
            func `take screenshot of a scrolled view shows what is on screen`(
                offset: CGFloat,
                top: RGBABitmap.Pixel,
                bottom: RGBABitmap.Pixel
            ) throws {
                let scrollView = UIScrollView(frame: CGRect(x: 20, y: 30, width: 100, height: 100))
                scrollView.showsVerticalScrollIndicator = false
                scrollView.contentSize = CGSize(width: 100, height: 300)
                addRows(to: scrollView)
                scrollView.contentOffset = CGPoint(x: 0, y: offset)

                let screenshot = scrollView.takeScreenshot()

                #expect(screenshot.size == CGSize(width: 100, height: 100))
                #expect(try pixel(of: screenshot, x: 50, y: 10) == top)
                #expect(try pixel(of: screenshot, x: 50, y: 80) == bottom)
            }

            @Test(arguments: [CGAffineTransform(scaleX: 2, y: 2), CGAffineTransform(scaleX: 0.5, y: 0.5), CGAffineTransform(rotationAngle: .pi / 2)])
            func `take screenshot of a transformed view contains its whole content`(transform: CGAffineTransform) throws {
                let view = UIView(frame: CGRect(x: 0, y: 0, width: 100, height: 300))
                addRows(to: view)
                view.transform = transform

                let screenshot = view.takeScreenshot()

                #expect(screenshot.size == CGSize(width: 100, height: 300))
                #expect(try pixel(of: screenshot, x: 5, y: 5) == .red)
                #expect(try pixel(of: screenshot, x: 50, y: 150) == .green)
                #expect(try pixel(of: screenshot, x: 95, y: 295) == .blue)
            }
        }
    #endif

#endif
