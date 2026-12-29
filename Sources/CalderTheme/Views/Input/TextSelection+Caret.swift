#if canImport(SwiftUI)
    import SwiftUI

    extension TextSelection {
        /// Returns the caret to set when a field replaces the text the user has just edited.
        ///
        /// The caret keeps its distance from the end of the text, so it returns to where the edit started
        /// when the field rejects the edit.
        /// - Parameters:
        ///   - selection: The selection in `text`.
        ///   - text: The text after the user's edit.
        ///   - newText: The text the field displays instead.
        /// - Returns: The caret in `newText`, or `nil` when `selection` is `nil` or isn't in `text`.
        static func caret(movedFrom selection: TextSelection?, in text: String, to newText: String) -> TextSelection? {
            // On macOS, SwiftUI also reports the selection of other text views, whose text can be longer.
            guard case let .selection(range) = selection?.indices, range.upperBound <= text.endIndex else {
                return nil
            }
            let distance = text.utf16.distance(from: range.upperBound, to: text.endIndex)
            let offset = max(newText.utf16.count - distance, 0)
            return TextSelection(insertionPoint: String.Index(utf16Offset: offset, in: newText))
        }
    }
#endif
