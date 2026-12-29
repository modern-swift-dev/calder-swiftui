#if canImport(SwiftUI)
    import SwiftUI

    extension PaginatedList {

        /// Runs a page load with SwiftUI's `task(id:)` while the modified view is visible.
        ///
        /// The lists apply this modifier instead of calling `task` in their bodies. With the 27.2 SDKs, SwiftUI
        /// doesn't export the result type of `task`, so a body that contains it fails to link when another module
        /// specializes it in an optimized build. A modifier keeps that type inside CalderTheme.
        struct LoadTask: ViewModifier {
            private struct ID: Equatable {
                let source: ObjectIdentifier
                let trigger: Int
            }

            /// The data source to load. Replacing it restarts the task, so the task never loads the old one.
            let source: ObjectIdentifier
            /// The value that restarts the task when it changes. The default constant runs the task once for
            /// each data source and each time the view appears.
            var trigger = 0
            /// The work to run. SwiftUI cancels it when the view disappears, or `source` or `trigger` changes.
            let action: @MainActor () async -> Void

            func body(content: Content) -> some View {
                content.task(id: ID(source: source, trigger: trigger)) { @MainActor in
                    await action()
                }
            }
        }
    }

#endif
