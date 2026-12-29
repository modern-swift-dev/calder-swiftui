#if canImport(Darwin)
    #if !os(macOS) && !os(watchOS)
        import UIKit

        /// A non-interactive view backed by a `CAGradientLayer`, used by `UIView.setViewGradient` so the gradient
        /// follows its host view's bounds through autoresizing.
        final class GradientLayerView: UIView {

            override static var layerClass: AnyClass {
                CAGradientLayer.self
            }

            /// The gradient's colors, which can be dynamic. The layer has their values for the current appearance.
            private var colors: [UIColor] = []

            /// The backing gradient layer.
            var gradientLayer: CAGradientLayer {
                guard let gradientLayer = layer as? CAGradientLayer else {
                    preconditionFailure("GradientLayerView.layerClass must be CAGradientLayer")
                }
                return gradientLayer
            }

            override init(frame: CGRect) {
                super.init(frame: frame)
                isUserInteractionEnabled = false
                autoresizingMask = [.flexibleWidth, .flexibleHeight]
                registerForTraitChanges(UITraitCollection.systemTraitsAffectingColorAppearance) { (view: Self, _) in
                    view.setColors(view.colors, compatibleWith: view.traitCollection)
                }
            }

            /// Sets the gradient's colors, resolved with `traits` until the view's appearance changes.
            /// - Parameters:
            ///   - colors: The colors, in the order of the layer's locations.
            ///   - traits: The traits of the host view. Those of this view aren't up to date right after it's inserted.
            func setColors(_ colors: [UIColor], compatibleWith traits: UITraitCollection) {
                self.colors = colors
                gradientLayer.colors = colors.map { $0.resolvedColor(with: traits).cgColor }
            }

            @available(*, unavailable)
            required init?(coder: NSCoder) {
                fatalError("init(coder:) has not been implemented")
            }
        }
    #endif
#endif
