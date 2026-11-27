import XCTest
@testable import TripMate

final class TripMateTests: XCTestCase {
    func testEmailValidationAcceptsNormalizedAddress() {
        XCTAssertNil(Validation.validateEmail("  traveler@example.com "))
        XCTAssertNotNil(Validation.validateEmail("not-an-email"))
    }

    func testPasswordValidationRequiresLetterNumberAndMinimumLength() {
        XCTAssertNil(Validation.validatePassword("Trip1234"))
        XCTAssertNotNil(Validation.validatePassword("short1"))
        XCTAssertNotNil(Validation.validatePassword("lettersonly"))
    }

    func testConfirmPasswordValidation() {
        XCTAssertNil(Validation.validateConfirmPassword("Trip1234", "Trip1234"))
        XCTAssertNotNil(Validation.validateConfirmPassword("Trip1234", "trip1234"))
    }

    func testTripValidationRejectsInvalidDatesAndBudget() {
        let start = Date()
        let end = Calendar.current.date(byAdding: .day, value: 2, to: start)!
        XCTAssertNil(Validation.validateTrip(
            title: "Paris weekend",
            destination: "France",
            start: start,
            end: end,
            budget: "1200"
        ))
        XCTAssertNotNil(Validation.validateTrip(
            title: "Paris weekend",
            destination: "France",
            start: end,
            end: start,
            budget: "1200"
        ))
        XCTAssertNotNil(Validation.validateTrip(
            title: "Paris weekend",
            destination: "France",
            start: start,
            end: end,
            budget: "-1"
        ))
    }

    func testTripDurationIncludesBothEndDays() {
        let start = Calendar.current.date(from: DateComponents(year: 2026, month: 6, day: 1))!
        let end = Calendar.current.date(from: DateComponents(year: 2026, month: 6, day: 4))!
        let trip = Trip(
            title: "Test",
            destination: "France",
            startDate: start,
            endDate: end,
            budget: 0,
            currency: "EUR"
        )
        XCTAssertEqual(trip.durationDays, 4)
    }

    func testActivityValidationChecksTitleTimeAndPastDate() {
        let future = Calendar.current.date(byAdding: .day, value: 1, to: Date())!
        XCTAssertNil(Validation.validateActivity(title: "Louvre", date: future, time: "09:00"))
        XCTAssertNotNil(Validation.validateActivity(title: "", date: future, time: "09:00"))
        XCTAssertNotNil(Validation.validateActivity(title: "Louvre", date: future, time: ""))
        let past = Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        XCTAssertNotNil(Validation.validateActivity(title: "Louvre", date: past, time: "09:00"))
    }

    func testAdvertisingUsesOfficialTestIDs() {
        XCTAssertEqual(
            AppConfig.bannerAdUnitID,
            "ca-app-pub-3940256099942544/2934735716"
        )
        XCTAssertEqual(
            AppConfig.interstitialAdUnitID,
            "ca-app-pub-3940256099942544/4411468910"
        )
    }

    func testLocalizationFallbackIsReadable() {
        XCTAssertFalse(L10n["home.title"].isEmpty)
    }
}
