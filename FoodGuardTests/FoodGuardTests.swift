//
//  FoodGuardTests.swift
//  FoodGuardTests
//
//  Created by mikolaj on 04/11/2026.
//

import XCTest
@testable import FoodGuard

class FoodGuardTests: XCTestCase {

    override func setUpWithError() throws {
        // Put setup code here. This method is called before the invocation of each test method in the class.
    }

    override func tearDownWithError() throws {
        // Put teardown code here. This method is called after the invocation of each test method in the class.
    }

    func testExample() throws {
        // This is an example of a functional test case.
        // Use XCTAssert and related functions to verify your tests produce the correct results.
        // Any test you write for XCTest can be annotated as throws and async.
        // Mark your test throws to produce an unexpected failure when your test encounters an uncaught error.
        // Mark your test async to allow awaiting for asynchronous code to complete. Check the results with assertions afterwards.
    }

    func testExpiryUsesCalendarDaysAcrossMidnight() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = calendar.date(from: DateComponents(year: 2026, month: 11, day: 18, hour: 23, minute: 59))!
        let tomorrow = calendar.date(from: DateComponents(year: 2026, month: 11, day: 19))!
        let product = Product(name: "Mleko", category: Category(name: "Nabiał", iconName: "drop"), expirationDate: tomorrow)
        XCTAssertEqual(product.daysLeft(at: now, calendar: calendar), 1)
        XCTAssertEqual(product.daysLeft(at: tomorrow, calendar: calendar), 0)
    }

    func testLegacyProductsMigrateWithoutLosingIdentity() throws {
        let original = Product(name: "Jogurt", quantity: 2, category: Category(name: "Nabiał", iconName: "drop"))
        let data = try JSONEncoder().encode(original)
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        for key in ["status", "createdAt", "statusChangedAt", "barcode"] { json.removeValue(forKey: key) }
        let legacy = try JSONSerialization.data(withJSONObject: json)
        let migrated = try JSONDecoder().decode(Product.self, from: legacy)
        XCTAssertEqual(migrated.id, original.id)
        XCTAssertEqual(migrated.quantity, 2)
        XCTAssertEqual(migrated.status, .active)
        XCTAssertNil(migrated.statusChangedAt)
    }

    func testHistorySurvivesSerialization() throws {
        let product = Product(name: "Pomidory", category: Category(name: "Warzywa", iconName: "leaf"), status: .discarded, statusChangedAt: Date(), barcode: "5901234123457")
        let restored = try JSONDecoder().decode(Product.self, from: JSONEncoder().encode(product))
        XCTAssertEqual(restored, product)
    }

    func testCategoryPeriodIsOptionalAndPersistent() throws {
        let category = Category(name: "Własna", iconName: "star", isCustom: true, shelfLifeDays: 4)
        let restored = try JSONDecoder().decode(Category.self, from: JSONEncoder().encode(category))
        XCTAssertEqual(restored.shelfLifeDays, 4)
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(category)) as? [String: Any])
        json.removeValue(forKey: "shelfLifeDays")
        let legacy = try JSONDecoder().decode(Category.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(legacy.shelfLifeDays)
        XCTAssertEqual(legacy.id, category.id)
    }

    func testPerformanceExample() throws {
        // This is an example of a performance test case.
        self.measure {
            // Put the code you want to measure the time of here.
        }
    }

    func testCategoryEstimateStartsAtTodayAndUsesCalendarDays() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Warsaw")!
        let now = calendar.date(from: DateComponents(year: 2026, month: 3, day: 28, hour: 23))!
        let expected = calendar.date(from: DateComponents(year: 2026, month: 3, day: 30))!
        let category = Category(name: "Test", iconName: "star", shelfLifeDays: 2)
        XCTAssertEqual(category.estimatedExpirationDate(from: now, calendar: calendar), expected)
        XCTAssertNil(Category(name: "Bez okresu", iconName: "star").estimatedExpirationDate(from: now, calendar: calendar))
    }

    func testStatisticsPeriodBoundariesAndQuantities() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        let now = calendar.date(from: DateComponents(year: 2026, month: 11, day: 18, hour: 12))!
        let current = calendar.dateInterval(of: .weekOfYear, for: now)!.start
        let start = calendar.date(byAdding: .weekOfYear, value: -3, to: current)!
        let earlier = calendar.date(byAdding: .day, value: -1, to: start)!
        let category = Category(name: "Test", iconName: "star")
        let products = [
            Product(name: "Aktywny", quantity: 1, category: category),
            Product(name: "Zużyty", quantity: 3, category: category, status: .consumed, statusChangedAt: current),
            Product(name: "Wyrzucony", quantity: 2, category: category, status: .discarded, statusChangedAt: start),
            Product(name: "Poprzedni okres", quantity: 4, category: category, status: .discarded, statusChangedAt: earlier)
        ]
        let stats = StatisticsSnapshot(products: products, weeks: 4, now: now, calendar: calendar)
        XCTAssertEqual(stats.total, 6)
        XCTAssertEqual(stats.buckets.count, 4)
        XCTAssertEqual(stats.buckets[0].discarded, 2)
        XCTAssertEqual(stats.buckets[3].consumed, 3)
        XCTAssertEqual(stats.consumedThisWeek, 3)
        XCTAssertEqual(stats.improvement, 50)
        let empty = StatisticsSnapshot(products: [], weeks: 4, now: now, calendar: calendar)
        XCTAssertEqual(empty.total, 0)
        XCTAssertNil(empty.improvement)
    }

    func testRemoteImageReferenceSurvivesSaving() throws {
        let product = Product(name: "Skanowany", category: Category(name: "Test", iconName: "star"), imageName: "https://images.openfoodfacts.org/test.jpg")
        let decoded = try JSONDecoder().decode(Product.self, from: JSONEncoder().encode(product))
        XCTAssertEqual(decoded.imageName, product.imageName)
    }

    func testQuantityInputAcceptsOnlyValuesWithinAvailableStock() {
        let product = Product(name: "Mleko", quantity: 6, category: Category(name: "Nabiał", iconName: "drop"))
        for status in [ProductStatus.consumed, .discarded] {
            let operation = QuantityOperation(product: product, status: status)
            XCTAssertEqual(operation.validatedQuantity(1), 1)
            XCTAssertEqual(operation.validatedQuantity(3), 3)
            XCTAssertEqual(operation.validatedQuantity(6), 6)
            let invalidInputs: [Int?] = [nil, 0, 7, -1, Int.max]
            for input in invalidInputs {
                XCTAssertNil(operation.validatedQuantity(input), "Should reject: \(String(describing: input))")
            }
        }
    }

    func testSingleItemOperationAcceptsOnlyOne() {
        let product = Product(name: "Mleko", quantity: 1, category: Category(name: "Nabiał", iconName: "drop"))
        for status in [ProductStatus.consumed, .discarded] {
            let operation = QuantityOperation(product: product, status: status)
            XCTAssertEqual(operation.validatedQuantity(1), 1)
            XCTAssertNil(operation.validatedQuantity(2))
        }
    }

}
