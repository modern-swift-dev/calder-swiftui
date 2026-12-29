#if os(iOS)
    import CalderTheme
    import SwiftUI
    import Testing
    import UIKit

    /// Checks where the buttons of the compact picker start.
    ///
    /// A new `UIDatePicker` holds the current date, whose width the picker used to keep. The dates below have texts of
    /// different widths, so some of them differ from the current date's whatever the day the tests run.
    @Suite(.serialized)
    @MainActor struct FormDatePickerAlignmentTests {
        /// 1 January of year 1, 1 November 2011, and 30 September 2028.
        private static let dates = [Date.distantPast, Date(timeIntervalSince1970: 1_320_148_800), Date(timeIntervalSince1970: 1_853_928_000)]

        private func withWindow(_ view: some View, sizeClass: UIUserInterfaceSizeClass, _ body: (UIWindow) async throws -> Void) async rethrows {
            let controller = UIHostingController(rootView: view.environment(\.locale, Locale(identifier: "en_US")))
            controller.traitOverrides.horizontalSizeClass = sizeClass
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 400))
            window.rootViewController = controller
            window.isHidden = false
            window.layoutIfNeeded()
            defer { window.isHidden = true }
            try await body(window)
        }

        /// The leading edge of the first button and the trailing edge of the last one, or `nil` without a visible button.
        private func visibleButtonEdges(in window: UIWindow) -> (leading: CGFloat, trailing: CGFloat)? {
            func buttons(in view: UIView) -> [UIButton] {
                // A list keeps hidden cells to reuse them.
                guard !view.isHidden else {
                    return []
                }
                return (view as? UIButton).map { [$0] } ?? view.subviews.flatMap(buttons)
            }
            let frames = buttons(in: window).map { $0.convert($0.bounds, to: window) }.filter { $0.intersects(window.bounds) }
            guard let leading = frames.map(\.minX).min(), let trailing = frames.map(\.maxX).max() else {
                return nil
            }
            return (leading, trailing)
        }

        private func buttonEdges(in window: UIWindow) throws -> (leading: CGFloat, trailing: CGFloat) {
            try #require(visibleButtonEdges(in: window))
        }

        @Test func `on compact width the buttons start at the leading edge of the name, whatever the date`() async throws {
            for mode in [FormDatePicker.Mode.dateAndTime, .date, .time] {
                for date in Self.dates {
                    try await withWindow(FormDatePicker(name: "Date", mode: mode, value: .constant(date)), sizeClass: .compact) { window in
                        // The padding of the row, where the name starts.
                        let edges = try buttonEdges(in: window)
                        #expect(abs(edges.leading - 12) < 0.5, "\(mode) \(date)")
                    }
                }
            }
        }

        @Test func `on regular width the buttons end at the trailing edge of the row`() async throws {
            for date in Self.dates {
                try await withWindow(FormDatePicker(name: "Date", value: .constant(date)), sizeClass: .regular) { window in
                    let edges = try buttonEdges(in: window)
                    #expect(abs(edges.trailing - 308) < 0.5)
                }
            }
        }

        @Test func `the buttons start at the leading edge after a change to compact width`() async throws {
            for date in Self.dates {
                try await withWindow(FormDatePicker(name: "Date", value: .constant(date)), sizeClass: .regular) { window in
                    window.rootViewController?.traitOverrides.horizontalSizeClass = .compact

                    #expect(await settles(window) { abs((visibleButtonEdges(in: window)?.leading ?? 0) - 12) < 0.5 }, "\(date)")
                }
            }
        }

        @Test func `the buttons stay aligned when the row scrolls away and comes back`() async throws {
            let list = List {
                FormDatePicker(name: "Date", value: .constant(.distantPast))
                ForEach(0 ..< 60, id: \.self) { Text(verbatim: "\($0)") }
            }
            .listStyle(.plain)

            try await withWindow(list, sizeClass: .compact) { window in
                #expect(await settles(window) { visibleButtonEdges(in: window)?.leading != nil })
                let initial = try #require(visibleButtonEdges(in: window)?.leading)
                let collection = try #require(collectionView(in: window))
                collection.scrollToItem(at: IndexPath(item: 60, section: 0), at: .bottom, animated: false)
                #expect(await settles(window) { visibleButtonEdges(in: window)?.leading == nil })
                collection.scrollToItem(at: IndexPath(item: 0, section: 0), at: .top, animated: false)

                #expect(await settles(window) { visibleButtonEdges(in: window)?.leading == initial })
                #expect(abs(initial - 24) < 0.5)
            }
        }

        private func collectionView(in view: UIView) -> UICollectionView? {
            (view as? UICollectionView) ?? view.subviews.lazy.compactMap { collectionView(in: $0) }.first
        }

        private func settles(_ window: UIWindow, until condition: () -> Bool) async -> Bool {
            for _ in 0 ..< 100 {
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
