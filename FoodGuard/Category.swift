import Foundation

struct Category: Identifiable, Hashable, Codable {
    let id: UUID
    let name: String
    let iconName: String
    let isCustom: Bool
    var shelfLifeDays: Int?
    
    init(id: UUID = UUID(), name: String, iconName: String, isCustom: Bool = false, shelfLifeDays: Int? = nil) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.isCustom = isCustom
        self.shelfLifeDays = shelfLifeDays
    }
}
