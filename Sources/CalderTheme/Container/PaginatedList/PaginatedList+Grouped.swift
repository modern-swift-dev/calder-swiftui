#if canImport(SwiftUI)
    import CalderStdLib
    import CalderSwiftUI
    import CalderUIKit
    import Observation
    import OrderedCollections
    import SFSafeSymbols
    import SwiftUI

    public extension PaginatedList {

        /// A SwiftUI view that displays a paginated list with items grouped into sections based on a discriminator.
        ///
        /// Each group of items with the same discriminator will be laid out in a `SwiftUI.Section`.
        /// By default, sections are sorted by discriminator with `localizedStandardCompare(_:)`, so
        /// case, diacritics, and numbers sort as in the Finder. Pass a `sectionOrder` comparator to
        /// sort them differently; sections that compare the same keep the order of their first items.
        /// A loading row after the last section requests the next page, regardless of which sections
        /// that page fills. When a next-page request fails, the loading row is replaced by a row that
        /// retries the failed page. When the data source has no current page, the list requests the
        /// first page as soon as it appears. Passing another data source to a visible list does the
        /// same for the new one.
        ///
        /// The binding passed to a row follows the item's ID. A row can write to it after waiting, for
        /// example for a server: the write reaches the same item wherever it is in the list, and does
        /// nothing when the item is gone.
        struct Grouped<DataType: Identifiable & Sendable, Content: View>: View {
            @Environment(\.theme) var theme
            /// The data source responsible for fetching and managing the paginated data.
            var dataSource: DataSource<DataType>

            /// A closure that provides the grouping key (discriminator) for each data item.
            /// The return `String` value is used to create sections.
            let groupBy: (Binding<DataType>) -> String
            /// A `ViewBuilder` closure that creates a view for each data item. It receives a `Binding` to the
            /// `DataType` item, which follows the item's ID.
            let viewFactory: (Binding<DataType>) -> Content

            /// The comparator that orders sections by their discriminator.
            let sectionOrder: any SortComparator<String>

            /// Computes the sections for the list by grouping the data source's items.
            var sections: [CollectionGroup<Binding<DataType>>] {
                dataSource.items.enumerated()
                    .map { dataSource.rowBinding(for: $0.element, at: $0.offset) }
                    .groupedBy(groupBy, sectionOrder: sectionOrder)
            }

            /// Initializes a new `Grouped` paginated list.
            ///
            /// - Parameters:
            ///   - dataSource: The data source that provides and manages the paginated data.
            ///   - groupBy: A closure that returns a `String` discriminator for each item, used for grouping into sections.
            ///   - sectionOrder: The comparator that orders sections by their discriminator, including
            ///     its `order`, so `.reverse` sorts the sections in descending order. Sections that compare
            ///     the same keep the order of their first items. Defaults to
            ///     `String.StandardComparator.localizedStandard`, which sorts ascending with
            ///     `localizedStandardCompare(_:)`.
            ///   - viewFactory: A closure that generates a `View` for each data item within a section.
            public init(
                dataSource: DataSource<DataType>,
                groupBy: @escaping (Binding<DataType>) -> String,
                sectionOrder: some SortComparator<String> = String.StandardComparator.localizedStandard,
                @ViewBuilder viewFactory: @escaping (Binding<DataType>) -> Content
            ) {
                self.dataSource = dataSource
                self.groupBy = groupBy
                self.sectionOrder = sectionOrder
                self.viewFactory = viewFactory
            }

            /// A `List` with one section per discriminator, titled with the discriminator as is, then a loading or
            /// retry row while the data source has more pages. It loads the first page when it appears if the data
            /// source has none.
            public var body: some View {
                let nextPageLoad = LoadTask.ID(source: ObjectIdentifier(dataSource), trigger: dataSource.nextPageTrigger)
                List {
                    ForEach(sections, id: \.discriminator) { section in
                        Section(content: {
                            ForEach(section.values) { item in
                                viewFactory(item)
                                    .listRowInsets(EdgeInsets())
                                #if !os(macOS) && !os(watchOS) && !os(tvOS)
                                    .listRowSpacing(0)
                                #endif
                            }
                        }, header: {
                            Text(verbatim: section.discriminator)
                                .font(.headline)
                                .foregroundStyle(theme.text1)
                                .textCase(.none)
                        })
                    }

                    // A page can fill any section, or add no new items, so the trigger follows all
                    // sections and restarts after every loaded page and every discarded request. The row also
                    // takes it as its identity: a list creates the new row only when it is still on
                    // screen, so a page that fills the screen doesn't request the following one.
                    if dataSource.hasNext {
                        if dataSource.nextPageError != nil {
                            RetryState {
                                Task { @MainActor in
                                    await dataSource.next()
                                }
                            }
                        } else {
                            LoadingState()
                                .modifier(LoadTask(id: nextPageLoad) {
                                    await dataSource.next()
                                })
                                .id(nextPageLoad)
                        }
                    }

                    Color.clear.frame(height: .xxxl)
                        .listRowInsets(EdgeInsets())
                    #if !os(macOS)
                        #if !os(watchOS) && !os(tvOS)
                            .listRowSpacing(0)
                        #endif
                        #if !os(tvOS)
                        .listSectionSpacing(0)
                        #endif
                    #endif
                    #if !os(watchOS) && !os(tvOS)
                    .listRowSeparator(.hidden)
                    #endif
                    .listRowBackground(Color.clear)
                }
                // The list loads a missing first page when it appears or gets another data source, not when its lazy last row does.
                .modifier(LoadTask(id: LoadTask.ID(source: ObjectIdentifier(dataSource), trigger: dataSource.firstPageTrigger)) {
                    await dataSource.load()
                })
            }
        }
    }

    /// A simple struct for collection group, that are groupedBy a discriminator
    /// A structure to hold a group of items, identified by a discriminator.
    struct CollectionGroup<DataType> {
        /// The string discriminator used to group the values.
        let discriminator: String
        /// An array of data items belonging to this group.
        var values: [DataType]
    }

    extension Collection {

        /// Groups the elements of a collection into `CollectionGroup` instances based on a provided callback.
        ///
        /// This method allows for easy organization of data into sections, suitable for display in `SwiftUI.List` or `SwiftUI.Section`.
        /// The groups are returned sorted by their discriminator with `sectionOrder`, and keep the
        /// order of their elements. Groups whose discriminators compare the same keep the order of
        /// their first elements.
        /// - Parameters:
        ///   - callback: A closure that takes an element of the collection and returns a `String` to be used as the discriminator for grouping.
        ///   - sectionOrder: The comparator that orders the groups by discriminator. Defaults to
        ///     `localizedStandardCompare(_:)` ascending, as the Finder sorts file names.
        /// - Returns: An array of `CollectionGroup` instances, each containing items that share the same discriminator.
        func groupedBy(
            _ callback: (Self.Element) -> String,
            sectionOrder: some SortComparator<String> = String.StandardComparator.localizedStandard
        ) -> [CollectionGroup<Self.Element>] {
            var results = OrderedDictionary<String, CollectionGroup<Self.Element>>()
            for item in self {
                let discriminator = callback(item)
                var currentGroup = results[discriminator] ?? .init(discriminator: discriminator, values: [])
                if currentGroup.discriminator != discriminator {
                    currentGroup = .init(discriminator: discriminator, values: [])
                }
                currentGroup.values.append(item)
                results[discriminator] = currentGroup
            }

            return Array(results.values).sorted { lhs, rhs in
                sectionOrder.compare(lhs.discriminator, rhs.discriminator) == .orderedAscending
            }
        }
    }

