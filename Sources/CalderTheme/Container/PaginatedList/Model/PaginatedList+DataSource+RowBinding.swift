#if canImport(SwiftUI)
    import SwiftUI

    extension PaginatedList.DataSource {
        /// Creates the binding a list hands to the row of a loaded item.
        ///
        /// The binding follows the item's ID, so it still reaches the item after the items change.
        /// Once the item is gone, reading returns the last value the binding read or wrote, and
        /// writing does nothing.
        /// - Parameters:
        ///   - item: The loaded item.
        ///   - index: The current position of `item`, which saves a search while the item stays there.
        /// - Returns: A binding to the item with the ID of `item`.
        func rowBinding(for item: DataType, at index: Int) -> Binding<DataType> {
            let id = item.id
            var lastValue = item
            return Binding {
                if let current = self.position(of: id, near: index) {
                    lastValue = self.items[current]
                }
                return lastValue
            } set: { newValue in
                guard let current = self.position(of: id, near: index) else {
                    return
                }
                self.items[current] = newValue
                lastValue = newValue
            }
        }

        private func position(of id: DataType.ID, near index: Int) -> Int? {
            if items.indices.contains(index), items[index].id == id {
                return index
            }
            return items.firstIndex { $0.id == id }
        }
    }

#endif
