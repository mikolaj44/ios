import Foundation

struct Category: Identifiable, Hashable, Codable {
    let id: UUID
    let name: String
    let iconName: String
    let isCustom: Bool
    var shelfLifeDays: Int?

    func estimatedExpirationDate(from date: Date = Date(), calendar: Calendar = .current) -> Date? {
        guard let days = shelfLifeDays, days > 0 else { return nil }
        return calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: date))
    }

    // Keep persisted IDs and names; normalize only the presentation of built-in icons.
    var displayIconName: String {
        if isCustom { return "star.fill" }
        switch name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "pl_PL")) {
        case "nabial": return "drop.fill"
        case "mieso": return "fork.knife"
        case "warzywa": return "carrot.fill"
        case "owoce": return "leaf"
        case "napoje": return "cup.and.saucer"
        case "mrozone", "mrozonki": return "snowflake"
        case "slodycze": return "birthday.cake.fill"
        case "suche", "produkty suche": return "leaf"
        default: return iconName
        }
    }
    
    init(id: UUID = UUID(), name: String, iconName: String, isCustom: Bool = false, shelfLifeDays: Int? = nil) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.isCustom = isCustom
        self.shelfLifeDays = shelfLifeDays
    }
}
