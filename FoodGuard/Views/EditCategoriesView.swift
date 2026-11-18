import SwiftUI

struct EditCategoriesView: View {
    @EnvironmentObject private var store: PersistentStore<Category>
    @Binding var selectedCategory: Category
    var body: some View {
        CategoryList(selection: $selectedCategory)
    }
}

struct CategoryList: View {
    @EnvironmentObject private var store: PersistentStore<Category>
    @Binding var selection: Category
    @State private var adding = false
    @State private var name = ""
    @State private var error = ""
    @State private var configuring: Category?
    var body: some View {
        List {
            Section("Zapisane kategorie") {
                ForEach(store.items) { category in
                    HStack {
                        Button { selection = category } label: {
                            Label(category.name, systemImage: category.iconName)
                        }.buttonStyle(.borderless)
                            Spacer()
                            if category.id == selection.id { Image(systemName: "checkmark") }
                        Button { configuring = category } label: { Image(systemName: "slider.horizontal.3").frame(width: 44, height: 44) }
                            .buttonStyle(.borderless).accessibilityLabel("Okres przechowywania: \(category.name)")
                    }
                }
            }
        }
        .navigationTitle("Kategoria")
        .toolbar { Button { adding = true } label: { Label("Dodaj własną", systemImage: "plus") } }
        .sheet(item: $configuring) { category in
            CategoryPeriodView(category: category) { updated in
                if let i = store.items.firstIndex(where: { $0.id == updated.id }) { store.items[i] = updated }
                if selection.id == updated.id { selection = updated }
            }
        }
        .sheet(isPresented: $adding) {
            NavigationView {
                Form {
                    TextField("Nazwa kategorii", text: $name)
                    if !error.isEmpty { Text(error).foregroundColor(.red) }
                }
                .navigationTitle("Własna kategoria")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Anuluj") { adding = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Dodaj") {
                            let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !store.items.contains(where: { $0.name.compare(clean, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }) else {
                                error = "Ta kategoria już istnieje."; return
                            }
                            let category = Category(name: clean, iconName: "star.fill", isCustom: true)
                            store.items.append(category); selection = category
                            name = ""; error = ""; adding = false
                        }.disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
            }.navigationViewStyle(.stack)
        }
    }
}

private struct CategoryPeriodView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var category: Category
    @State private var enabled: Bool
    @State private var days: Int
    let save: (Category) -> Void
    init(category: Category, save: @escaping (Category) -> Void) {
        _category = State(initialValue: category)
        _enabled = State(initialValue: category.shelfLifeDays != nil)
        _days = State(initialValue: category.shelfLifeDays ?? 1)
        self.save = save
    }
    var body: some View {
        NavigationView {
            Form {
                Toggle("Własny szacowany okres", isOn: $enabled)
                if enabled { Stepper("\(days) dni od dodania", value: $days, in: 1...3650) }
                Text("To Twoje ustawienie pomocnicze, nie potwierdzona trwałość żywności. Zawsze sprawdzaj datę na opakowaniu i warunki przechowywania.").font(.caption)
            }
            .navigationTitle(category.name)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Anuluj") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Zapisz") { category.shelfLifeDays = enabled ? days : nil; save(category); dismiss() } }
            }
        }.navigationViewStyle(.stack)
    }
}
