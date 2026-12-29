#if os(iOS)
    import CalderTheme
    import Observation
    import SwiftUI
    import Testing
    import UIKit

    @Suite(.serialized, .timeLimit(.minutes(1)))
    @MainActor struct PaginatedListNavigationHostedTests {
        struct Entry: Identifiable, Sendable {
            let id: Int
        }

        @Observable @MainActor final class Navigation {
            var path: [Int] = []
            var listAppearances = 0
            var listDisappearances = 0
            var firstPageRequests = 0
            var nextPageRequests = 0
        }

        /// The documented way to configure a data source, in a stack that pushes a detail view.
        private struct ArticleList: View {
            @Bindable var navigation: Navigation
            let source: PaginatedList.DataSource<Entry>

            var body: some View {
                NavigationStack(path: $navigation.path) {
                    GenericStateView(state: source.state) {
                        PaginatedList.Continuous(dataSource: source) { entry in
                            Text(verbatim: "\(entry.wrappedValue.id)")
                        }
                    }
                    .task {
                        navigation.listAppearances += 1
                        await source.configureAndLoadIfNeeded {
                            navigation.firstPageRequests += 1
                            return PaginatedList.Results(next: nil, hasNext: true, results: (0 ..< 40).map { Entry(id: $0) })
                        } nextPageLoader: { page in
                            navigation.nextPageRequests += 1
                            let firstID = (page.results.last?.id ?? 0) + 1
                            return PaginatedList.Results(next: nil, hasNext: true, results: (firstID ..< firstID + 40).map { Entry(id: $0) })
                        }
                    }
                    .onDisappear {
                        navigation.listDisappearances += 1
                    }
                    .navigationDestination(for: Int.self) { id in
                        Text(verbatim: "Detail \(id)")
                    }
                }
            }
        }

        @Test func `returning from a detail view keeps the loaded pages without a request`() async throws {
            let navigation = Navigation()
            let source = PaginatedList.DataSource<Entry>(items: [])
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 600))
            window.rootViewController = UIHostingController(rootView: ArticleList(navigation: navigation, source: source))
            window.makeKeyAndVisible()
            defer { window.isHidden = true }
            try #require(await settles(window) { !source.items.isEmpty })
            _ = await settles(window, attempts: 30) { false }
            await source.next()
            _ = await settles(window, attempts: 30) { false }
            #expect(source.items.map(\.id) == Array(0 ..< 80))

            navigation.path = [1]
            try #require(await settles(window) { navigation.listDisappearances > 0 })
            navigation.path = []
            try #require(await settles(window) { navigation.listAppearances > 1 })
            _ = await settles(window, attempts: 30) { false }

            #expect(source.items.map(\.id) == Array(0 ..< 80))
            #expect(navigation.firstPageRequests == 1)
            #expect(navigation.nextPageRequests == 1)
        }

        private func settles(_ window: UIWindow, attempts: Int = 300, until condition: () -> Bool) async -> Bool {
            for _ in 0 ..< attempts {
                window.layoutIfNeeded()
                if condition() {
                    return true
                }
                try? await Task.sleep(for: .milliseconds(10))
            }
            return condition()
        }
    }
#endif
