import SwiftUI
import AVFoundation
import AVKit
import UserNotifications
import Combine

private struct ScannerView: View {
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
        .toolbar { Button("Zamknij") { dismiss() } }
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
            let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(clean)?fields=product_name,product_name_pl,categories_tags")!
            var request = URLRequest(url: url); request.timeoutInterval = 15
            request.setValue("FoodGuard-iOS/1.0 (student project)", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
            if http.statusCode == 404 { message = "Nie znaleziono produktu. Uzupełnij dane ręcznie."; product = makeProduct(name: ""); return }
            guard http.statusCode == 200 else { throw URLError(.badServerResponse) }
            let result = try JSONDecoder().decode(LookupResponse.self, from: data)
            let name = [result.product?.product_name_pl, result.product?.product_name].compactMap { $0 }.first { !$0.isEmpty } ?? ""
            var found = makeProduct(name: name)
            let tags = result.product?.categories_tags ?? []
            let mapping = [("dairies", "Nabiał"), ("meats", "Mięso"), ("vegetables", "Warzywa"), ("fruits", "Owoce"), ("beverages", "Napoje"), ("breads", "Pieczywo"), ("frozen", "Mrożone"), ("sweets", "Słodycze")]
            if let mapped = mapping.first(where: { key, _ in tags.contains { $0.contains(key) } }),
               let category = categories.items.first(where: { $0.name == mapped.1 }) { found.category = category }
            product = found
        } catch { message = "Nie udało się pobrać danych. Spróbuj ponownie lub dodaj ręcznie." }
    }
    private struct LookupResponse: Decodable {
        let product: Info?
        struct Info: Decodable { let product_name: String?; let product_name_pl: String?; let categories_tags: [String]? }
    }
}

private struct BarcodeCamera: UIViewControllerRepresentable {
    let onCode: (String) -> Void
    let onError: (String) -> Void
    func makeUIViewController(context: Context) -> CameraController {
        let controller = CameraController(); controller.onCode = onCode; controller.onError = onError; return controller
    }
    func updateUIViewController(_ controller: CameraController, context: Context) {}
    static func dismantleUIViewController(_ controller: CameraController, coordinator: ()) { controller.stop() }
}

private final class CameraController: UIViewController, AVCaptureMetadataOutputObjectsDelegate {
    var onCode: (String) -> Void = { _ in }
    var onError: (String) -> Void = { _ in }
    private let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "foodguard.camera")
    private var preview: AVCaptureVideoPreviewLayer?
    private var stopped = false
    private var delivered = false
    override func viewDidLoad() {
        super.viewDidLoad(); view.backgroundColor = .black
        AVCaptureDevice.requestAccess(for: .video) { [weak self] allowed in
            guard let self = self else { return }
            if allowed { self.queue.async { self.configure() } }
            else { DispatchQueue.main.async { self.onError("Brak dostępu do aparatu. Włącz go w Ustawieniach lub wpisz kod ręcznie.") } }
        }
    }
    private func configure() {
        guard !stopped else { return }
        guard let device = AVCaptureDevice.default(for: .video), let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input) else {
            DispatchQueue.main.async { self.onError("Aparat jest niedostępny. Wpisz kod ręcznie.") }; return
        }
        session.beginConfiguration(); session.addInput(input)
        let output = AVCaptureMetadataOutput()
        guard session.canAddOutput(output) else { session.commitConfiguration(); return }
        session.addOutput(output); output.setMetadataObjectsDelegate(self, queue: .main)
        output.metadataObjectTypes = [.ean8, .ean13, .upce, .code128].filter { output.availableMetadataObjectTypes.contains($0) }
        session.commitConfiguration()
        DispatchQueue.main.async {
            let layer = AVCaptureVideoPreviewLayer(session: self.session); layer.videoGravity = .resizeAspectFill
            self.preview = layer; self.view.layer.addSublayer(layer); layer.frame = self.view.bounds
        }
        if !stopped { session.startRunning() }
    }
    override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); preview?.frame = view.bounds }
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard !delivered, let value = (metadataObjects.first as? AVMetadataMachineReadableCodeObject)?.stringValue else { return }
        delivered = true; stop(); onCode(value)
    }
    func stop() { queue.async { self.stopped = true; if self.session.isRunning { self.session.stopRunning() } } }
}

