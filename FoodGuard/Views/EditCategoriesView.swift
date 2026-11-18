import SwiftUI

struct EditCategoriesView: View {
    @Binding var selectedCategory: Category
    var body: some View { CategoryList(selection: $selectedCategory) }
}

struct CategoryList: View {
    @EnvironmentObject private var store: PersistentStore<Category>
    @Environment(\.dismiss) private var dismiss
    @Binding var selection: Category
    @State private var adding = false
    @State private var configuring: Category?

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                FoodGuardEditorHeader(title: "Kategoria", back: { dismiss() }, plus: { adding = true })
                VStack(spacing: 0) {
                    ForEach(store.items) { category in
                        HStack(spacing: 12) {
                            Button { selection = category } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: category.displayIconName)
                                        .font(.system(size: 18)).foregroundColor(AppTheme.green).frame(width: 22)
                                    Text(category.name).foregroundColor(.primary).lineLimit(1)
                                    Spacer(minLength: 4)
                                    if selection.id == category.id { Image(systemName: "checkmark").font(.system(size: 20)).foregroundColor(.primary) }
                                }.frame(minHeight: 48).contentShape(Rectangle())
                            }.buttonStyle(.plain)
                            .contextMenu { Button("Zmień przewidywany okres ważności") { configuring = category } }
                            .accessibilityHint("Przytrzymaj, aby zmienić przewidywany okres ważności")
                        }
                        if category.id != store.items.last?.id { Divider().padding(.leading, 34) }
                    }
                }
                .padding(.horizontal, 14)
                .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 12))
            }.padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 24)
        }
        .background(AppTheme.background.ignoresSafeArea()).navigationBarHidden(true)
        .sheet(isPresented: $adding) {
            CustomCategorySheet { category in store.items.append(category); selection = category }
                .modifier(CompactCategoryPresentation())
        }
        .sheet(item: $configuring) { category in
            CategoryPeriodView(category: category) { updated in
                if let i = store.items.firstIndex(where: { $0.id == updated.id }) { store.items[i] = updated }
                if selection.id == updated.id { selection = updated }
            }
        }
    }
}

private struct CustomCategorySheet: View {
    @EnvironmentObject private var store: PersistentStore<Category>
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var error = ""
    @State private var shelfLifeDays = 1
    let save: (Category) -> Void
    private var cleanName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    var body: some View {
        VStack(spacing: 22) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 21)).foregroundColor(.primary)
                        .frame(width: 44, height: 44).background(.regularMaterial, in: Circle())
                }.accessibilityLabel("Anuluj")
                Spacer()
                Text("Własna kategoria").font(.system(size: 16, weight: .semibold))
                Spacer()
                Button(action: add) {
                    Image(systemName: "checkmark").font(.system(size: 22, weight: .medium)).foregroundColor(.white)
                        .frame(width: 44, height: 44).background(Color.blue, in: Circle())
                }.disabled(cleanName.isEmpty).opacity(cleanName.isEmpty ? 0.5 : 1).accessibilityLabel("Dodaj kategorię")
            }
            TextField("Nazwa", text: $name).submitLabel(.done).onSubmit { if !cleanName.isEmpty { add() } }
                .padding(.horizontal, 16).frame(height: 56)
                .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 18))
                .padding(.horizontal, 16)
            Stepper(value: $shelfLifeDays, in: 1...3650) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Przewidywany okres ważności").font(.subheadline)
                    Text("\(shelfLifeDays) dni").font(.subheadline).foregroundColor(.secondary)
                }
            }
            .padding(16).background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 18))
            .padding(.horizontal, 16)
            if !error.isEmpty { Text(error).font(.caption).foregroundColor(.red) }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16).padding(.top, 18)
        .background(.regularMaterial)
    }
    private func add() {
        guard !cleanName.isEmpty else { return }
        guard !store.items.contains(where: { $0.name.compare(cleanName, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }) else {
            error = "Ta kategoria już istnieje."; return
        }
        save(Category(name: cleanName, iconName: "star.fill", isCustom: true, shelfLifeDays: shelfLifeDays)); dismiss()
    }
}

private struct CompactCategoryPresentation: ViewModifier {
    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content.presentationDetents([.height(320)]).presentationDragIndicator(.visible)
        } else { content }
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
