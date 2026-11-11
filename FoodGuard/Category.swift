import Foundation

struct Category: Identifiable, Hashable, Codable {
    let id: UUID
    let name: String
    let iconName: String // custom if empty or one icon for customs
    
    init(id: UUID = UUID(), name: String, iconName: String) {
        self.id = id
        self.name = name
        self.iconName = iconName
    }
}
