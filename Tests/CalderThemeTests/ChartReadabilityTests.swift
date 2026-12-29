// The expected sizes are those of iOS and macOS text.
#if os(iOS) || os(macOS)
    import CalderTheme
    import Foundation
    import SwiftUI
    import Testing

    @Suite(.serialized)
    @MainActor struct ChartReadabilityTests {
        private static let reasons = ["Equipment", "Ingredient Shortage", "Maintenance", "Changeover", "Quality Control", "Other"]

        @Test func `a category label is centred under its bar`() throws {
            let bitmap = try render(vertical(["I"]))

            let bar = try #require(bars(in: bitmap).first)
            let label = try inkedColumns(of: bitmap, rows: labelRows(of: bitmap, height: 10), columns: bar)
            #expect(try abs(#require(label.first) + #require(label.last) - bar.lowerBound - bar.upperBound) <= 4)
        }

        @Test func `a category label uses the space of its category`() throws {
            let bitmap = try render(vertical(["Equipment", "Other"]))
            let word = try #require(RenderedBitmap(rendering: Text(verbatim: "Equipment").font(.caption)))

            let bar = try #require(bars(in: bitmap).first)
            let label = try inkedColumns(of: bitmap, rows: labelRows(of: bitmap, height: 10), columns: bar)
            #expect(try #require(label.last) - #require(label.first) >= word.width - 4)
        }

        @Test func `category labels stay apart on a small phone`() throws {
            for bitmap in try [render(vertical(Self.reasons)), render(pareto(Self.reasons))] {
                let rows = try labelRows(of: bitmap, height: 10)
                let middles = try middles(of: bars(in: bitmap))

                #expect(middles.count == 5)
                for middle in middles {
                    let inked = Set(inkedColumns(of: bitmap, rows: rows, columns: middle - 8 ..< middle + 8))
                    // Letters are less than four points apart, so a wider gap separates two labels.
                    #expect((middle - 8 ..< middle + 5).contains { inked.isDisjoint(with: $0 ..< $0 + 4) })
                }
            }
        }

        @Test func `bars with similar names can be told apart by their labels`() throws {
            let bitmap = try render(vertical((0 ..< 12).map { "Machine line \($0)" }))
            let rows = try labelRows(of: bitmap, height: 60)
            let bars = try bars(in: bitmap)

            #expect(bars.count == 12)
            // The palette has seven colours, so these two bars have the same one.
            let first = inkPerRow(of: bitmap, rows: rows, columns: bars[0])
            let eighth = inkPerRow(of: bitmap, rows: rows, columns: bars[7])
            #expect(first.count { $0 > 0 } > 30)
            #expect(first != eighth)
        }

        #if os(iOS)
            @Test func `the plot stays usable at the largest text size`() throws {
                for chart in [AnyView(vertical(Self.reasons)), AnyView(pareto(Self.reasons))] {
                    let bitmap = try render(chart.dynamicTypeSize(.accessibility5), size: CGSize(width: 390, height: 400))

                    #expect(try barHeight(in: bitmap) >= 80)
                }
            }

            @Test func `percentage circle shows its whole value at the largest text size`() throws {
                func circle(_ percent: Double) throws -> RenderedBitmap {
                    try #require(RenderedBitmap(rendering: PercentageCircle(percent: percent, radius: 25).dynamicTypeSize(.accessibility5)))
                }

                // Only the last characters of "100.4%" and "100.6%" differ, so they are visible when the images differ.
                #expect(try circle(1.004) != circle(1.006))
            }
        #endif

        private func vertical(_ names: [String]) -> VerticalBarChart {
            VerticalBarChart(title: "", xAxisLabel: "", leftYAxisTitle: "", points: names.map { .init(name: $0, value: 100) })
        }

        private func pareto(_ names: [String]) -> ParetoChart {
            ParetoChart(title: "", xAxisLabel: "", leftYAxisTitle: "", rightYAxisTitle: "", points: names.map { .init(name: $0, value: 100) })
        }

        private func render(_ chart: some View, size: CGSize = CGSize(width: 320, height: 568)) throws -> RenderedBitmap {
            try #require(RenderedBitmap(rendering: chart.frame(width: size.width, height: size.height).environment(\.locale, Locale(identifier: "en_US"))))
        }

        private func isColoured(_ pixel: RenderedBitmap.Pixel) -> Bool {
            let channels = [pixel.red, pixel.green, pixel.blue]
            return pixel.alpha > 200 && Int(channels.max() ?? 0) - Int(channels.min() ?? 0) > 100
        }

        /// The last row that crosses a wide coloured area, which is the bottom of the bars: legend marks are small.
        private func baseline(of bitmap: RenderedBitmap) throws -> Int {
            let row = (0 ..< bitmap.height).last { y in (0 ..< bitmap.width).count { isColoured(bitmap.pixel(x: $0, y: y)) } > 60 }
            return try #require(row)
        }

        private func bars(in bitmap: RenderedBitmap) throws -> [Range<Int>] {
            let row = try baseline(of: bitmap) - 2
            var bars: [Range<Int>] = []
            for x in 0 ..< bitmap.width where isColoured(bitmap.pixel(x: x, y: row)) {
                if let last = bars.last, last.upperBound == x {
                    bars[bars.count - 1] = last.lowerBound ..< x + 1
                } else {
                    bars.append(x ..< x + 1)
                }
            }
            return bars
        }

        private func middles(of bars: [Range<Int>]) -> [Int] {
            zip(bars, bars.dropFirst()).map { ($0.upperBound + $1.lowerBound) / 2 }
        }

        private func barHeight(in bitmap: RenderedBitmap) throws -> Int {
            let bar = try #require(bars(in: bitmap).first)
            return (0 ..< bitmap.height).count { isColoured(bitmap.pixel(x: bar.lowerBound + 2, y: $0)) }
        }

        /// The rows below the bars that show the first `height` points of the category labels.
        private func labelRows(of bitmap: RenderedBitmap, height: Int) throws -> Range<Int> {
            let baseline = try baseline(of: bitmap)
            let bars = try bars(in: bitmap)
            let columns = try #require(bars.first).lowerBound ..< #require(bars.last).upperBound
            let first = (baseline + 2 ..< bitmap.height).first { y in columns.contains { bitmap.pixel(x: $0, y: y).alpha > 30 } }
            let start = try #require(first)
            return start ..< start + height
        }

        private func inkedColumns(of bitmap: RenderedBitmap, rows: Range<Int>, columns: Range<Int>) -> [Int] {
            columns.filter { x in rows.contains { bitmap.pixel(x: x, y: $0).alpha > 30 } }
        }

        private func inkPerRow(of bitmap: RenderedBitmap, rows: Range<Int>, columns: Range<Int>) -> [Int] {
            rows.map { y in columns.count { bitmap.pixel(x: $0, y: y).alpha > 30 } }
        }
    }
#endif
