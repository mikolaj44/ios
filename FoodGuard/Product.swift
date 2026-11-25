import Foundation
import SwiftUI

enum ProductStatus: String, Codable, CaseIterable {
    case active, consumed, discarded
    var title: String {
        switch self { case .active: return "Aktywne"; case .consumed: return "Zużyte"; case .discarded: return "Wyrzucone" }
    }
}

struct Product: Identifiable, Hashable, Codable {
    let id: UUID
    var name: String
    var quantity: Int
    var category: Category
    var imageName: String
    var expirationDate: Date
    var status: ProductStatus
    var createdAt: Date
    var statusChangedAt: Date?
    var barcode: String?

    init(id: UUID = UUID(), name: String, quantity: Int = 1, category: Category, imageName: String = "shippingbox", expirationDate: Date = Date(), status: ProductStatus = .active, createdAt: Date = Date(), statusChangedAt: Date? = nil, barcode: String? = nil) {
        self.id = id; self.name = name; self.quantity = quantity; self.category = category
        self.imageName = imageName; self.expirationDate = expirationDate; self.status = status
        self.createdAt = createdAt; self.statusChangedAt = statusChangedAt; self.barcode = barcode
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, quantity, category, imageName, expirationDate, status, createdAt, statusChangedAt, barcode
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        quantity = try c.decode(Int.self, forKey: .quantity)
        category = try c.decode(Category.self, forKey: .category)
        imageName = try c.decode(String.self, forKey: .imageName)
        expirationDate = try c.decode(Date.self, forKey: .expirationDate)
        status = try c.decodeIfPresent(ProductStatus.self, forKey: .status) ?? .active
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        statusChangedAt = try c.decodeIfPresent(Date.self, forKey: .statusChangedAt)
        barcode = try c.decodeIfPresent(String.self, forKey: .barcode)
    }

    func daysLeft(at date: Date, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: expirationDate)).day ?? 0
    }
    var daysLeft: Int { daysLeft(at: Date()) }
    var expiryText: String {
        if daysLeft < 0 { return "Po terminie" }
        if daysLeft == 0 { return "Kończy się dzisiaj" }
        if daysLeft == 1 { return "Kończy się za 1 dzień" }
        return "Kończy się za \(daysLeft) dni"
    }
    var statusColor: Color { daysLeft <= 1 ? .red : daysLeft <= 3 ? .orange : AppTheme.green }
}
