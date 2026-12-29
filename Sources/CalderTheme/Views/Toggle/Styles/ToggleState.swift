#if canImport(SwiftUI)
    import SwiftUI

    /// What a toggle style draws.
    enum ToggleState {
        case off
        case on
        /// Some of the values the toggle stands for are on and others are off.
        case mixed

        init(_ configuration: ToggleStyleConfiguration) {
            if configuration.isMixed {
                self = .mixed
            } else {
                self = configuration.isOn ? .on : .off
            }
        }
    }
#endif