private struct ReminderView: View {
    @EnvironmentObject private var products: PersistentStore<Product>
    @Environment(\.dismiss) private var dismiss
    @AppStorage("expiryReminders") private var enabled = false
    @State private var message = ""
    var body: some View {
        Form {
            Toggle("Przypomnienia o terminie", isOn: $enabled)
                .onChange(of: enabled) { value in
                    if value {
                        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
                            DispatchQueue.main.async {
                                enabled = granted
                                message = granted ? "Przypomnienia są włączone." : "Zezwól na powiadomienia FoodGuard w Ustawieniach iOS."
                                ReminderScheduler.refresh(products.items)
                            }
                        }
                    } else { ReminderScheduler.refresh(products.items) }
                }
            Text("Przypomnienia o 9:00 dzień przed terminem oraz w dniu terminu. Zaplanowanych jest maksymalnie 60 najbliższych przypomnień.")
            if !message.isEmpty { Text(message) }
            Button("Otwórz ustawienia iOS") { if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) } }
            Section("Najbliższe terminy") {
                ForEach(products.items.filter { $0.status == .active && $0.daysLeft <= 3 }.sorted { $0.expirationDate < $1.expirationDate }) { ProductRow(product: $0) }
            }
        }.navigationTitle("Powiadomienia")
        .toolbar { Button("Gotowe") { dismiss() } }
    }
}

