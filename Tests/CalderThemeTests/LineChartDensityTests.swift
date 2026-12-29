#if os(iOS)
    import CalderTheme
    import Charts
    import Foundation
    import SwiftUI
    import Testing

    @Suite(.serialized)
    @MainActor struct LineChartDensityTests {
        private static let date = Date(timeIntervalSince1970: 1_746_378_919)
        private static let size = CGSize(width: 390, height: 400)

        @Test func `three thousand points lay out about as fast as in a plain chart`() {
            let points = points(3000)
            let plain = Chart {
                ForEach(points, id: \.date) { point in
                    LineMark(x: .value("Date", point.date), y: .value("Value", point.value))
                }
                ForEach(points, id: \.date) { point in
                    PointMark(x: .value("Date", point.date), y: .value("Value", point.value))
                        .symbol(.square)
                }
            }
            let chart = LineChart(title: "", xAxisLabel: "", leftYAxisTitle: "", points: points.map { .init(date: $0.date, value: $0.value) })

            // Both charts are measured on the same machine, and the faster of two runs counts. A chart
            // with a view for each marker took more than five times as long as the plain one.
            let plainTime = min(layoutTime(of: plain), layoutTime(of: plain))
            let chartTime = min(layoutTime(of: chart), layoutTime(of: chart))

            #expect(chartTime < plainTime * 4)
        }

        @Test(arguments: [(1, 10), (8, 10), (25, 10), (60, 2), (400, 2)])
        func `markers are left out when points are closer together than a marker`(count: Int, expectedHeight: Int) throws {
            let chart = LineChart(
                title: "", xAxisLabel: "", leftYAxisTitle: "",
                points: points(count).map { .init(date: $0.date, value: 5) }
            )
            let bitmap = try #require(RenderedBitmap(rendering: chart.frame(width: Self.size.width, height: Self.size.height)))

            // All points have the same value, so the line is 2 points high wherever no marker covers it.
            #expect(abs(lineHeight(in: bitmap) - expectedHeight) <= 1)
        }

        @Test func `a point far from the others doesn't keep the markers of points that are close together`() throws {
            let dates = [Self.date.addingTimeInterval(-86400)] + points(20).map(\.date)
            let chart = LineChart(title: "", xAxisLabel: "", leftYAxisTitle: "", points: dates.map { .init(date: $0, value: 5) })
            let bitmap = try #require(RenderedBitmap(rendering: chart.frame(width: Self.size.width, height: Self.size.height)))

            #expect(abs(lineHeight(in: bitmap) - 2) <= 1)
        }

        private func points(_ count: Int) -> [(date: Date, value: Int)] {
            (0 ..< count).map { (Self.date.addingTimeInterval(Double($0) * 60), $0 * 7 % 100) }
        }

        private func layoutTime(of view: some View) -> Duration {
            ContinuousClock().measure {
                HostedView(view, size: Self.size).close()
            }
        }

        /// The number of pixels of the line or its markers in the column that has most of them.
        private func lineHeight(in bitmap: RenderedBitmap) -> Int {
            (0 ..< bitmap.width).map { x in
                (0 ..< bitmap.height).count { y in
                    let pixel = bitmap.pixel(x: x, y: y)
                    return pixel.alpha > 128 && Int(pixel.red) > Int(pixel.green) + 80 && Int(pixel.red) > Int(pixel.blue) + 80
                }
            }.max() ?? 0
        }
    }
#endif
