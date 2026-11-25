import SwiftUI

struct ProductListHeader: View {
    @EnvironmentObject private var categories: PersistentStore<Category>
    @Binding var history: Bool
    @Binding var query: String
    @Binding var categoryID: UUID?
    @Binding var sort: Int
    @Binding var searchVisible: Bool
    @FocusState private var searchFocused: Bool

    var body: some View {
        Group {
            HStack {
                Text("Moje produkty").font(.system(size: 32, weight: .bold))
                Spacer(minLength: 4)
                Button {
                    withAnimation { searchVisible.toggle() }
                    searchFocused = searchVisible
                    if !searchVisible { query = "" }
                } label: {
                    Image(systemName: "magnifyingglass").font(.system(size: 22))
                        .frame(width: 44, height: 44)
                        .background(Color.primary.opacity(0.025), in: Circle())
                }.foregroundColor(.primary).accessibilityLabel("Szukaj produktu")
            }.padding(.top, 12)
            if searchVisible {
                HStack {
                    Image(systemName: "magnifyingglass").foregroundColor(.secondary)
                    TextField("Szukaj produktu", text: $query).focused($searchFocused)
                        .submitLabel(.search).onSubmit { searchFocused = false }
                        .onAppear { searchFocused = true }
                    if !query.isEmpty { Button { query = "" } label: { Image(systemName: "xmark.circle.fill") }.accessibilityLabel("Wyczyść wyszukiwanie") }
                }.padding(12).background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
            }
            HStack(spacing: 0) {
                historyTab("Aktywne", selected: !history) { history = false }
                historyTab("Historia", selected: history) { history = true }
            }
            .padding(2).background(Color(uiColor: .systemGray6), in: Capsule())
            GeometryReader { geometry in
              HStack(spacing: 12) {
                Menu {
                    Button(history ? "Data zużycia" : "Data ważności") { sort = 0 }
                    Button("Nazwa") { sort = 1 }
                } label: { filterLabel("Sortuj: \(sort == 1 ? "Nazwa" : history ? "Data zużycia" : "Data ważności")") }
                .frame(width: (geometry.size.width - 12) * 0.58)
                Menu {
                    Button("Wszystkie kategorie") { categoryID = nil }
                    ForEach(categories.items) { category in Button(category.name) { categoryID = category.id } }
                } label: { filterLabel(categoryID.flatMap { id in categories.items.first { $0.id == id }?.name } ?? "Kategoria") }
                .frame(width: (geometry.size.width - 12) * 0.42)
              }
            }
            .frame(height: 36)
        }
    }
    private func historyTab(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 13, weight: selected ? .semibold : .regular))
                .foregroundColor(selected ? .white : .primary)
                .frame(maxWidth: .infinity).frame(height: 30)
                .background(selected ? AppTheme.green : Color.clear, in: Capsule())
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? [.isSelected] : [])
    }
    private func filterLabel(_ title: String) -> some View {
        HStack(spacing: 8) {
            Text(title).font(.system(size: 11)).lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 0)
            Image(systemName: "chevron.down").font(.system(size: 14)).fixedSize()
        }
        .foregroundColor(.primary).padding(.horizontal, 12).frame(height: 36)
        .background(Color(uiColor: .secondarySystemBackground).opacity(0.5), in: Capsule())
        .overlay(Capsule().stroke(Color.primary.opacity(0.06)))
        .contentShape(Capsule())
        .accessibilityLabel(title)
    }
}

struct HomeProductHeader: View {
    @EnvironmentObject private var store: PersistentStore<Product>
    let showAll: () -> Void

    var body: some View {
        Group {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 30)).foregroundColor(AppTheme.green)
                VStack(alignment: .leading, spacing: 2) {
                    (Text("Food").foregroundColor(.primary) + Text("Guard").foregroundColor(AppTheme.green))
                        .font(.system(size: 30, weight: .bold))
                    Text("Strażnik świeżości.").font(.system(size: 14)).foregroundColor(.secondary)
                }
                Spacer(minLength: 0)
                Button(action: showAll) {
                    Image(systemName: "bell").font(.system(size: 21))
                        .frame(width: 44, height: 44)
                        .background(Color.primary.opacity(0.025), in: Circle())
                }.foregroundColor(.primary).accessibilityLabel("Produkty według terminu ważności")
            }
            .padding(.top, 14).padding(.bottom, 2)
            summary
            HStack {
                Text("Najbliżej terminu").font(.system(size: 20, weight: .bold))
                Spacer(minLength: 4)
                Button(action: showAll) {
                    HStack(spacing: 6) { Text("Zobacz wszystkie"); Image(systemName: "chevron.right") }
                        .font(.system(size: 12)).foregroundColor(.secondary)
                }
            }.padding(.horizontal, 4)
        }
    }
    private var summary: some View {
        let soon = store.items.filter { $0.status == .active && $0.daysLeft <= 3 }.count
        return HStack(spacing: 14) {
            Image(systemName: "archivebox.fill")
                .font(.system(size: 18)).foregroundColor(.white)
                .frame(width: 34, height: 34).background(Color(red: 0.20, green: 0.65, blue: 0.19), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text("Masz \(soon) \(soon == 1 ? "produkt" : (2...4).contains(soon % 10) && !(12...14).contains(soon % 100) ? "produkty" : "produktów")")
                    .font(.system(size: 13, weight: .semibold))
                Text("do zużycia w ciągu najbliższych 3 dni.").font(.system(size: 10)).foregroundColor(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(red: 0.94, green: 0.98, blue: 0.95), in: RoundedRectangle(cornerRadius: 14))
    }
}
