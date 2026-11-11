import Foundation
import SwiftUI

struct Product: Identifiable, Hashable, Codable {
    let id: UUID
    let name: String
    let category: Category
    let imageName: String
    let expiryDate: Date
    
    init(id: UUID = UUID(), name: String, category: Category, imageName: String, expiryDate: Date) {
        self.id = id
        self.name = name
        self.category = category
        self.imageName = imageName
        self.expiryDate = expiryDate
    }
    
    var daysLeft : Int {
        let currDate = Date()
        return Calendar.current.dateComponents([.day], from: currDate, to: expiryDate).day ?? 0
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
