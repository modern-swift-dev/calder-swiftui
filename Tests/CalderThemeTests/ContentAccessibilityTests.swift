#if os(iOS)
    import CalderTheme
    import SFSafeSymbols
    import SwiftUI
    import Testing
    import UIKit

    @Suite(.serialized)
    @MainActor struct ContentAccessibilityTests {
        /// The states `GenericStateView` can show without a message.
        enum SilentState: CaseIterable, Sendable {
            case pristine
            case empty
            case error
            case loading

            @MainActor var states: [GenericState] {
                switch self {
                    case .pristine: [.pristine(), .localizedPristine(nil)]
                    case .empty: [.empty(), .localizedEmpty(nil)]
                    case .error: [.error(), .localizedError(nil)]
                    case .loading: [.loading]
                }
            }
        }

        private func labels(of view: some View, locale: String = "en") -> [String?] {
            AccessibilityTree.elements(of: view.environment(\.locale, Locale(identifier: locale))).map(\.label)
        }

        @Test(arguments: [
            (SilentState.pristine, "en", "Not loaded yet"),
            (.pristine, "fr", "Pas encore chargé"),
            (.pristine, "es", "Aún sin cargar"),
            (.empty, "en", "Empty"),
            (.empty, "fr", "Vide"),
            (.empty, "es", "Vacío"),
            (.error, "en", "Error"),
            (.error, "fr", "Erreur"),
            (.error, "es", "Error"),
            (.loading, "en", "Loading"),
            (.loading, "fr", "Chargement"),
            (.loading, "es", "Cargando")
        ])
        func `a state without a message is read with its name`(silent: SilentState, locale: String, expected: String) {
            for state in silent.states {
                // UIKit reuses the first spinner it draws in a process, so draw it at the scale of the snapshots.
                let view = GenericStateView(state: state) { Text("Displaying") }.environment(\.displayScale, 1)
                #expect(labels(of: view, locale: locale) == [expected])
            }
        }

        @Test(arguments: [("en", "Loading"), ("fr", "Chargement"), ("es", "Cargando")])
        func `a loading tile is read with its label and a loading value`(locale: String, expected: String) throws {
            let tile = Tile(icon: Image(systemName: "eye"), label: "Overdue", text: "3", variant: .loading) {}
            let elements = AccessibilityTree.elements(of: tile.environment(\.locale, Locale(identifier: locale)))

            let element = try #require(elements.first)
            #expect(elements.count == 1)
            #expect(element.label == "Overdue")
            #expect(element.value == expected)
            #expect(element.traits.contains(.button))
        }

        @Test func `a tile that isn't loading is read with its label and text`() {
            let elements = AccessibilityTree.elements(of: Tile(icon: Image(systemName: "eye"), label: "Overdue", text: "3", variant: .error) {})

            #expect(elements.map(\.label) == ["Overdue, 3"])
            #expect(elements.allSatisfy { $0.value?.isEmpty != false })
        }

        @Test func `a static card row is read as one element without its icons`() {
            let row = ListRow(icon: .eye, title: "Title", subtitle: "Subtitle", caption: "Caption", detail: "Detail")

            #expect(labels(of: row) == ["Title, Subtitle, Caption, Detail"])
        }

        @Test func `a card row in a button is read as one button`() {
            let elements = AccessibilityTree.elements(of: Button {} label: { ListRow(icon: .eye, title: "Title", detail: "Detail") })

            #expect(elements.map(\.label) == ["Title, Detail"])
            #expect(elements.allSatisfy { $0.traits.contains(.button) })
        }

        @Test func `the accessory of a list row or a responsive form field isn't read`() {
            let row = ListRow<Text, Never, Never>(content: { Text("Row") }, symbol: .chevronForward)

            #expect(labels(of: row) == ["Row"])
            #expect(labels(of: FormFieldResponsive(name: "Field")) == ["Field"])
        }

        @Test func `identifiers set inside a list row are kept`() {
            let row = ListRow(content: {
                VStack {
                    Text("Text").accessibilityIdentifier("text")
                    Button("Button") {}.accessibilityIdentifier("button")
                }
            }, header: {
                Text("Header").accessibilityIdentifier("header")
            }, detail: {
                Text("Detail").accessibilityIdentifier("detail")
            })

            #expect(Set(AccessibilityTree.elements(of: row).map(\.identifier)) == ["text", "button", "header", "detail"])
        }
    }
#endif
