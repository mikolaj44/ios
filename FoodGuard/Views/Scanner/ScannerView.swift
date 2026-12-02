import SwiftUI

struct ScannerView: View {
    let onDraft: (Product) -> Void
    @EnvironmentObject private var categories: PersistentStore<Category>
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var message = "Skieruj aparat na kod kreskowy lub wpisz go ręcznie."
    @State private var loading = false
    @State private var product: Product?
    @State private var cameraActive = true
    var body: some View {
        VStack(spacing: 16) {
            if cameraActive && product == nil {
                BarcodeCamera(onCode: { value in
                    guard !loading else { return }; code = value; cameraActive = false
                    Task { await lookup() }
                }, onError: { message = $0 })
                .frame(maxHeight: 320).clipShape(RoundedRectangle(cornerRadius: 16))
            }
            Text(message).font(.callout)
            TextField("Kod EAN / UPC", text: $code).keyboardType(.numberPad).textFieldStyle(.roundedBorder)
            if loading { ProgressView("Wyszukiwanie…") }
            Button("Wyszukaj produkt") { Task { await lookup() } }.disabled(loading || code.isEmpty)
            Button("Dodaj ręcznie") { product = makeProduct(name: "") }.disabled(loading)
            Button("Skanuj ponownie") { cameraActive = true; code = "" }.disabled(loading)
            Spacer()
        }
        .padding().navigationTitle("Skaner")
        .toolbar {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
            }
            .accessibilityLabel("Zamknij")
        }
        .onChange(of: product) { item in
            if let item = item { onDraft(item); dismiss() }
        }
    }
    private func makeProduct(name: String) -> Product {
        Product(name: name, category: categories.items.first ?? Category(name: "Inne", iconName: "shippingbox"), barcode: code.isEmpty ? nil : code)
    }
    @MainActor private func lookup() async {
        let clean = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard [8, 12, 13, 14].contains(clean.count), clean.allSatisfy({ $0.isASCII && $0.isNumber }) else {
            message = "Wpisz kod zawierający 8, 12, 13 lub 14 cyfr."; return
        }
        code = clean; loading = true
        defer { loading = false }
        do {
            product = try await OpenFoodFactsService().lookup(barcode: clean, categories: categories.items)
        } catch { message = "Nie udało się pobrać danych. Spróbuj ponownie lub dodaj ręcznie." }
    }
}
