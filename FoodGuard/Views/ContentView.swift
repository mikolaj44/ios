import SwiftUI

private enum AppTab: Hashable {
    case home, products, scan, statistics, more
}

private enum ProductFilter: String, CaseIterable, Identifiable {
    case all = "Wszystkie"
    case history = "Historia"

    var id: Self { self }
}

struct ContentView: View {
    // use productStore.items.remove / append and it will be automatically saved to disk, loaded on startup
    @EnvironmentObject private var productStore: PersistentStore<Product>
    
    @State private var selectedTab: AppTab = .home
    @State private var scannerPresented = false

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationView {
                HomeView(showProducts: { selectedTab = .products })
            }
            .tabItem { Label("Start", systemImage: "house.fill") }
            .tag(AppTab.home)

            NavigationView {
                    ProductsView()
            }
            .tabItem { Label("Produkty", systemImage: "list.bullet.rectangle.fill") }
            .tag(AppTab.products)

            Color.clear
                .tabItem { Label("Skanuj", systemImage: "camera.viewfinder") }
                .tag(AppTab.scan)

            NavigationView {
                    StatisticsView()
            }
            .tabItem { Label("Statystyki", systemImage: "chart.bar.fill") }
            .tag(AppTab.statistics)

            NavigationView {
                    MoreView()
            }
            .tabItem { Label("Więcej", systemImage: "ellipsis") }
            .tag(AppTab.more)
        }
        .tint(AppTheme.green)
        .onChange(of: selectedTab) { tab in
            if tab == .scan {
                scannerPresented = true
            }
        }
        .sheet(isPresented: $scannerPresented, onDismiss: {
            if selectedTab == .scan { selectedTab = .home }
        }) {
            NavigationView {
                ScannerView(isPresented: $scannerPresented)
            }
        }
    }
}

private struct HomeView: View {
    @EnvironmentObject private var productStore: PersistentStore<Product>

