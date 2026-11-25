import SwiftUI

struct QuantityOperation: Identifiable {
    let product: Product
    let status: ProductStatus
    var id: UUID { product.id }
}

struct QuantityOperationView: View {
    @Environment(\.dismiss) private var dismiss
    let operation: QuantityOperation
    let confirm: (Int) -> Void
    @State private var quantity = 1
    @State private var confirming = false
    var body: some View {
        NavigationView {
            Form {
                Text(operation.product.name)
                Stepper("Ilość: \(quantity) szt.", value: $quantity, in: 1...operation.product.quantity)
                Button("Cała ilość") { quantity = operation.product.quantity }
                Button(operation.status == .consumed ? "Zużyj" : "Wyrzuć") { confirming = true }
            }
            .navigationTitle(operation.status == .consumed ? "Zużyj produkt" : "Wyrzuć produkt")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Anuluj") { dismiss() } } }
            .alert(operation.status == .consumed ? "Zużycie produktu" : "Wyrzucenie produktu", isPresented: $confirming) {
                Button(operation.status == .consumed ? "Zużyj" : "Wyrzuć", role: .destructive) { confirm(quantity); dismiss() }
                Button("Anuluj", role: .cancel) {}
            } message: { Text("Czy jesteś pewien?") }
        }.navigationViewStyle(.stack)
    }
}
