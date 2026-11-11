import Foundation
	
let defaultProducts = [
    Product(
        name: "Jogurt naturalny",
        category: Category(name: "Nabiał", iconName: "waterbottle.fill"),
        imageName: "yogurt",
        expirationDate: Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
    ),
    Product(
        name: "Pomidory",
        category: Category(name: "Warzywa", iconName: "carrot.fill"),
        imageName: "tomatoes",
        expirationDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()) ?? Date()
    ),
    Product(
        name: "Pierś z kurczaka",
        category: Category(name: "Mięso", iconName: "fork.knife"),
        imageName: "chicken",
        expirationDate: Calendar.current.date(byAdding: .day, value: 0, to: Date()) ?? Date()
    ),
    Product(
        name: "Mleko 2%",
        category: Category(name: "Nabiał", iconName: "waterbottle.fill"),
        imageName: "milk",
        expirationDate: Calendar.current.date(byAdding: .day, value: 2, to: Date()) ?? Date()
    ),
    Product(
        name: "Jabłka",
        category: Category(name: "Owoce", iconName: "apple.logo"),
        imageName: "apple.circle.fill",
        expirationDate: Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
    ),
    Product(
        name: "Makaron",
        category: Category(name: "Produkty suche", iconName: "laurel.leading"),
        imageName: "takeoutbag.and.cup.and.straw.fill",
        expirationDate: Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
    )
]
