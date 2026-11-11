import SwiftUI

    @main
struct FoodGuardApp: App {
    @StateObject private var productStore = PersistentStore<Product>(
        fileName: "products.json",
        defaultItems: defaultProducts
    )

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(productStore)
        }
    }
}
