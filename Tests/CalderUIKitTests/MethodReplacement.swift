#if canImport(UIKit) && !os(watchOS)
    import ObjectiveC

    /// Replaces an Objective-C instance method of a system class, so a test can answer in place of the system.
    ///
    /// Call ``restore()`` before the test ends. Suites that use it must be serialized.
    @MainActor struct MethodReplacement {
        private let method: Method
        private let original: IMP

        /// - Parameter block: A `@convention(block)` closure that takes the receiver followed by the method's arguments.
        init?(_ type: AnyClass, _ selector: Selector, with block: Any) {
            guard let method = class_getInstanceMethod(type, selector) else {
                return nil
            }
            self.method = method
            original = method_setImplementation(method, imp_implementationWithBlock(block))
        }

        func restore() {
            method_setImplementation(method, original)
        }
    }
#endif
