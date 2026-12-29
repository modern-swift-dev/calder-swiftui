#if os(iOS)
    import CalderTheme
    import Observation
    import SwiftUI
    import Testing
    import UIKit

    @Suite(.serialized)
    @MainActor struct ThemedDisclosureGroupMotionTests {
        @Observable fileprivate final class Model {
            var isExpanded = false
        }

        private final class Recorder {
            /// Whether each update of the group's content was animated.
            var animated: [Bool] = []
        }

        /// A view whose position can be read while a transition runs.
        private struct Marker: UIViewRepresentable {
            static let tag = 239

            func makeUIView(context: Context) -> UIView {
                let view = UIView()
                view.tag = Self.tag
                return view
            }

            func updateUIView(_ uiView: UIView, context: Context) {}
        }

        private struct Content: View {
            @Bindable var model: Model
            let recorder: Recorder
            let reduceMotion: Bool

            var body: some View {
                DisclosureGroup("Details", isExpanded: $model.isExpanded) {
                    Marker()
                        .frame(height: 100)
                        .transaction { recorder.animated.append($0.animation != nil) }
                }
                .disclosureGroupStyle(ThemedDisclosureGroupStyle())
                .frame(maxHeight: .infinity, alignment: .top)
                .environment(\._accessibilityReduceMotion, reduceMotion)
            }
        }

        private func withWindow(reduceMotion: Bool, _ body: (UIWindow, Model, Recorder) throws -> Void) rethrows {
            let model = Model()
            let recorder = Recorder()
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 400))
            window.rootViewController = UIHostingController(rootView: Content(model: model, recorder: recorder, reduceMotion: reduceMotion))
            window.isHidden = false
            window.layoutIfNeeded()
            defer { window.isHidden = true }
            try body(window, model, recorder)
        }

        @Test(arguments: [(false, true), (true, false)])
        func `expanding a group springs only without Reduce Motion`(reduceMotion: Bool, animated: Bool) {
            withWindow(reduceMotion: reduceMotion) { window, model, recorder in
                #expect(AccessibilityTree.activate("Details", in: window))
                window.layoutIfNeeded()

                #expect(model.isExpanded)
                #expect(recorder.animated.contains(true) == animated)
            }
        }

        @Test(arguments: [(false, true), (true, false)])
        func `content revealed by an animation of the app slides only without Reduce Motion`(reduceMotion: Bool, slides: Bool) throws {
            try withWindow(reduceMotion: reduceMotion) { window, model, _ in
                // So slow that the content is still where its transition starts.
                withAnimation(.linear(duration: 1000)) { model.isExpanded = true }
                window.layoutIfNeeded()
                let marker = try #require(window.viewWithTag(Marker.tag))
                let sliding = marker.convert(CGPoint.zero, to: window).y

                withTransaction(Transaction(animation: nil)) { model.isExpanded = false }
                window.layoutIfNeeded()
                withTransaction(Transaction(animation: nil)) { model.isExpanded = true }
                window.layoutIfNeeded()
                let final = try #require(window.viewWithTag(Marker.tag)).convert(CGPoint.zero, to: window).y

                #expect((sliding < final - 50) == slides)
            }
        }
    }
#endif