    let showProducts: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                summaryCard
                productsSection
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 28)
        }
        .background(AppTheme.background)
        .navigationBarHidden(true)
    }

    private var header: some View {
        HStack(alignment: .top) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 30))
                    .foregroundColor(AppTheme.green)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Food") + Text("Guard").foregroundColor(AppTheme.green)
                    Text("Mniej marnowania.\nWięcej dobrego jedzenia.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondary)
                }
                .font(.title2.bold())
            }

            Spacer()
            
            Button(action: {}) {
                Label("Powiadomienia", systemImage: "bell")
            }
                .labelStyle(.iconOnly)
                .font(.title3)
                .foregroundStyle(.primary)
        }
        .padding(.top, 12)
    }

    private var summaryCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "leaf.circle.fill")
                .font(.system(size: 34))
                .foregroundStyle(AppTheme.green)

            VStack(alignment: .leading, spacing: 3) {
                Text("Masz \(productStore.items.filter { $0.daysLeft <= 3 }.count) produkty")
                    .font(.headline)
                Text("do zużycia w ciągu najbliższych 3 dni.")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondary)
            }
            Spacer()
        }
        .padding(16)
        .background(AppTheme.lightGreen, in: RoundedRectangle(cornerRadius: 16))
    }

    private var productsSection: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Najbliżej terminu")
                    .font(.title3.bold())
                Spacer()
                Button(action: showProducts)
                {
                    Label("Zobacz wszystkie", systemImage: "chevron.right")
                }
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondary)
                    .labelStyle(.titleAndIcon)
            }

            ForEach(productStore.items.prefix(4)) { product in
                NavigationLink(destination: ProductDetailView(product: product)) {
                    ProductRow(product: product)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct ProductsView: View {
    @EnvironmentObject private var productStore: PersistentStore<Product>

    @State private var filter: ProductFilter = .all
    @State private var searchText = ""

    private var visibleProducts: [Product] {
        guard !searchText.isEmpty else { return productStore.items }
        return productStore.items.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                Picker("Widok produktów", selection: $filter) {
                    ForEach(ProductFilter.allCases) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .pickerStyle(.segmented)

                HStack(spacing: 12) {
                    FilterChip(title: "Sortuj: Data ważności", systemImage: "chevron.down")
                    FilterChip(title: "Kategoria", systemImage: "chevron.down")
                }

                if filter == .history {
                    VStack(spacing: 12) {
                        Image(systemName: "clock.arrow.circlepath").font(.largeTitle).foregroundColor(.secondary)
                        Text("Brak historii").font(.headline)
                        Text("Zużyte i usunięte produkty pojawią się tutaj.").font(.subheadline).foregroundColor(.secondary)
                    }
                    .padding(.top, 80)
                } else {
                    ForEach(visibleProducts) { product in
                        NavigationLink(destination: ProductDetailView(product: product)) {
                            ProductRow(product: product)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 24)
        }
        .background(AppTheme.background)
        .navigationTitle("Moje produkty")
        .searchable(text: $searchText, prompt: "Szukaj produktu")
    }
}

private struct ProductRow: View {
    let product: Product

    var body: some View {
        HStack(spacing: 12) {
            ProductImage(product: product)
                .frame(width: 64, height: 64)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 2) {
                Text(product.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Text(product.category.name)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondary)
                Label(product.expiryText, systemImage: "clock.fill")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(product.statusColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(product.statusColor.opacity(0.1), in: Capsule())
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
        }
        .padding(10)
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.primary.opacity(0.06))
        }
    }
}

private struct ProductImage: View {
    let product: Product

    var body: some View {
        if UIImage(named: product.imageName) != nil {
            Image(product.imageName)
                .resizable()
                .scaledToFit()
                .padding(5)
        } else {
            Image(systemName: product.imageName)
                .resizable()
                .scaledToFit()
                .foregroundStyle(AppTheme.green)
                .padding(12)
        }
    }
}

private struct FilterChip: View {
    let title: LocalizedStringKey
    let systemImage: String

    var body: some View {
        HStack {
            Text(title).lineLimit(1)
            Image(systemName: systemImage)
        }
        .font(.caption.weight(.medium))
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color.primary.opacity(0.04), in: Capsule())
    }
}

private struct ProductDetailView: View {
    let product: Product

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                ProductImage(product: product)
                    .frame(height: 210)
                    .frame(maxWidth: .infinity)
                    .background(.background, in: RoundedRectangle(cornerRadius: 24))

                VStack(alignment: .leading, spacing: 14) {
                    Text(product.name).font(.title2.bold())
                    Label(product.category.name, systemImage: "tag")
                    Label(product.expiryText, systemImage: "calendar")
                        .foregroundStyle(product.statusColor)
                    Divider()
                    Text("Wskazówka")
                        .font(.headline)
                    Text("Zaplanuj wykorzystanie produktu wcześniej, aby ograniczyć marnowanie żywności.")
                        .foregroundStyle(AppTheme.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(.background, in: RoundedRectangle(cornerRadius: 20))
            }
            .padding(20)
        }
        .background(AppTheme.background)
        .navigationTitle("Szczegóły produktu")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ScannerView: View {
    @State private var scanned = false
    
    @Binding var isPresented: Bool
    
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            ZStack {
                RoundedRectangle(cornerRadius: 28)
                    .fill(Color.black)
                    .frame(height: 360)
                Image(systemName: scanned ? "checkmark.circle.fill" : "barcode.viewfinder")
                    .font(.system(size: 110, weight: .thin))
                    .foregroundStyle(scanned ? AppTheme.green : .white)
            }

            Text(scanned ? "Znaleziono produkt" : "Umieść kod kreskowy w ramce")
                .font(.title3.bold())
            // todo: get from some predefined set of products based on the QR code
            Text(scanned ? "Jogurt naturalny 400 g" : "Skanowanie rozpocznie się automatycznie")
                .foregroundStyle(AppTheme.secondary)

            if scanned {
                VStack(spacing: 12) {
                    // todo: pass the inferred product here, but as a temporary, don't push it to productsStore yet
                    NavigationLink(destination: EditProductView(product: defaultProducts[0], isEdit: false, isPresented: $isPresented)) {
                        Text("Dalej")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(AppTheme.green)

                    Button(action: {
                        dismiss()
                    }) {
                        Text("Powrot")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .buttonStyle(.bordered)
                    .tint(AppTheme.green)
                }
                        } else {
                            Button {
                                withAnimation { scanned = true }
                            } label: {
                                Text("Symuluj skanowanie")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(AppTheme.green)
                        }
            Spacer()
        }
        .padding(20)
        .navigationTitle("Skaner")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct StatisticsView: View {
    private let bars: [(String, Double, Double)] = [
        ("Tydz. 1", 0.7, 0.25), ("Tydz. 2", 0.45, 0.5),
        ("Tydz. 3", 0.85, 0.2), ("Tydz. 4", 0.65, 0.4)
    ]
    private let used = 5;
    private let thrown = 3;
    private let active = 3;
    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                insightCard
                summaryCard
                chartCard
                savingsCard
            }
            .padding(18)
        }
        .background(AppTheme.background)
        .navigationTitle("Statystyki")
    }

    private var insightCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "leaf.fill").font(.title).foregroundStyle(AppTheme.green)
            VStack(alignment: .leading) {
                Text("Dobra robota!").font(.headline)
                Text("Dzięki Tobie wyrzucono o 45% mniej jedzenia niż wcześniej.")
                    .font(.caption).foregroundStyle(AppTheme.secondary)
            }
            Spacer()
        }
        .padding(16)
        .background(AppTheme.lightGreen, in: RoundedRectangle(cornerRadius: 16))
    }

    private var summaryCard: some View {
        HStack(spacing: 24) {
            ZStack {
                Circle().stroke(Color.gray.opacity(0.3), lineWidth: 12)
                Circle().trim(from: 0, to: (Double(used+thrown)/Double(used+thrown+active))).stroke(Color.orange, style: StrokeStyle(lineWidth: 12, lineCap: .round)).rotationEffect(.degrees(-90))
                Circle().trim(from: 0, to: (Double(used)/Double(used+thrown+active))).stroke(AppTheme.green, style: StrokeStyle(lineWidth: 12, lineCap: .round)).rotationEffect(.degrees(-90))
                VStack { Text("\(used+thrown+active)").font(.title.bold()); Text("produkty\nłącznie").font(.caption2).multilineTextAlignment(.center) }
            }
            .frame(width: 120, height: 120)

            VStack(alignment: .leading, spacing: 12) {
                StatLine(color: AppTheme.green, title: "Zużyte produkty", value: String(used))
                StatLine(color: .orange, title: "Wyrzucone produkty", value: String(thrown))
                StatLine(color: .gray, title: "Aktywne produkty", value: String(active))
            }
        }
        .padding(18)
        .background(.background, in: RoundedRectangle(cornerRadius: 18))
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Twoje postępy").font(.headline)
            HStack(alignment: .bottom, spacing: 22) {
                ForEach(bars, id: \.0) { bar in
                    VStack {
                        HStack(alignment: .bottom, spacing: 4) {
                            RoundedRectangle(cornerRadius: 4).fill(AppTheme.green).frame(width: 18, height: 100 * bar.1)
                            RoundedRectangle(cornerRadius: 4).fill(Color.orange).frame(width: 18, height: 100 * bar.2)
                        }
                        Text(bar.0).font(.caption2).foregroundStyle(AppTheme.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(18)
        .background(.background, in: RoundedRectangle(cornerRadius: 18))
    }

    private var savingsCard: some View {
        Label("Zaoszczędziłeś około 12,5 kg jedzenia w tym miesiącu!", systemImage: "leaf.circle.fill")
            .font(.headline)
            .foregroundStyle(AppTheme.green)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.lightGreen, in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct StatLine: View {
    let color: Color
    let title: LocalizedStringKey
    let value: String

    var body: some View {
        HStack {
            Circle().fill(color).frame(width: 9, height: 9)
            Text(title).font(.caption)
            Spacer()
            Text(value).font(.caption.bold())
        }
    }
}

private struct MoreView: View {
    private let categories: [(String, String, Color)] = [
        ("Nabiał", "waterbottle.fill", .blue), ("Mięso", "fork.knife", .red),
        ("Warzywa", "carrot.fill", .orange), ("Owoce", "apple.logo", .red),
        ("Napoje", "cup.and.saucer.fill", .blue), ("Mrożonki", "snowflake", .cyan),
        ("Produkty suche", "laurel.leading", .orange), ("Słodycze", "birthday.cake.fill", .purple),
        ("Inne", "ellipsis", .gray)
    ]
    @State private var categoryName = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Domyślne kategorie").font(.title3.bold())
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                    ForEach(categories, id: \.0) { category in
                        VStack(spacing: 12) {
                            Image(systemName: category.1)
                                .font(.system(size: 34))
                                .foregroundStyle(category.2)
                            Text(category.0).font(.subheadline).multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, minHeight: 108)
                        .background(.background, in: RoundedRectangle(cornerRadius: 16))
                    }
                }
                Divider()
                Text("Dodaj własną kategorię").font(.title3.bold())
                HStack {
                    TextField("Nazwa kategorii", text: $categoryName)
                        .textFieldStyle(.roundedBorder)
                    Button(action: { categoryName = "" })
                    {
                        Label("Dodaj", systemImage: "plus")
                    }
                        .labelStyle(.iconOnly)
                        .buttonStyle(.borderedProminent)
                        .tint(AppTheme.green)
                        .disabled(categoryName.isEmpty)
                }
            }
            .padding(18)
        }
        .background(AppTheme.background)
        .navigationTitle("Kategorie")
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(PersistentStore<Product>(fileName: "preview_products.json", defaultItems: defaultProducts))
    }
}
