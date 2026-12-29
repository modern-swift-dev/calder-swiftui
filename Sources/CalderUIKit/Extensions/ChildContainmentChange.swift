#if canImport(Darwin)
    #if !os(macOS) && !os(watchOS)
        import UIKit

        /// The latest unfinished change of a child view controller's containment.
        ///
        /// A child refers to its current change only. An animation that ends compares that change with the one it
        /// started, by identity, to know whether a later transition or fade has taken over.
        @MainActor final class ChildContainmentChange {
            /// The direction of a change.
            enum Kind {
                /// The child is being shown.
                case arrival
                /// The child is fading out and gets `alpha` back once it's removed.
                case departure(alpha: CGFloat)
            }

            let kind: Kind

            /// The parent the child arrives in or leaves.
            private(set) weak var parent: UIViewController?

            /// The child shown instead of a leaving one.
            private(set) weak var replacement: UIViewController?

            /// Whether the leaving child has received `willMove(toParent: nil)`.
            let hasAnnouncedDeparture: Bool

            init(kind: Kind, parent: UIViewController?, replacement: UIViewController? = nil, hasAnnouncedDeparture: Bool = false) {
                self.kind = kind
                self.parent = parent
                self.replacement = replacement
                self.hasAnnouncedDeparture = hasAnnouncedDeparture
            }
        }
    #endif
#endif