private enum ReminderScheduler {
    static func refresh(_ products: [Product]) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard UserDefaults.standard.bool(forKey: "expiryReminders") else { return }
        var pending: [(Date, Product, Int)] = []
        for product in products where product.status == .active {
            for offset in [-1, 0] {
                guard let day = Calendar.current.date(byAdding: .day, value: offset, to: product.expirationDate),
                      let date = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: day), date > Date() else { continue }
                pending.append((date, product, offset))
            }
        }
        for (date, product, offset) in pending.sorted(by: { $0.0 < $1.0 }).prefix(60) {
            let content = UNMutableNotificationContent(); content.title = "FoodGuard"
            content.body = "\(product.name): \(offset == 0 ? "termin ważności dzisiaj" : "termin ważności jutro")."; content.sound = .default
            let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            center.add(UNNotificationRequest(identifier: "expiry-\(product.id)-\(offset)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)))
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var products: PersistentStore<Product>
    @EnvironmentObject private var categories: PersistentStore<Category>
    @State private var tab = 0
    @State private var scanner = false
    @State private var newProduct: Product?
    @State private var reminders = false
    @State private var clock = Date()
    @State private var storageAlert = false
    @State private var productsReset = UUID()
    @State private var moreMenu = false
    @State private var moreDestination: MoreDestination?
    @State private var categorySettings = false
    @State private var selectedCategory = Category(name: "Inne", iconName: "shippingbox")
    @Environment(\.scenePhase) private var scenePhase
    private let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()
    var body: some View {
        Group {
            if let draft = newProduct {
                NavigationView {
                    EditProductView(product: draft, isEdit: false, onClose: { newProduct = nil })
                }
            } else if tab == 0 {
            NavigationView {
                ProductList(home: true, reset: productsReset, showAll: openProducts)
            }
            } else if tab == 1 {
            NavigationView {
                ProductList(home: false, reset: productsReset, showAll: {})
            }
            } else {
                NavigationView { StatisticsView()
                    .toolbar { Menu {
                        Button("Powiadomienia") { reminders = true }
                        Button("Kategorie") { categorySettings = true }
                        Button("Dodaj produkt") { newProduct = blankProduct() }
                    } label: { Label("Ustawienia", systemImage: "gearshape") } }
                }
            }
        }
        .navigationViewStyle(.stack).tint(AppTheme.green)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack(spacing: 8) {
                HStack(spacing: 0) {
                    tabButton("Start", icon: "house", index: 0)
                    tabButton("Produkty", icon: "list.bullet", index: 1)
                    tabButton("Statystyki", icon: "chart.bar", index: 2)
                    tabButton("Więcej", icon: "ellipsis", index: 3)
                }
                .padding(4)
                .background(.regularMaterial, in: Capsule())
                Button { moreMenu = false; scanner = true } label: {
                    Image(systemName: "camera").font(.system(size: 25))
                        .frame(width: 60, height: 56)
                        .background(.regularMaterial, in: Capsule())
                }.accessibilityLabel("Skanuj produkt")
            }
            .foregroundColor(.primary)
            .padding(.horizontal, 20).padding(.vertical, 6)
            .background(Color(uiColor: .systemBackground).opacity(0.95))
        }
        .overlay(alignment: .bottomTrailing) {
            if moreMenu {
                ZStack(alignment: .bottomTrailing) {
                    Color.black.opacity(0.001)
                        .ignoresSafeArea()
                        .onTapGesture { moreMenu = false }
                    VStack(spacing: 0) {
                        moreButton("Jak używać?", destination: .tutorial)
                        Divider()
                        moreButton("Informacje", destination: .information)
                    }
                    .frame(width: 230)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
                    .shadow(color: .black.opacity(0.15), radius: 12, y: 4)
                    .padding(.trailing, 16)
                    .padding(.bottom, 60)
                }
            }
        }
        .sheet(item: $moreDestination) { destination in
            NavigationView {
                Group {
                    switch destination {
                    case .tutorial: TutorialView()
                    case .information: InformationView()
                    }
                }
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Gotowe") { moreDestination = nil } } }
            }.navigationViewStyle(.stack)
        }
        .sheet(isPresented: $categorySettings) {
            NavigationView {
                CategoryList(selection: $selectedCategory)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Gotowe") { categorySettings = false } } }
            }.navigationViewStyle(.stack)
        }
        .sheet(isPresented: $scanner) {
            NavigationView { ScannerView(onDraft: { newProduct = $0 }) }.navigationViewStyle(.stack)
        }
        .sheet(isPresented: $reminders) { NavigationView { ReminderView() }.navigationViewStyle(.stack) }
        .onReceive(timer) { clock = $0 }
        .onChange(of: clock) { _ in ReminderScheduler.refresh(products.items) }
        .onChange(of: products.items) { ReminderScheduler.refresh($0) }
        .onAppear { ReminderScheduler.refresh(products.items); storageAlert = products.storageError != nil || categories.storageError != nil }
        .onChange(of: scenePhase) { phase in if phase == .active { clock = Date() } }
        .onChange(of: products.storageError) { storageAlert = $0 != nil }
        .onChange(of: categories.storageError) { storageAlert = $0 != nil }
        .alert("Błąd przechowywania danych", isPresented: $storageAlert) {
            Button("OK", role: .cancel) {}
        } message: { Text(products.storageError ?? categories.storageError ?? "") }
    }
    private func blankProduct() -> Product {
        Product(name: "", category: categories.items.first ?? Category(name: "Inne", iconName: "shippingbox"))
    }
    private func openProducts() { newProduct = nil; productsReset = UUID(); moreMenu = false; tab = 1 }
    private func tabButton(_ title: String, icon: String, index: Int) -> some View {
        Button {
            if index == 3 { moreMenu.toggle() }
            else { moreMenu = false; newProduct = nil; tab = index }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 23))
                Text(title).font(.system(size: 9, weight: .medium)).lineLimit(1)
            }
            .foregroundColor(tab == index && index != 3 ? AppTheme.green : .primary)
            .frame(maxWidth: .infinity).frame(height: 46)
            .background(tab == index ? Color.primary.opacity(0.06) : Color.clear, in: Capsule())
        }.buttonStyle(.plain)
    }
    private func moreButton(_ title: String, destination: MoreDestination) -> some View {
        Button {
            moreMenu = false
            moreDestination = destination
        } label: {
            HStack { Text(title); Spacer(); Image(systemName: "chevron.right") }
                .foregroundColor(.primary)
                .padding(.horizontal, 20)
                .frame(minHeight: 46)
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

private enum MoreDestination: String, Identifiable {
    case tutorial, information
    var id: String { rawValue }
}

private struct ProductList: View {
    @EnvironmentObject private var store: PersistentStore<Product>
    @EnvironmentObject private var categories: PersistentStore<Category>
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
    @FocusState private var searchFocused: Bool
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
            } else {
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

private struct QuantityOperation: Identifiable {
    let product: Product
    let status: ProductStatus
    var id: UUID { product.id }
}

private struct QuantityOperationView: View {
    @Environment(\.dismiss) private var dismiss
    let operation: QuantityOperation
    let confirm: (Int) -> Void
    @State private var quantity = 1
    @State private var confirming = false
    var body: some View {
        NavigationView {
            Form {
                Text(operation.product.name)
                Stepper("Ilość: \(quantity) szt.", value: $quantity, in: 1...operation.product.quantity)
                Button("Cała ilość") { quantity = operation.product.quantity }
                Button(operation.status == .consumed ? "Zużyj" : "Wyrzuć") { confirming = true }
            }
            .navigationTitle(operation.status == .consumed ? "Zużyj produkt" : "Wyrzuć produkt")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Anuluj") { dismiss() } } }
            .alert(operation.status == .consumed ? "Zużycie produktu" : "Wyrzucenie produktu", isPresented: $confirming) {
                Button(operation.status == .consumed ? "Zużyj" : "Wyrzuć", role: .destructive) { confirm(quantity); dismiss() }
                Button("Anuluj", role: .cancel) {}
            } message: { Text("Czy jesteś pewien?") }
        }.navigationViewStyle(.stack)
    }
}

private struct SlidingProductCard: View {
    let product: Product
    let expanded: Bool
    let toggle: () -> Void
    let consume: () -> Void
    let edit: () -> Void
    let discard: () -> Void
    var body: some View {
        GeometryReader { geometry in
            let actionsWidth = min(218.0, geometry.size.width * 0.66)
            ZStack(alignment: .trailing) {
                HStack(spacing: 8) {
                        action("Zużyj", icon: "fork.knife", color: AppTheme.green, perform: consume)
                        action("Edytuj", icon: "pencil", color: .blue, perform: edit)
                        action("Wyrzuć", icon: "trash", color: Color(red: 0.96, green: 0.78, blue: 0.08), perform: discard)
                }
                .padding(.horizontal, 10).frame(width: actionsWidth)
                .opacity(expanded ? 1 : 0)
                .allowsHitTesting(expanded)
                .accessibilityHidden(!expanded)

                Button(action: toggle) {
                    ProductRow(product: product)
                        .padding(.horizontal, 12)
                        .frame(width: geometry.size.width, height: 84)
                        .background(Color(uiColor: .systemBackground), in: RoundedRectangle(cornerRadius: 15))
                }
                .buttonStyle(.plain)
                .offset(x: expanded ? -actionsWidth : 0)
                .accessibilityLabel("\(product.name), \(product.expiryText). \(expanded ? "Ukryj" : "Pokaż") akcje")
            }
            .frame(width: geometry.size.width, height: 84)
            .background(Color(uiColor: .systemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 15))
            .overlay(RoundedRectangle(cornerRadius: 15).stroke(Color.primary.opacity(0.08)))
            .shadow(color: .black.opacity(0.14), radius: 1.5, y: 1)
            .gesture(DragGesture(minimumDistance: 25).onEnded { value in
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                if (value.translation.width < 0 && !expanded) || (value.translation.width > 0 && expanded) { toggle() }
            })
        }.frame(height: 84)
    }
    private func action(_ title: String, icon: String, color: Color, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            VStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 20))
                    .foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 36)
                    .background(color, in: Capsule())
                Text(title).font(.system(size: 11)).foregroundColor(.secondary).lineLimit(1).minimumScaleFactor(0.8)
            }.frame(maxWidth: .infinity).frame(minHeight: 60).contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}

