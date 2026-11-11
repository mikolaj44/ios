import Foundation
import SwiftUI

struct Product: Identifiable, Hashable, Codable {
    let id: UUID
    var name: String
    var quantity: Int
    var category: Category
    var imageName: String
    var expirationDate: Date
    
    init(id: UUID = UUID(), name: String, quantity: Int = 1, category: Category, imageName: String, expirationDate: Date) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.category = category
        self.imageName = imageName
        self.expirationDate = expirationDate
    }
    
    var daysLeft : Int {
        let currDate = Date()
        return Calendar.current.dateComponents([.day], from: currDate, to: expirationDate).day ?? 0
    }

    var expiryText: String {
        if daysLeft < 0 { return "Po terminie" }
        if daysLeft == 0 { return "Kończy się dzisiaj" }
        if daysLeft == 1 { return "Kończy się za 1 dzień" }
        return "Kończy się za \(daysLeft) dni"
    }

    var statusColor: Color {
        if daysLeft <= 1 { return .red }
        if daysLeft <= 3 { return .orange }
        return AppTheme.green
    }
}
