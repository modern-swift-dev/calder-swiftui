#if os(iOS)
    import Accessibility
    import Foundation
    import SwiftUI
    import UIKit

    /// Hosts a SwiftUI view and collects the accessibility elements VoiceOver would see.
    ///
    /// SwiftUI only builds its accessibility tree while accessibility is active, so the helper
    /// enables it for the test process through `libAccessibility`, as accessibility snapshot tools do.
    @MainActor enum AccessibilityTree {
        /// A flattened accessibility element.
        struct Element {
            let label: String?
            let value: String?
            let traits: UIAccessibilityTraits
            let expandedStatus: UIAccessibility.ExpandedStatus
            let identifier: String?

            /// Reads the attributes of `object`.
            @MainActor init(_ object: NSObject) {
                label = object.accessibilityLabel
                value = object.accessibilityValue
                traits = object.accessibilityTraits
                expandedStatus = object.accessibilityExpandedStatus
                // SwiftUI's elements have an identifier without conforming to `UIAccessibilityIdentification`.
                let key = #keyPath(UIAccessibilityIdentification.accessibilityIdentifier)
                identifier = object.responds(to: Selector(key)) ? object.value(forKey: key) as? String : nil
            }
        }

        /// Returns the accessibility elements exposed by `view`, in traversal order.
        /// - Parameter view: The view to host in a window.
        /// - Returns: Every element whose `isAccessibilityElement` is `true`.
        static func elements(of view: some View) -> [Element] {
            withObjects(of: view) { $0.map(Element.init) }
        }

        /// Activates the element with the given label, as a VoiceOver double tap does.
        /// - Parameters:
        ///   - label: The label of the element to activate.
        ///   - view: The view to host in a window.
        ///   - change: Work to run right before the activation, before the view updates.
        /// - Returns: `true` if the element exists and handled the activation.
        static func activate(_ label: String, in view: some View, after change: () -> Void) -> Bool {
            withObjects(of: view) { objects in
                guard let object = objects.first(where: { $0.accessibilityLabel == label }) else {
                    return false
                }
                change()
                return object.accessibilityActivate()
            }
        }

        /// Activates the element with the given label in a window that is already on screen.
        /// - Returns: `true` if the element exists and handled the activation.
        static func activate(_ label: String, in window: UIWindow) -> Bool {
            enableAccessibility()
            var objects: [NSObject] = []
            collect(window, into: &objects)
            return objects.first { $0.accessibilityLabel == label }?.accessibilityActivate() ?? false
        }

        private static func withObjects<Value>(of view: some View, _ body: ([NSObject]) -> Value) -> Value {
            enableAccessibility()
            let controller = UIHostingController(rootView: view)
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 400))
            window.rootViewController = controller
            window.makeKeyAndVisible()
            controller.view.layoutIfNeeded()
            defer { window.isHidden = true }

            var objects: [NSObject] = []
            collect(controller.view, into: &objects)
            return body(objects)
        }

        /// Returns the accessibility elements in `view`, which a window must already show, in traversal order.
        static func elements(in view: UIView) -> [Element] {
            var objects: [NSObject] = []
            collect(view, into: &objects)
            return objects.map(Element.init)
        }

        /// Returns the Audio Graph descriptor of the first chart in `view`, which a window must already show.
        static func chartDescriptor(in view: UIView) -> AXChartDescriptor? {
            var result: AXChartDescriptor?
            visit(view) { object in
                if result == nil, let chart = object as? any AXChart {
                    result = chart.accessibilityChartDescriptor
                }
            }
            return result
        }

        private static func collect(_ object: NSObject, into result: inout [NSObject]) {
            visit(object) { object in
                if object.isAccessibilityElement {
                    result.append(object)
                }
            }
        }

        private static func visit(_ object: NSObject, _ body: (NSObject) -> Void) {
            body(object)
            if let elements = object.accessibilityElements {
                for case let child as NSObject in elements {
                    visit(child, body)
                }
            } else {
                let count = object.accessibilityElementCount()
                if count != NSNotFound {
                    for index in 0 ..< count {
                        if let child = object.accessibilityElement(at: index) as? NSObject {
                            visit(child, body)
                        }
                    }
                }
            }
            if let view = object as? UIView {
                for subview in view.subviews {
                    visit(subview, body)
                }
            }
        }

        /// Turns accessibility on for the test process.
        static func enableAccessibility() {
            let root = ProcessInfo.processInfo.environment["IPHONE_SIMULATOR_ROOT"] ?? ""
            guard let handle = dlopen(root + "/usr/lib/libAccessibility.dylib", RTLD_NOW),
                  let symbol = dlsym(handle, "_AXSApplicationAccessibilitySetEnabled") else {
                return
            }
            typealias SetEnabled = @convention(c) (Int32) -> Void
            unsafeBitCast(symbol, to: SetEnabled.self)(1)
        }
    }
#endif
