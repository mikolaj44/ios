import Foundation

struct Category: Identifiable, Hashable, Codable {
    let id: UUID
    let name: String
    let iconName: String
    let isCustom: Bool // todo: probably some star icon if true
    
    init(id: UUID = UUID(), name: String, iconName: String, isCustom: Bool = false) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.isCustom = isCustom
    }
}
