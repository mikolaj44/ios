import Foundation

let defaultCategories = [
    Category(name: "Nabiał", iconName: "drop.fill"),
    Category(name: "Warzywa", iconName: "carrot.fill"),
    Category(name: "Mięso", iconName: "fork.knife"),
    Category(name: "Pieczywo", iconName: "takeoutbag.and.cup.and.straw"),
    Category(name: "Owoce", iconName: "leaf.fill"),
    Category(name: "Produkty suche", iconName: "bag.fill"),
    Category(name: "Napoje", iconName: "cup.and.saucer"),
    Category(name: "Mrożone", iconName: "snowflake"),
    Category(name: "Słodycze", iconName: "birthday.cake.fill"),
    Category(name: "Inne", iconName: "shippingbox")
]

let defaultProducts = [
    Product(
        name: "Jogurt naturalny",
        category: defaultCategories[0],
        imageName: "yogurt",
        expirationDate: Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
    ),
    Product(
        name: "Pomidory",
        category: defaultCategories[1],
        imageName: "tomatoes",
        expirationDate: Calendar.current.date(byAdding: .day, value: 3, to: Date()) ?? Date()
    ),
    Product(
        name: "Pierś z kurczaka",
        category: defaultCategories[2],
        imageName: "chicken",
        expirationDate: Calendar.current.date(byAdding: .day, value: 0, to: Date()) ?? Date()
    ),
    Product(
        name: "Mleko 2%",
        category: defaultCategories[0],
        imageName: "milk",
        expirationDate: Calendar.current.date(byAdding: .day, value: 2, to: Date()) ?? Date()
    ),
    Product(
        name: "Jabłka",
        category: defaultCategories[4],
        imageName: "apple.circle.fill",
        expirationDate: Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
    ),
    Product(
        name: "Makaron",
        category: defaultCategories[5],
        imageName: "takeoutbag.and.cup.and.straw.fill",
        expirationDate: Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
    )
]
