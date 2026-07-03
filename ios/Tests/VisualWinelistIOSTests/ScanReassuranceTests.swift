// iOS tests run via:
//   xcodebuild test -scheme VisualWinelistIOS \
//     -destination "platform=iOS Simulator,name=iPhone 17"

import XCTest

@testable import VisualWinelistIOS

final class ScanReassuranceTests: XCTestCase {

    func testFirstIndexReturnsFirstLine() {
        XCTAssertEqual(ScanReassurance.line(at: 0), "Still perusing the list…")
    }

    func testLastIndexReturnsLastLine() {
        let last = ScanReassurance.lines.count - 1
        XCTAssertEqual(ScanReassurance.line(at: last), "Almost poured…")
    }

    func testOversizedIndexClampsToLastLine() {
        // Never loops back — an index past the end holds on the final line.
        XCTAssertEqual(ScanReassurance.line(at: 999), ScanReassurance.lines.last)
    }

    func testNegativeIndexClampsToFirstLine() {
        XCTAssertEqual(ScanReassurance.line(at: -5), ScanReassurance.lines.first)
    }

    func testEveryIndexIsNonEmpty() {
        for i in 0..<ScanReassurance.lines.count {
            XCTAssertFalse(ScanReassurance.line(at: i).isEmpty)
        }
    }

    // Pin the escalation contract so a future edit that collapses or reorders
    // lines (e.g. "Almost poured…" before "Still perusing…") fails loudly.
    func testLinesAreDistinct() {
        XCTAssertEqual(
            Set(ScanReassurance.lines).count, ScanReassurance.lines.count,
            "Reassurance lines must be distinct")
    }

    func testEscalationOrderIsPinned() {
        XCTAssertEqual(ScanReassurance.lines.count, 5)
        XCTAssertEqual(ScanReassurance.lines.first, "Still perusing the list…")
        XCTAssertEqual(ScanReassurance.lines.last, "Almost poured…")
    }

    // nextIndex is the escalate-then-stop contract the waiting screen's timer
    // drives; the View's .task loop isn't unit-testable, so cover it here.
    func testNextIndexAdvancesFromHiddenThroughLastThenStops() {
        var index = -1
        var visited: [Int] = []
        while let next = ScanReassurance.nextIndex(after: index) {
            visited.append(next)
            index = next
        }
        XCTAssertEqual(visited, [0, 1, 2, 3, 4])
    }

    func testNextIndexReturnsNilAtLastLine() {
        XCTAssertNil(ScanReassurance.nextIndex(after: ScanReassurance.lines.count - 1))
    }

    func testNextIndexNeverExceedsLastLine() {
        XCTAssertNil(ScanReassurance.nextIndex(after: 999))
    }
}
