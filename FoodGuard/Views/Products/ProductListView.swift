import SwiftUI

struct ProductListView: View {
    @EnvironmentObject private var store: PersistentStore<Product>
    let home: Bool
    let reset: UUID
    let showAll: () -> Void
    @State private var history = false
    @State private var query = ""
    @State private var categoryID: UUID?
    @State private var sort = 0
    @State private var undo: Product?
    @State private var expandedID: UUID?
    @State private var editing: Product?
    @State private var quantityOperation: QuantityOperation?
    @State private var undoCreatedID: UUID?
    @State private var searchVisible = false
    @State private var confirmation: QuantityOperation?
    @State private var confirming = false
    private var visible: [Product] {
        store.items.filter {
            (home || !history ? $0.status == .active : $0.status != .active) &&
            (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)) &&
            (categoryID == nil || $0.category.id == categoryID)
        }.sorted {
            if sort == 1 { return $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            if history && !home { return ($0.statusChangedAt ?? .distantPast) > ($1.statusChangedAt ?? .distantPast) }
            return $0.expirationDate < $1.expirationDate
        }
    }
    var body: some View {
        ScrollView {
          LazyVStack(alignment: .leading, spacing: 16) {
            if home {
                HomeProductHeader(showAll: showAll)
            } else {
                ProductListHeader(history: $history, query: $query, categoryID: $categoryID,
                                  sort: $sort, searchVisible: $searchVisible)
            }
            if visible.isEmpty { Text(history ? "Brak produktów w historii" : "Brak produktów spełniających kryteria").foregroundColor(.secondary) }
                ForEach(home ? Array(visible.prefix(5)) : visible) { product in
                    if product.status != .active {
                        ProductRow(product: product)
                            .padding(.horizontal, 12).frame(height: 84)
                            .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 15))
                            .overlay(RoundedRectangle(cornerRadius: 15).stroke(Color.primary.opacity(0.08)))
                            .shadow(color: .black.opacity(0.14), radius: 1.5, y: 1)
                    } else {
                    SlidingProductCard(product: product, expanded: expandedID == product.id,
                        toggle: { withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { expandedID = expandedID == product.id ? nil : product.id } },
                        consume: { requestFinish(product, as: .consumed) },
                        edit: { editing = product },
                        discard: { requestFinish(product, as: .discarded) })
                    }
                }
            if !history, let previous = undo {
                Button("Cofnij ostatnią zmianę") {
                    if let createdID = undoCreatedID { store.items.removeAll { $0.id == createdID } }
                    if let i = store.items.firstIndex(where: { $0.id == previous.id }) { store.items[i] = previous }; undo = nil
                    undoCreatedID = nil
                }
            }
          }.padding(.horizontal, 20).padding(.bottom, 12)
        }
        .background(Color(uiColor: .systemBackground))
        .navigationBarHidden(true)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .alert(confirmation?.status == .discarded ? "Wyrzucenie produktu" : "Zużycie produktu", isPresented: $confirming) {
            if let operation = confirmation {
                Button(operation.status == .discarded ? "Wyrzuć" : "Zużyj", role: .destructive) {
                    if operation.product.quantity > 1 {
                        quantityOperation = operation
                    } else { finish(operation.product, as: operation.status) }
                    confirmation = nil
                }
            }
            Button("Anuluj", role: .cancel) { confirmation = nil }
        } message: { Text("Czy jesteś pewien?") }
        .background {
            NavigationLink(isActive: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
                if let product = editing { EditProductView(product: product) }
            } label: { EmptyView() }
            .hidden()
        }
        .sheet(item: $quantityOperation) { operation in
            QuantityOperationView(operation: operation) { quantity in
                finish(operation.product, as: operation.status, quantity: quantity)
            }
        }
        .onChange(of: reset) { _ in history = false; sort = 0; query = ""; categoryID = nil; expandedID = nil; searchVisible = false }
        .onChange(of: history) { _ in expandedID = nil }
    }
    private func requestFinish(_ product: Product, as status: ProductStatus) {
        confirmation = QuantityOperation(product: product, status: status); confirming = true
    }
    private func finish(_ product: Product, as status: ProductStatus, quantity: Int? = nil) {
        guard let i = store.items.firstIndex(where: { $0.id == product.id }) else { return }
        undo = product
        undoCreatedID = nil
        expandedID = nil
        if let quantity = quantity, quantity < product.quantity {
            let completed = Product(name: product.name, quantity: quantity, category: product.category, imageName: product.imageName, expirationDate: product.expirationDate, status: status, createdAt: product.createdAt, statusChangedAt: Date(), barcode: product.barcode)
            var items = store.items
            items[i].quantity -= quantity
            items.append(completed)
            undoCreatedID = completed.id
            store.items = items
            return
        }
        var changed = product; changed.status = status; changed.statusChangedAt = status == .active ? nil : Date()
        store.items[i] = changed
    }
}
