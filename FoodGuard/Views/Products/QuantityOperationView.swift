import SwiftUI

struct QuantityOperation: Identifiable {
    let product: Product
    let status: ProductStatus
    var id: UUID { product.id }

    func quantity(from text: String) -> Int? {
        guard !text.isEmpty,
              text.allSatisfy({ $0.isASCII && $0.isNumber }),
              let value = Int(text),
              value >= 1, value <= product.quantity else { return nil }
        return value
    }
}

struct QuantityOperationView: View {
    @Environment(\.dismiss) private var dismiss
    let operation: QuantityOperation
    let confirm: (Int) -> Void
    @State private var quantityText = "1"
    @State private var confirming = false
    private var quantity: Int? { operation.quantity(from: quantityText) }
    var body: some View {
        NavigationView {
            Form {
                Text(operation.product.name)
                TextField("Liczba sztuk (1–\(operation.product.quantity))", text: $quantityText)
                    .keyboardType(.numberPad)
                Button("Cała ilość") { quantityText = String(operation.product.quantity) }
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
