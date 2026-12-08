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
    @State private var confirmationQuantity: Int? = 1
    @State private var animatingCompletionStatuses: [UUID: ProductStatus] = [:]
    private var requestedQuantity: Int? {
        confirmation?.validatedQuantity(confirmationQuantity)
    }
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
                        completionColor: animatingCompletionStatuses[product.id].map {
                            $0 == .consumed ? AppTheme.green : .red
                        },
                        toggle: { withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { expandedID = expandedID == product.id ? nil : product.id } },
                        consume: { requestFinish(product, as: .consumed) },
                        edit: { editing = product },
                        discard: { requestFinish(product, as: .discarded) })
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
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
                if #available(iOS 16.0, *), operation.product.quantity > 1 {
                    TextField("Liczba sztuk", value: $confirmationQuantity, format: .number.grouping(.never))
                        .keyboardType(.numberPad)
                }
                Button(operation.status == .discarded ? "Wyrzuć" : "Zużyj", role: .destructive) {
                    if #available(iOS 16.0, *) {
                        guard let quantity = requestedQuantity else { return }
                        finish(operation.product, as: operation.status, quantity: quantity)
                    } else if operation.product.quantity > 1 {
                        quantityOperation = operation
                    } else { finish(operation.product, as: operation.status) }
                    confirmation = nil
                }
                .disabled(requestedQuantity == nil)
            }
            Button("Anuluj", role: .cancel) { confirmation = nil }
        } message: {
            if let operation = confirmation {
                if #available(iOS 16.0, *), operation.product.quantity > 1 {
                    Text("\(operation.product.name)\nWpisz liczbę sztuk od 1 do \(operation.product.quantity).")
                } else {
                    Text("\(operation.product.name)\nCzy jesteś pewien?")
                }
            }
        }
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
        confirmationQuantity = 1
        confirmation = QuantityOperation(product: product, status: status)
        confirming = true
    }
    @MainActor
    private func finish(_ product: Product, as status: ProductStatus, quantity: Int? = nil) {
        guard let i = store.items.firstIndex(where: { $0.id == product.id }),
              store.items[i].status == .active,
              (quantity ?? product.quantity) >= 1,
              (quantity ?? product.quantity) <= store.items[i].quantity else { return }
        if status != .active, (quantity ?? product.quantity) == store.items[i].quantity {
            guard animatingCompletionStatuses[product.id] == nil else { return }
            animatingCompletionStatuses[product.id] = status
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.86)) {
                    self.applyFinish(product, as: status, quantity: quantity)
                    self.animatingCompletionStatuses.removeValue(forKey: product.id)
                }
            }
            return
        }
        applyFinish(product, as: status, quantity: quantity)
    }

    @MainActor
    private func applyFinish(_ product: Product, as status: ProductStatus, quantity: Int?) {
        guard let i = store.items.firstIndex(where: { $0.id == product.id }),
              store.items[i].status == .active,
              (quantity ?? product.quantity) >= 1,
              (quantity ?? product.quantity) <= store.items[i].quantity else { return }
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
        } else {
            var changed = product
            changed.status = status
            changed.statusChangedAt = status == .active ? nil : Date()
            store.items[i] = changed
        }

        if store.storageError == nil {
            ProductSoundPlayer.shared.play(for: status)
        }
    }
}
