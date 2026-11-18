import SwiftUI

struct EditProductView: View {
    @EnvironmentObject private var store: PersistentStore<Product>
    @EnvironmentObject private var categories: PersistentStore<Category>
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Product
    let isEdit: Bool
    init(product: Product, isEdit: Bool = true) {
        _draft = State(initialValue: product); self.isEdit = isEdit
    }
    var body: some View {
        Form {
            Section("Podstawowe informacje") {
                TextField("Nazwa produktu", text: $draft.name)
                Stepper("Ilość: \(draft.quantity) szt.", value: $draft.quantity, in: 1...999)
                DatePicker("Termin ważności", selection: $draft.expirationDate, displayedComponents: .date)
                NavigationLink { EditCategoriesView(selectedCategory: $draft.category) } label: {
                    HStack { Text("Kategoria"); Spacer(); Text(draft.category.name).foregroundColor(.secondary) }
                }
            }
            Section("Przewidywany termin — szacunek") {
                if let days = categories.items.first(where: { $0.id == draft.category.id })?.shelfLifeDays,
                   let estimate = Calendar.current.date(byAdding: .day, value: days, to: draft.createdAt) {
                    Text("\(estimate.formatted(date: .numeric, time: .omitted)) · \(days) dni od dodania")
                    Button("Zastosuj szacowaną datę") { draft.expirationDate = estimate }
                    Text("Wyliczono z Twojego ustawienia kategorii. Zweryfikuj termin na opakowaniu.").font(.caption).foregroundColor(.secondary)
                } else {
                    Text("Ustaw własny okres w ustawieniach kategorii, aby zobaczyć szacunek.").font(.caption).foregroundColor(.secondary)
                }
            }
            if let code = draft.barcode {
                Section("Z kodu kreskowego") {
                    Text(code)
                    Text("Dane produktu pochodzą z Open Food Facts. Sprawdź nazwę i kategorię. Termin ważności odczytaj z opakowania.").font(.caption).foregroundColor(.secondary)
                }
            }
            Section {
                Button(isEdit ? "Zapisz zmiany" : "Dodaj produkt", action: save)
                    .disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .navigationTitle(isEdit ? "Edytuj produkt" : "Nowy produkt")
        .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Anuluj") { dismiss() } } }
    }
    private func save() {
        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.expirationDate = Calendar.current.startOfDay(for: draft.expirationDate)
        if isEdit {
            guard let index = store.items.firstIndex(where: { $0.id == draft.id }) else { return }
            store.items[index] = draft
        } else { store.items.append(draft) }
        dismiss()
    }
}
