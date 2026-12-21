import XCTest
@testable import LavalBins

final class ScheduleEngineTests: XCTestCase {
    private let engine = ScheduleEngine()
    private let calendar = ScheduleEngine.lavalCalendar

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 9))!
    }

    func testZone13AnchorDates() {
        XCTAssertEqual(engine.tuesdayBinType(for: date(2026, 12, 22), zone: 13), .trash)
        XCTAssertEqual(engine.tuesdayBinType(for: date(2026, 12, 29), zone: 13), .recycling)
        XCTAssertEqual(engine.tuesdayBinType(for: date(2027, 1, 4), zone: 13), .recycling)
        XCTAssertEqual(engine.tuesdayBinType(for: date(2027, 1, 11), zone: 13), .trash)
        XCTAssertEqual(engine.tuesdayBinType(for: date(2027, 1, 18), zone: 13), .recycling)
        XCTAssertEqual(engine.tuesdayBinType(for: date(2027, 1, 25), zone: 13), .trash)
    }

    func testZone132027TuesdayRotationFollows14DayCycle() {
        XCTAssertEqual(engine.tuesdayBinType(for: date(2027, 1, 5), zone: 13), .recycling)
        XCTAssertEqual(engine.tuesdayBinType(for: date(2027, 1, 12), zone: 13), .trash)
        XCTAssertEqual(engine.tuesdayBinType(for: date(2027, 1, 19), zone: 13), .recycling)
        XCTAssertEqual(engine.tuesdayBinType(for: date(2027, 1, 26), zone: 13), .trash)
        XCTAssertEqual(engine.tuesdayBinType(for: date(2027, 2, 2), zone: 13), .recycling)
    }

    func testNextTuesdayAndFollowingTuesdayFromMondayDec21() {
        let monday = date(2026, 12, 21)
        let nextTuesday = engine.nextTuesdayPickup(from: monday, zone: 13)
        let following = engine.followingTuesdayPickup(from: monday, zone: 13)

        XCTAssertEqual(calendar.component(.day, from: nextTuesday.date), 22)
        XCTAssertEqual(nextTuesday.binType, .trash)
        XCTAssertEqual(calendar.component(.day, from: following.date), 29)
        XCTAssertEqual(following.binType, .recycling)
    }

    func testNextOrganicsIsThursday() {
        let monday = date(2026, 12, 21)
        let organics = engine.nextOrganicsPickup(from: monday, zone: 13)

        XCTAssertEqual(calendar.component(.weekday, from: organics.date), 5) // Thursday
        XCTAssertEqual(calendar.component(.day, from: organics.date), 24)
        XCTAssertEqual(organics.binType, .organics)
    }

    func testCountdownText() {
        let base = date(2026, 12, 21)
        XCTAssertEqual(engine.countdownText(to: date(2026, 12, 21), from: base), "Today")
        XCTAssertEqual(engine.countdownText(to: date(2026, 12, 22), from: base), "Tomorrow")
        XCTAssertEqual(engine.countdownText(to: date(2026, 12, 24), from: base), "In 3 days")
    }
}