#endif

#if DEBUG
    import SnapshotPreviews

    @MainActor enum PaginatedListGroupedPreviews: PreviewProvider, SnapshotProvider {
        static let defaultLayout: PreviewSnapshotLayout = .device
        static var snapshots: [PreviewSnapshot] {
            PreviewSnapshot("default") { Content() }
        }

        private struct Item: Identifiable, Codable, Sendable { var id: Int; var title: String; var subtitle: String }
        private struct Content: View {
            private let model = PaginatedList.DataSource(items: [
                Item(id: 1, title: "Alpha", subtitle: .lorem(50)), Item(id: 2, title: "Beta", subtitle: .lorem(50)),
                Item(id: 3, title: "Circadia", subtitle: .lorem(50)), Item(id: 4, title: "Delta", subtitle: .lorem(50)),
                Item(id: 5, title: "Epsilon", subtitle: .lorem(50))
            ])
            var body: some View {
                NavigationStack {
                    PaginatedList.Grouped(
                        dataSource: model,
                        groupBy: { $0.wrappedValue.title },
                        viewFactory: { data in
                            ListRow<ListRowBody, Never, Never>(content: {
                                ListRowBody(
                                    title: data.title.wrappedValue,
                                    subtitle: data.subtitle.wrappedValue,
                                    caption: nil
                                )
                            }, accessory: Image(systemSymbol: .chevronRight))
                        }
                    )
                    #if !os(macOS) && !os(watchOS) && !os(tvOS)
                    .listStyle(.insetGrouped)
                    #endif
                }
            }
        }
    }
#endif