private struct ProductRow: View {
    let product: Product
    var body: some View {
        HStack(spacing: 12) {
            Group {
                if UIImage(named: product.imageName) != nil { Image(product.imageName).resizable().scaledToFit() }
                else { Image(systemName: "shippingbox").resizable().scaledToFit().padding(8) }
            }.frame(width: 60, height: 60).clipShape(RoundedRectangle(cornerRadius: 10)).foregroundColor(AppTheme.green)
            VStack(alignment: .leading, spacing: 4) {
                Text(product.name).font(.system(size: 13, weight: .medium)).lineLimit(1)
                Text(product.category.name).font(.system(size: 12)).foregroundColor(.secondary).lineLimit(1)
                if product.status == .active {
                    Label(product.daysLeft <= 0 ? "Koniec terminu!" : product.expiryText, systemImage: "clock")
                        .font(.system(size: 11, weight: product.daysLeft <= 0 ? .semibold : .regular))
                        .foregroundColor(product.daysLeft <= 0 ? .white : product.statusColor)
                        .lineLimit(1).minimumScaleFactor(0.8)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(product.daysLeft <= 0 ? Color.red : product.statusColor.opacity(0.10), in: Capsule())
                }
                else {
                    Label {
                        Text("\(product.status == .consumed ? "Zużyto" : "Wyrzucono") \(product.statusChangedAt.map { Self.historyFormatter.string(from: $0) } ?? "—")")
                    } icon: { Image(systemName: product.status == .consumed ? "fork.knife" : "trash") }
                    .font(.system(size: 10))
                    .foregroundColor(product.status == .consumed ? .white : .black)
                    .lineLimit(1).minimumScaleFactor(0.8)
                    .padding(.horizontal, 7).padding(.vertical, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(product.status == .consumed ? Color(red: 0.05, green: 0.70, blue: 0.35) : Color(red: 0.93, green: 0.73, blue: 0.13), in: Capsule())
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if product.status == .active {
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(Color(uiColor: .tertiaryLabel))
            }
        }.padding(.vertical, 4)
    }
    private static let historyFormatter: DateFormatter = {
        let formatter = DateFormatter(); formatter.locale = Locale(identifier: "pl_PL")
        formatter.dateFormat = "H:mm dd.MM.yyyy"; return formatter
    }()
}

private struct LabeledContentCompat: View {
    let title: String
    let value: String
    var body: some View { HStack { Text(title); Spacer(); Text(value).foregroundColor(.secondary) } }
}

private struct InformationView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Wersja: ").bold() + Text("v\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")")
                Text("Opis: ").bold() + Text("Aplikacja mobilna na system iOS, której zadaniem jest ograniczanie marnowania żywności. Umożliwia szybkie dodawanie produktów spożywczych, kontrolowanie ich terminów ważności oraz oznaczanie produktów jako zużyte lub wyrzucone.")
                Text("Okoliczności powstania: ").bold() + Text("zajęcia „Aplikacje mobilne na platformę iOS” na PWr")
                VStack(alignment: .leading, spacing: 2) {
                    Text("Autorzy:").bold()
                    Text("Mikołaj Juszczak\nKacper Korzeniewski\nMaciej Siedlecki")
                }
                Link("Dane produktów: Open Food Facts (ODbL)", destination: URL(string: "https://world.openfoodfacts.org")!)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }.navigationTitle("Informacje")
    }
}

