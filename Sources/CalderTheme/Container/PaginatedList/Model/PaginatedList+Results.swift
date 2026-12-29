#if canImport(SwiftUI)
    import Foundation

    public extension PaginatedList {

        /// A generic structure to wrap a list of objects in an API paginated response.
        ///
        /// This structure typically represents a single page of results from a paginated API endpoint,
        /// including the total count of items, a URL for the next page, and the actual results.
        /// `Results` conforms to `Codable` when its items do; the item type only needs to be `Sendable`.
        struct Results<T: Sendable>: Sendable {
            /// The total count of all items available across all pages, if provided by the API.
            public let count: Int?
            /// The URL for the next page of results. If `nil`, there are no more pages.
            public let next: URL?
            /// The array of data items for the current page.
            public let results: [T]

            /// A boolean indicating whether there is a next page of results.
            ///
            /// Note that the `next` URL may sometimes be populated even when there are no more
            /// actual results (e.g., if the backend always returns a `next` URL to reduce count queries).
            /// Therefore, unless set explicitly by the initializer or an encoded `hasNext` value,
            /// `hasNext` is determined by both the presence of a `next` URL and whether the
            /// `results` array for the current page is empty. Encoding preserves the value.
            public let hasNext: Bool

            /// Whether `count` can be the total across all pages, rather than the size of this page.
            let reportsTotal: Bool

            /// Initializes a new `Results` instance with explicit properties for a paginated response.
            ///
            /// - Parameters:
            ///   - count: The total count of items. Defaults to `nil`.
            ///   - next: The URL for the next page.
            ///   - hasNext: Explicitly set whether there's a next page. If `nil`, it's derived from `next` and `results.isEmpty`.
            ///   - results: The array of items for the current page.
            public init(count: Int? = nil, next: URL?, hasNext: Bool? = nil, results: [T]) {
                self.count = count
                self.next = next
                self.results = results
                reportsTotal = true

                if let hasNext {
                    self.hasNext = hasNext
                } else {
                    self.hasNext = (next != nil) && !results.isEmpty
                }
            }

            /// Initializes a new `Results` instance with only a list of results, implying no further pagination.
            ///
            /// `count` is the number of `results`. A data source uses it as the total when this is the
            /// first page, and keeps the total it has when this is a later page.
            /// - Parameter results: The array of items for this single page.
            public init(results: [T]) {
                count = results.count
                next = nil
                hasNext = false
                reportsTotal = false
                self.results = results
            }

            /// Coding keys for encoding and decoding the `Results` structure.
            public enum CodingKeys: String, CodingKey {
                /// The `count` key: the total number of items across all pages.
                case count
                /// The `next` key: the URL of the next page.
                case next
                /// The `results` key: the items of this page.
                case results
                /// The `hasNext` key: optional when decoding, always written when encoding.
                case hasNext
            }
        }
    }

    extension PaginatedList.Results: Codable where T: Codable {
        /// Encodes the `Results` instance into the given encoder, including `hasNext`.
        ///
        /// - Parameter encoder: The encoder to write data to.
        /// - Throws: An error if any value fails to encode.
        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encodeIfPresent(count, forKey: .count)
            try container.encodeIfPresent(next, forKey: .next)
            try container.encode(results, forKey: .results)
            try container.encode(hasNext, forKey: .hasNext)
        }

        /// Initializes a new `Results` instance from the given decoder.
        ///
        /// An explicit `hasNext` value is used when present. Otherwise, `hasNext` is `true`
        /// only if a `next` URL is present and `results` is not empty.
        /// - Parameter decoder: The decoder to read data from.
        /// - Throws: `DecodingError` if the data is invalid.
        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let count = try container.decodeIfPresent(Int.self, forKey: .count)
            let next = try container.decodeIfPresent(URL.self, forKey: .next)
            let results = try container.decode([T].self, forKey: .results)
            let hasNext = try container.decodeIfPresent(Bool.self, forKey: .hasNext)
            self.init(count: count, next: next, hasNext: hasNext, results: results)
        }
    }

#endif
