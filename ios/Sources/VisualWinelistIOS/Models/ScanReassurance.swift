import Foundation

/// Wine-themed reassurance lines shown beneath the real stage message during the
/// pre-first-image scan wait. They escalate gently (à la Claude Code's batch
/// messaging) so the long, silent Ollama vision pass feels attended-to rather
/// than frozen. The sequence is a pure value so the escalation/clamp logic is
/// unit-testable without a running view; the 2–4s timing lives in `ScanningView`.
enum ScanReassurance {
    static let lines = [
        "Still perusing the list…",
        "Checking the vintages…",
        "Decanting the details…",
        "Consulting the sommelier…",
        "Almost poured…",
    ]

    /// The reassurance line for a given tick index, clamped so it never loops
    /// back (a regression from "Almost poured…" to "Still perusing…" would read
    /// as going backwards) and negative/oversized indices are always safe.
    static func line(at index: Int) -> String {
        lines[min(max(index, 0), lines.count - 1)]
    }

    /// The next index in the escalation, or nil once the last line is reached.
    /// The sequence steps forward then holds — it never loops. Starting from -1
    /// (hidden) yields 0, 1, … up to the last index, then nil. This is the
    /// escalate-then-stop contract the waiting screen's timer drives; keeping it
    /// pure makes it unit-testable outside the SwiftUI view.
    static func nextIndex(after index: Int) -> Int? {
        index < lines.count - 1 ? index + 1 : nil
    }
}
