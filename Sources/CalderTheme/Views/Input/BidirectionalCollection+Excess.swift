extension BidirectionalCollection<Character> {
    /// Returns the characters to remove so the text respects a length limit.
    ///
    /// When the text after the caret was already there before the edit, the characters end at the caret, so
    /// only what the edit inserted is removed. Otherwise they are the end of the text.
    /// - Parameters:
    ///   - maxLength: The maximum number of characters.
    ///   - previous: The characters before the edit, or while the inserted text was being composed.
    ///   - caret: The caret after the edit, or `nil` when it's unknown.
    /// - Returns: The range to remove, or `nil` when the text respects the limit.
    func excess(over maxLength: Int, previous: Self, caret: Index?) -> Range<Index>? {
        let excess = count - maxLength
        guard excess > 0 else {
            return nil
        }
        if let caret, let start = index(caret, offsetBy: -excess, limitedBy: startIndex) {
            let following = self[caret...]
            if previous.suffix(following.count).elementsEqual(following) {
                return start ..< caret
            }
        }
        return index(startIndex, offsetBy: maxLength) ..< endIndex
    }
}
