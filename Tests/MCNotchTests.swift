import XCTest
@testable import MCNotchCore

final class NotchManagerTests: XCTestCase {
    func testSingletonExists() {
        let manager = NotchManager.shared
        XCTAssertNotNil(manager)
    }
    
    func testDefaultNotchSize() {
        let defaultSize = NotchManager.NotchSize.default
        XCTAssertEqual(defaultSize.width, 200)
        XCTAssertEqual(defaultSize.height, 32)
    }
    
    func testExpandedNotchSize() {
        let expandedSize = NotchManager.NotchSize.expanded
        XCTAssertEqual(expandedSize.width, 420)
        XCTAssertEqual(expandedSize.height, 180)
    }
}

final class TimerTests: XCTestCase {
    func testTimerFormattedRemaining() {
        let timer = NotchTimer(name: "Test", duration: 125)
        XCTAssertEqual(timer.formattedRemaining, "02:05")
    }
    
    func testTimerProgress() {
        var timer = NotchTimer(name: "Test", duration: 100)
        timer.remaining = 50
        XCTAssertEqual(timer.progress, 0.5)
    }
}

final class ClipboardItemTests: XCTestCase {
    func testTextItemCreation() {
        let item = ClipboardItem(content: "Hello World")
        XCTAssertEqual(item.type, .text)
        XCTAssertEqual(item.content, "Hello World")
    }
    
    func testURLItemCreation() {
        let item = ClipboardItem(content: "https://example.com", type: .url)
        XCTAssertEqual(item.type, .url)
    }
}
