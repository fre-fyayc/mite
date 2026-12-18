import Foundation

/// Edits to the ordered list of pairs. Plain values in and out, so the checks can run them without AppKit.
enum PairList {
    /// Moves the rows in `rows` so they land before `destination`, an index in the list before the move.
    /// Returns the new list and where the moved rows now are.
    static func moving(_ pairs: [FavoritePair], rows: IndexSet, to destination: Int) -> (pairs: [FavoritePair], rows: IndexSet) {
        let valid = rows.filteredIndexSet { pairs.indices.contains($0) }
        guard !valid.isEmpty else { return (pairs, []) }
        let moved = valid.map { pairs[$0] }
        var rest = pairs
        for index in valid.reversed() {
            rest.remove(at: index)
        }
        let clamped = min(max(0, destination), pairs.count)
        let insertAt = clamped - valid.count(in: 0 ..< clamped)
        rest.insert(contentsOf: moved, at: insertAt)
        return (rest, IndexSet(insertAt ..< insertAt + moved.count))
    }

    static func removing(_ pairs: [FavoritePair], rows: IndexSet) -> [FavoritePair] {
        pairs.enumerated().filter { !rows.contains($0.offset) }.map(\.element)
    }

    /// Renames one pair. An empty or blank name keeps the old one, as Finder does.
    static func renaming(_ pairs: [FavoritePair], row: Int, to name: String) -> [FavoritePair] {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard pairs.indices.contains(row), !trimmed.isEmpty else { return pairs }
        var copy = pairs
        copy[row].label = trimmed
        return copy
    }

    /// True when another pair already has this name.
    static func nameIsShared(_ pairs: [FavoritePair], row: Int) -> Bool {
        guard pairs.indices.contains(row) else { return false }
        let name = pairs[row].label
        return pairs.indices.contains { $0 != row && pairs[$0].label == name }
    }
}
