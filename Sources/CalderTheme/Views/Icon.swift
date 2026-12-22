#if canImport(SwiftUI)
    import Foundation
    import SFSafeSymbols
    import SwiftUI

    /// An SF Symbol as a view. It takes its size and color from the environment, like `Image(systemName:)`.
    public struct Icon: View {
        let symbol: SFSymbol

        /// Creates an icon.
        ///
        /// - Parameter symbol: The symbol to show.
        public init(_ symbol: SFSymbol) {
            self.symbol = symbol
        }

        /// The symbol's image.
        public var body: some View {
            Image(systemSymbol: symbol)
        }
    }

#endif
