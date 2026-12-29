#if canImport(Darwin)
    #if canImport(CoreGraphics)
        import CoreGraphics
        import Foundation

        // MARK: - Initializers
        public extension CGPoint {

            /// Initializes a `CGPoint` with specified x and y coordinates.
            /// - Parameters:
            ///   - x: The x-coordinate.
            ///   - y: The y-coordinate.
            init(_ x: CGFloat, _ y: CGFloat) {
                self.init(x: x, y: y)
            }

            /// Initializes a `CGPoint` with a specified x-coordinate and a y-coordinate of 0.
            /// - Parameter x: The x-coordinate.
            init(x: CGFloat) {
                self.init(x: x, y: 0)
            }

            /// Initializes a `CGPoint` with a specified y-coordinate and an x-coordinate of 0.
            /// - Parameter y: The y-coordinate.
            init(y: CGFloat) {
                self.init(x: 0, y: y)
            }
        }

        // MARK: - Utilities
        public extension CGPoint {

            /// Checks if the current point is near another point within a given tolerance.
            /// - Parameters:
            ///   - point: The other `CGPoint` to compare against.
            ///   - tolerance: The value that the differences in x and in y must both be less than for the points to be considered "near". Defaults to 15.0.
            /// - Returns: `true` if both differences are less than the tolerance, `false` otherwise, also when one is equal to it.
            func isNear(other point: CGPoint, tolerance: CGFloat = 15.0) -> Bool {
                let diffX = abs(x - point.x)
                let diffY = abs(y - point.y)
                guard diffX < tolerance, diffY < tolerance else {
                    return false
                }
                return true
            }
        }

        // MARK: - Debugging
        public extension CGPoint {

            /// A debugging description that names the type and labels its components, such as `CGPoint(x: 1.0, y: 2.0)`.
            var labeledDebugDescription: String {
                "CGPoint(x: \(x), y: \(y))"
            }

            /// The previous name of ``labeledDebugDescription``.
            ///
            /// Renamed because it collides with Apple's `debugDescription`: while this deprecated member exists,
            /// direct `debugDescription` calls are ambiguous in code that also imports Core Graphics. It will be
            /// removed in the next major version.
            @available(*, deprecated, renamed: "labeledDebugDescription")
            var debugDescription: String {
                labeledDebugDescription
            }
        }
    #endif

#endif
