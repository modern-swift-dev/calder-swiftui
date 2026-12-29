#if canImport(SwiftUI)
    import SwiftUI

    extension PaginatedList {

        /// Runs a page load with SwiftUI's `task(id:)` while the modified view is visible.
        ///
        /// The lists apply this modifier instead of calling `task` in their bodies. With the 27.2 SDKs, SwiftUI
        /// doesn't export the result type of `task`, so a body that contains it fails to link when another module
        /// specializes it in an optimized build. A modifier keeps that type inside CalderTheme.
        struct LoadTask: ViewModifier {
            /// Identifies one load: a different value cancels the running task and starts another.
            struct ID: Hashable {
                /// The data source to load.
                let source: ObjectIdentifier
                /// The data source's trigger for the page to load.
                let trigger: Int
            }

            /// The load to run. The task restarts when it changes, so it never loads a data source that was replaced.
            let id: ID
            /// The work to run. SwiftUI cancels it when the view disappears or `id` changes.
            let action: @MainActor () async -> Void

            func body(content: Content) -> some View {
                content.task(id: id) { @MainActor in
                    await action()
                }
            }
        }
    }

#endif
