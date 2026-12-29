#if canImport(SwiftUI)
    #if !os(watchOS) && !os(tvOS)
        import CalderSwiftUI
        import CalderUIKit
        import Foundation
        import SFSafeSymbols
        import SwiftUI

        /// A custom `DisclosureGroupStyle` that uses theme fonts and icons,
        /// with a rotating chevron indicator for expand/collapse.
        ///
        /// This style applies specific theming to the disclosure group's label and indicator,
        /// ensuring consistency with the application's overall design. The chevron points away from the label
        /// and rotates 90 degrees to point down when the group is expanded, providing a clear visual cue to the user.
        ///
        /// The decorative chevron is hidden from assistive technologies; VoiceOver reads the label and
        /// the group's expanded or collapsed state.
        ///
        /// The group springs open and its content slides in, except when Reduce Motion is on.
        ///
        /// - Note: This style relies on `Environment(\.theme)` for its styling properties.
        public struct ThemedDisclosureGroupStyle: DisclosureGroupStyle {

            @Environment(\.theme) private var theme
            @Environment(\.accessibilityReduceMotion) private var reduceMotion

            /// Initializes a new instance of `ThemedDisclosureGroupStyle`.
            public init() {}

            /// Creates a view that represents the body of a disclosure group.
            ///
            /// - Parameter configuration: The configuration of the disclosure group,
            ///   providing access to its label, content, and `isExpanded` state.
            /// - Returns: A view that displays the themed disclosure group.
            public func makeBody(configuration: Configuration) -> some View {
                VStack(alignment: .leading, spacing: .xs) {
                    Button {
                        withAnimation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.8)) {
                            configuration.isExpanded.toggle()
                        }
                    } label: {
                        HStack(spacing: 0) {
                            configuration.label
                                .font(.headline)

                            Spacer()

                            Image(systemSymbol: .chevronForward)
                                .font(.subheadline)
                                .rotationEffect(configuration.isExpanded ? .degrees(90) : .zero)
                                .accessibilityHidden(true)
                        }
                        .padding(.xs)
                        .foregroundStyle(theme.text1)
                        .background(Material.thin)
                        .contentShape(RoundedRectangle(cornerRadius: .xxs))
                        .clipShape(RoundedRectangle(cornerRadius: .xxs))
                    }
                    .buttonStyle(.plain)

                    if configuration.isExpanded {
                        configuration.content
                            .padding(.top, .xxs)
                            .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
                    }
                }
            }
        }

    #endif

#endif

#if DEBUG
    #if canImport(SwiftUI)
        #if !os(watchOS) && !os(tvOS)
            import CalderSwiftUI
            import CalderUIKit
            import SnapshotPreviews
            import SwiftUI

            @MainActor enum ThemedDisclosureGroupStylePreviews: PreviewProvider, SnapshotProvider {
                static let defaultLayout: PreviewSnapshotLayout = .device

                @SnapshotBuilder static var snapshots: [PreviewSnapshot] {
                    PreviewSnapshot("expanded") {
                        ThemedDisclosureGroupStylePreviewHost(isExpanded: true)
                    }

                    PreviewSnapshot("collapsed") {
                        ThemedDisclosureGroupStylePreviewHost(isExpanded: false)
                    }
                }

                private struct ThemedDisclosureGroupStylePreviewHost: View {
                    @Environment(\.theme) private var theme
                    @State private var isExpanded: Bool

                    init(isExpanded: Bool) {
                        _isExpanded = State(initialValue: isExpanded)
                    }

                    var body: some View {
                        List {
                            DisclosureGroup("Disclosure Group", isExpanded: $isExpanded) {
                                HStack {
                                    Text("This is the content of the disclosure group.")
                                        .foregroundStyle(theme.text1)
                                        .font(.body)

                                    Spacer()
                                }
                                .padding(.xs)
                            }
                            .disclosureGroupStyle(ThemedDisclosureGroupStyle())
                            .applyThemedCell()
                        }
                        #if !os(macOS)
                        .listStyle(.insetGrouped)
                        .scrollContentBackground(.hidden)
                        .background(theme.backgroundGradient)
                        #endif
                    }
                }
            }
        #endif
    #endif
#endif
