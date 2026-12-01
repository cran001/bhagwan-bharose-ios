import XCTest
@testable import BhagwanBharose

final class InputSanitizerTests: XCTestCase {
    func testSanitizePostStripsHTMLAndXSS() {
        let raw = "  <script>alert('xss')</script> Hare \"Krishna\" & <b>Radhe</b>  "
        let cleaned = InputSanitizer.sanitizePostContent(raw)
        XCTAssertFalse(cleaned.contains("<"))
        XCTAssertFalse(cleaned.contains(">"))
        XCTAssertFalse(cleaned.contains("\""))
        XCTAssertFalse(cleaned.contains("&"))
        XCTAssertTrue(cleaned.contains("Hare Krishna"))
    }

    func testCoordinateSanitizationRoundsToTwoDecimals() {
        XCTAssertEqual(InputSanitizer.sanitizeCoordinate(27.58339), 27.58, accuracy: 0.0001)
        XCTAssertEqual(InputSanitizer.sanitizeCoordinate(77.7099), 77.70, accuracy: 0.0001)
    }

    func testPhoneValidationAndMasking() {
        XCTAssertTrue(InputSanitizer.isValidPhoneNumber("+919876543210"))
        XCTAssertFalse(InputSanitizer.isValidPhoneNumber("12345"))
        XCTAssertEqual(InputSanitizer.maskPhoneNumber("+919876543210"), "•••••••••3210")
    }
}
