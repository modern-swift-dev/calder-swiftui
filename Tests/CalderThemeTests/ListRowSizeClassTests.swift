#if canImport(SwiftUI)
    import CalderTheme
    import Foundation
    import SwiftUI
    import Testing

    @MainActor struct ListRowSizeClassTests {
        private typealias Recorder = AdaptiveStackTests.Recorder
        private typealias StatefulChild = AdaptiveStackTests.StatefulChild
        private typealias Position = ListRow<StatefulChild, StatefulChild, StatefulChild>.CompactDetailPositionning

        /// The detail positions of a row, whose own type depends on the row's content.
        enum Detail: CaseIterable, Sendable {
            case topLeading
            case topTrailing
            case trailing
        }

        @Test(arguments: Detail.allCases)
        func `content, header and detail keep their state when the size class changes`(position: Detail) {
            let recorders = (content: Recorder(), header: Recorder(), detail: Recorder())
            let compactDetailPositioning: Position = switch position {
                case .topLeading: .topLeading
                case .topTrailing: .topTrailing
                case .trailing: .trailing
            }
            func row(_ sizeClass: UserInterfaceSizeClass) -> AnyView {
                AnyView(
                    ListRow(
                        content: { StatefulChild(recorder: recorders.content) },
                        header: { StatefulChild(recorder: recorders.header) },
                        detail: { StatefulChild(recorder: recorders.detail) },
                        compactDetailPositioning: compactDetailPositioning
                    )
                    .environment(\.horizontalSizeClass, sizeClass)
                )
            }

            let renderer = ImageRenderer(content: row(.compact))
            _ = renderer.cgImage
            renderer.content = row(.regular)
            _ = renderer.cgImage

            #expect(Set(recorders.content.tokens).count == 1)
            #expect(Set(recorders.header.tokens).count == 1)
            #expect(Set(recorders.detail.tokens).count == 1)
        }

        /// A 200-point-wide row has 16 points of padding, and 12 points between its parts. The probed points are the
        /// centres of a 20x20 red header, a 40x20 green content, and a 30x10 blue detail.
        @Test(arguments: [
            (Detail.topLeading, UserInterfaceSizeClass.compact, 74, CGPoint(x: 26, y: 48), CGPoint(x: 68, y: 48), CGPoint(x: 31, y: 21)),
            (.topTrailing, .compact, 74, CGPoint(x: 26, y: 48), CGPoint(x: 68, y: 48), CGPoint(x: 169, y: 21)),
            (.trailing, .compact, 52, CGPoint(x: 26, y: 26), CGPoint(x: 68, y: 26), CGPoint(x: 169, y: 26)),
            (.topLeading, .regular, 52, CGPoint(x: 26, y: 26), CGPoint(x: 68, y: 26), CGPoint(x: 169, y: 26)),
            (.topTrailing, .regular, 52, CGPoint(x: 26, y: 26), CGPoint(x: 68, y: 26), CGPoint(x: 169, y: 26)),
            (.trailing, .regular, 52, CGPoint(x: 26, y: 26), CGPoint(x: 68, y: 26), CGPoint(x: 169, y: 26))
        ])
        func `the detail follows its compact position`(
            position: Detail,
            sizeClass: UserInterfaceSizeClass,
            height: Int,
            header: CGPoint,
            content: CGPoint,
            detail: CGPoint
        ) throws {
            let bitmap = try #require(RenderedBitmap(rendering: Self.coloredRow(position).frame(width: 200).environment(\.horizontalSizeClass, sizeClass)))
            func pixel(_ point: CGPoint) -> RenderedBitmap.Pixel {
                bitmap.pixel(x: Int(point.x), y: Int(point.y))
            }

            #expect(bitmap.height == height)
            #expect(pixel(header).isClose(to: .init(red: 255, green: 0, blue: 0, alpha: 255)))
            #expect(pixel(content).isClose(to: .init(red: 0, green: 255, blue: 0, alpha: 255)))
            #expect(pixel(detail).isClose(to: .init(red: 0, green: 0, blue: 255, alpha: 255)))
        }

        private static func coloredRow(_ position: Detail) -> some View {
            typealias Row = ListRow<ColorBox, ColorBox, ColorBox>
            let compactDetailPositioning: Row.CompactDetailPositionning = switch position {
                case .topLeading: .topLeading
                case .topTrailing: .topTrailing
                case .trailing: .trailing
            }
            return Row(
                content: { ColorBox(color: Color(.sRGB, red: 0, green: 1, blue: 0), width: 40, height: 20) },
                header: { ColorBox(color: Color(.sRGB, red: 1, green: 0, blue: 0), width: 20, height: 20) },
                detail: { ColorBox(color: Color(.sRGB, red: 0, green: 0, blue: 1), width: 30, height: 10) },
                compactDetailPositioning: compactDetailPositioning
            )
        }

        private struct ColorBox: View {
            let color: Color
            let width: CGFloat
            let height: CGFloat

            var body: some View {
                color.frame(width: width, height: height)
            }
        }
    }
#endif
