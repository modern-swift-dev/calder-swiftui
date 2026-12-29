#if os(iOS)
    import CalderTheme
    import SwiftUI
    import Testing
    import UIKit

    @Suite(.serialized)
    @MainActor struct ToolbarTitleAccessibilityTests {
        @Test func `the title is a heading`() throws {
            let view = NavigationStack {
                Text(verbatim: "Body").toolbar { ToolbarTitle(title: "Orders") }
            }

            let elements = AccessibilityTree.elements(of: view)
            let title = try #require(elements.first { $0.label == "Orders" })

            #expect(title.traits.contains(.header))
            #expect(elements.first { $0.label == "Body" }?.traits.contains(.header) == false)
        }
    }
#endif