private struct TutorialView: View {
    // Placeholder until a FoodGuard tutorial is recorded.
    @State private var player = AVPlayer(url: URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/bipbop_4x3/bipbop_4x3_variant.m3u8")!)
    @State private var failed = false
    var body: some View {
        VStack(spacing: 16) {
            VideoPlayer(player: player)
                .frame(minHeight: 220, maxHeight: 320)
            Text("Przykładowy film — materiał instruktażowy FoodGuard pojawi się tutaj w przyszłości.")
                .font(.caption).foregroundColor(.secondary)
            if failed {
                Text("Nie udało się odtworzyć filmu. Sprawdź połączenie z internetem.")
                Button("Spróbuj ponownie") {
                    failed = false
                    player.replaceCurrentItem(with: AVPlayerItem(url: URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/bipbop_4x3/bipbop_4x3_variant.m3u8")!))
                    player.play()
                }
            }
            Spacer()
        }
        .padding().navigationTitle("Jak używać?")
        .onAppear { player.play() }
        .onDisappear { player.pause() }
        .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemFailedToPlayToEndTime)) { event in
            if let item = event.object as? AVPlayerItem, item === player.currentItem { failed = true }
        }
    }
}

private struct StatisticsView: View {
    @EnvironmentObject private var store: PersistentStore<Product>
    private func count(_ status: ProductStatus) -> Int { store.items.filter { $0.status == status }.reduce(0) { $0 + $1.quantity } }
    var body: some View {
        List {
            Section("Produkty łącznie: \(store.items.reduce(0) { $0 + $1.quantity }) szt.") {
                HStack {
                    let total = max(store.items.reduce(0) { $0 + $1.quantity }, 1)
                    ZStack {
                        Circle().stroke(Color.gray.opacity(0.25), lineWidth: 16)
                        Circle().trim(from: 0, to: CGFloat(count(.consumed) + count(.discarded)) / CGFloat(total)).stroke(Color.orange, lineWidth: 16).rotationEffect(.degrees(-90))
                        Circle().trim(from: 0, to: CGFloat(count(.consumed)) / CGFloat(total)).stroke(AppTheme.green, lineWidth: 16).rotationEffect(.degrees(-90))
                        Text("\(store.items.reduce(0) { $0 + $1.quantity })").font(.title.bold())
                    }.frame(width: 120, height: 120).padding()
                    Text("Zużyte, wyrzucone i aktywne produkty").font(.caption).foregroundColor(.secondary)
                }.accessibilityElement(children: .ignore).accessibilityLabel("Łącznie \(store.items.reduce(0) { $0 + $1.quantity }) produktów")
                ForEach(ProductStatus.allCases, id: \.self) { status in
                    let total = store.items.reduce(0) { $0 + $1.quantity }
                    LabeledContentCompat(title: status.title, value: "\(count(status)) szt. (\(total == 0 ? 0 : Int(Double(count(status)) / Double(total) * 100))%)")
                }
            }
            Section("Twoje postępy — ostatnie 4 tygodnie") {
                ForEach((0..<4).reversed(), id: \.self) { offset in
                    let end = Calendar.current.date(byAdding: .day, value: -7 * offset + 1, to: Calendar.current.startOfDay(for: Date()))!
                    let start = Calendar.current.date(byAdding: .day, value: -7, to: end)!
                    let items = store.items.filter { $0.statusChangedAt.map { $0 >= start && $0 < end } ?? false }
                    VStack(alignment: .leading) {
                        Text(start, style: .date).font(.caption)
                        ForEach([ProductStatus.consumed, .discarded], id: \.self) { status in
                            let value = items.filter { $0.status == status }.reduce(0) { $0 + $1.quantity }
                            HStack { Text(status.title); ProgressView(value: Double(value), total: Double(max(store.items.reduce(0) { $0 + $1.quantity }, 1))).tint(status == .consumed ? AppTheme.green : .orange); Text("\(value)") }
                        }
                    }
                }
            }
            Section("W tym tygodniu") {
                let start = Calendar.current.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
                let consumed = store.items.filter { $0.status == .consumed && ($0.statusChangedAt ?? .distantPast) >= start }.reduce(0) { $0 + $1.quantity }
                Text("Zużyte produkty: \(consumed) szt.").foregroundColor(AppTheme.green)
                let current = store.items.filter { $0.status == .discarded && ($0.statusChangedAt ?? .distantPast) >= start }.reduce(0) { $0 + $1.quantity }
                let previousStart = Calendar.current.date(byAdding: .day, value: -7, to: start)!
                let previous = store.items.filter { $0.status == .discarded && ($0.statusChangedAt ?? .distantPast) >= previousStart && ($0.statusChangedAt ?? .distantPast) < start }.reduce(0) { $0 + $1.quantity }
                if previous > 0 && current < previous {
                    Text("Wyrzucono o \(Int((1 - Double(current) / Double(previous)) * 100))% mniej niż w poprzednim tygodniu.")
                }
            }
        }.navigationTitle("Statystyki")
    }
}
