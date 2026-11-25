import SwiftUI

struct QuantityOperation: Identifiable {
    let product: Product
    let status: ProductStatus
    var id: UUID { product.id }

    func validatedQuantity(_ quantity: Int?) -> Int? {
        guard let value = quantity,
              value >= 1, value <= product.quantity else { return nil }
        return value
    }
}

struct QuantityOperationView: View {
    @Environment(\.dismiss) private var dismiss
    let operation: QuantityOperation
    let confirm: (Int) -> Void
    @State private var quantityValue: Int? = 1
    @State private var confirming = false
    private var quantity: Int? { operation.validatedQuantity(quantityValue) }
    var body: some View {
        NavigationView {
            Form {
                Text(operation.product.name)
                if operation.product.quantity > 1 {
                    TextField("Liczba sztuk (1–\(operation.product.quantity))", value: $quantityValue, format: .number.grouping(.never))
                        .keyboardType(.numberPad)
                    Button("Cała ilość") { quantityValue = operation.product.quantity }
                }
                Button(operation.status == .consumed ? "Zużyj" : "Wyrzuć") { confirming = true }
                    .disabled(quantity == nil)
            }
            .navigationTitle(operation.status == .consumed ? "Zużyj produkt" : "Wyrzuć produkt")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Anuluj") { dismiss() } } }
            .alert(operation.status == .consumed ? "Zużycie produktu" : "Wyrzucenie produktu", isPresented: $confirming) {
                Button(operation.status == .consumed ? "Zużyj" : "Wyrzuć", role: .destructive) {
                    guard let quantity = quantity else { return }
                    confirm(quantity)
                    dismiss()
                }
                Button("Anuluj", role: .cancel) {}
            } message: { Text("Czy jesteś pewien?") }
        }.navigationViewStyle(.stack)
    }
}
