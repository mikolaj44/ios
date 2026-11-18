import SwiftUI

struct EditProductView: View {
    @EnvironmentObject private var store: PersistentStore<Product>
    @EnvironmentObject private var categories: PersistentStore<Category>
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Product
    let isEdit: Bool
    let onClose: (() -> Void)?

    init(product: Product, isEdit: Bool = true, onClose: (() -> Void)? = nil) {
        _draft = State(initialValue: product); self.isEdit = isEdit; self.onClose = onClose
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                FoodGuardEditorHeader(title: isEdit ? "Edytuj produkt" : "Nowy produkt", back: close)
                    .padding(.horizontal, -14)

                HStack(spacing: 24) {
                    ProductArtwork(imageName: draft.imageName)
                        .frame(width: 68, height: 80)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(draft.name.isEmpty ? "Nowy produkt" : draft.name).font(.headline)
                        Text(draft.category.name).foregroundColor(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(18).frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 13))

                VStack(alignment: .leading, spacing: 10) {
                    sectionTitle("Podstawowe informacje")
                    VStack(spacing: 0) {
                        HStack {
                            Text("Nazwa")
                            Spacer(minLength: 16)
                            TextField("Nazwa produktu", text: $draft.name)
                                .multilineTextAlignment(.trailing).foregroundColor(.secondary)
                        }.frame(minHeight: 56)
                        Divider()
                        HStack(spacing: 12) {
                            Text("Ilość")
                            Spacer(minLength: 4)
                            Text("\(draft.quantity) szt.").foregroundColor(.secondary).lineLimit(1)
                            Stepper("Ilość", value: $draft.quantity, in: 1...999).labelsHidden().fixedSize()
                        }.frame(minHeight: 56)
                    }.padding(.horizontal, 16)
                    .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 13))
                }

                VStack(alignment: .leading, spacing: 10) {
                    sectionTitle(draft.barcode == nil ? "Termin i kategoria" : "Z kodu kreskowego")
                    VStack(spacing: 0) {
                        DatePicker("Termin ważności", selection: $draft.expirationDate, displayedComponents: .date)
                            .datePickerStyle(.compact).frame(minHeight: 56)
                        Divider()
                        NavigationLink {
                            EditCategoriesView(selectedCategory: $draft.category)
                        } label: {
                            HStack(spacing: 10) {
                                Text("Kategoria").foregroundColor(.primary)
                                Spacer(minLength: 8)
                                Text(draft.category.name).foregroundColor(.secondary).lineLimit(1).truncationMode(.tail)
                                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundColor(Color(uiColor: .tertiaryLabel))
                            }.frame(minHeight: 56).contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }.padding(.horizontal, 16)
                    .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 13))
                    if let days = categories.items.first(where: { $0.id == draft.category.id })?.shelfLifeDays,
                       let estimate = Calendar.current.date(byAdding: .day, value: days, to: draft.createdAt) {
                        Button { draft.expirationDate = estimate } label: {
                            Text("Zastosuj szacunek: \(estimate.formatted(date: .numeric, time: .omitted))")
                        }.font(.footnote)
                        Text("Szacunek z Twojego ustawienia kategorii. Sprawdź datę na opakowaniu.")
                            .font(.caption).foregroundColor(.secondary)
                    }
                }

                Button(action: save) {
                    Text(isEdit ? "Zapisz zmiany" : "Dodaj produkt")
                        .font(.system(size: 17, weight: .medium)).foregroundColor(.primary)
                        .frame(maxWidth: .infinity).frame(height: 48)
                        .background(.regularMaterial, in: Capsule())
                        .overlay(Capsule().stroke(Color.white.opacity(0.8)))
                }
                .disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.5 : 1)
                .padding(.top, 20)
            }
            .padding(.horizontal, 30).padding(.top, 18).padding(.bottom, 30)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationBarHidden(true)
        .environment(\.locale, Locale(identifier: "pl_PL"))
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title).font(.system(size: 16, weight: .semibold)).foregroundColor(.secondary).padding(.horizontal, 16)
    }
    private func save() {
        draft.name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.expirationDate = Calendar.current.startOfDay(for: draft.expirationDate)
        if isEdit {
            guard let index = store.items.firstIndex(where: { $0.id == draft.id }) else { return }
            store.items[index] = draft
        } else { store.items.append(draft) }
        close()
    }
    private func close() { if let onClose = onClose { onClose() } else { dismiss() } }
}
