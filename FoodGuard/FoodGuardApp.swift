import SwiftUI

@main	
struct FoodGuardApp: App {
    @StateObject private var productStore = PersistentStore<Product>(
        fileName: "products.json",
        defaultItems: defaultProducts
    )
    
    @StateObject private var categoryStore = PersistentStore<Category>(
        fileName: "categories.json",
        defaultItems: defaultCategories
    )

    var body: some Scene {
        WindowGroup {	
            ContentView()
                .environmentObject(productStore)
                .environmentObject(categoryStore)
        }
    }
}
