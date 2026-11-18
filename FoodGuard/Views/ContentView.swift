import SwiftUI
import AVFoundation
import AVKit
import UserNotifications
import Combine

private struct ScannerView: View {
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
        .sheet(item: $product, onDismiss: { dismiss() }) { item in
            NavigationView { EditProductView(product: item, isEdit: false) }.navigationViewStyle(.stack)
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
    @State private var previousTab = 0
    @State private var moreMenu = false
    @State private var moreDestination: MoreDestination?
    @State private var categorySettings = false
    @State private var selectedCategory = Category(name: "Inne", iconName: "shippingbox")
    @Environment(\.scenePhase) private var scenePhase
    private let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()
    var body: some View {
        TabView(selection: $tab) {
            NavigationView {
                ProductList(home: true, showAll: { tab = 1 })
                    .toolbar {
                        ToolbarItem(placement: .navigationBarLeading) {
                            Menu {
                                Button("Powiadomienia") { reminders = true }
                                Button("Kategorie") { categorySettings = true }
                            } label: { Label("Ustawienia", systemImage: "gearshape") }
                        }
                        ToolbarItemGroup(placement: .navigationBarTrailing) {
                            Button { scanner = true } label: { Label("Skanuj", systemImage: "barcode.viewfinder") }
                            Button { newProduct = blankProduct() } label: { Label("Dodaj", systemImage: "plus") }
                        }
                    }
            }.tabItem { Label("Start", systemImage: "house") }.tag(0)
            NavigationView {
                ProductList(home: false, showAll: {})
                    .toolbar { ToolbarItemGroup(placement: .navigationBarTrailing) {
                        Button { scanner = true } label: { Label("Skanuj", systemImage: "barcode.viewfinder") }
                        Button { newProduct = blankProduct() } label: { Label("Dodaj", systemImage: "plus") }
                    } }
            }.tabItem { Label("Produkty", systemImage: "list.bullet") }.tag(1)
            NavigationView { StatisticsView() }.tabItem { Label("Statystyki", systemImage: "chart.bar") }.tag(2)
            Color.clear.tabItem { Label("Więcej", systemImage: "ellipsis") }.tag(3)
        }
        .navigationViewStyle(.stack).tint(AppTheme.green)
        .onChange(of: tab) { selection in
            if selection == 3 {
                tab = previousTab
                moreMenu.toggle()
            } else {
                previousTab = selection
            }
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
        .sheet(item: $newProduct) { product in NavigationView { EditProductView(product: product, isEdit: false) }.navigationViewStyle(.stack) }
        .sheet(isPresented: $scanner) { NavigationView { ScannerView() }.navigationViewStyle(.stack) }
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
    let showAll: () -> Void
    @State private var history = false
    @State private var query = ""
    @State private var categoryID: UUID?
    @State private var sort = 0
    @State private var undo: Product?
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
        List {
            if home {
                Section {
                    let soon = store.items.filter { $0.status == .active && (0...3).contains($0.daysLeft) }.count
                    Label("Do zużycia w ciągu 3 dni: \(soon)", systemImage: "leaf.fill").foregroundColor(AppTheme.green)
                    let expired = store.items.filter { $0.status == .active && $0.daysLeft < 0 }.count
                    if expired > 0 { Text("Po terminie: \(expired)").foregroundColor(.red) }
                    Button("Zobacz wszystkie", action: showAll)
                }
            } else {
                Picker("Produkty", selection: $history) { Text("Aktywne").tag(false); Text("Historia").tag(true) }.pickerStyle(.segmented)
                HStack {
                    Picker("Sortuj", selection: $sort) {
                        Text(history ? "Data zakończenia" : "Data ważności").tag(0)
                        Text("Nazwa").tag(1)
                    }
                    Menu {
                        Button("Wszystkie kategorie") { categoryID = nil }
                        ForEach(categories.items) { category in Button(category.name) { categoryID = category.id } }
                    } label: { Label(categoryID.flatMap { id in categories.items.first { $0.id == id }?.name } ?? "Kategoria", systemImage: "line.3.horizontal.decrease.circle") }
                }
            }
            if visible.isEmpty { Text(history ? "Brak produktów w historii" : "Brak produktów spełniających kryteria").foregroundColor(.secondary) }
            Section(home ? "Najbliżej terminu" : "Produkty") {
                ForEach(home ? Array(visible.prefix(5)) : visible) { product in
                    NavigationLink { ProductDetailView(id: product.id) } label: { ProductRow(product: product) }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            if product.status == .active {
                                Button("Wyrzuć") { finish(product, as: .discarded) }.tint(.red)
                                Button("Zużyj") { finish(product, as: .consumed) }.tint(AppTheme.green)
                            } else { Button("Przywróć") { finish(product, as: .active) }.tint(.blue) }
                        }
                }
            }
            if let previous = undo {
                Button("Cofnij ostatnią zmianę") {
                    if let i = store.items.firstIndex(where: { $0.id == previous.id }) { store.items[i] = previous }; undo = nil
                }
            }
        }
        .navigationTitle(home ? "FoodGuard" : "Moje produkty")
        .searchable(text: $query, prompt: "Szukaj produktu")
    }
    private func finish(_ product: Product, as status: ProductStatus) {
        guard let i = store.items.firstIndex(where: { $0.id == product.id }) else { return }
        undo = product
        var changed = product; changed.status = status; changed.statusChangedAt = status == .active ? nil : Date()
        store.items[i] = changed
    }
}

private struct ProductRow: View {
    let product: Product
    var body: some View {
        HStack(spacing: 12) {
            Group {
                if UIImage(named: product.imageName) != nil { Image(product.imageName).resizable().scaledToFit() }
                else { Image(systemName: "shippingbox").resizable().scaledToFit().padding(8) }
            }.frame(width: 48, height: 48).foregroundColor(AppTheme.green)
            VStack(alignment: .leading, spacing: 4) {
                Text(product.name).font(.headline)
                Text("\(product.category.name) · \(product.quantity) szt.").font(.subheadline).foregroundColor(.secondary)
                if product.status == .active { Text(product.expiryText).font(.caption).foregroundColor(product.statusColor) }
                else {
                    Text(product.status.title).font(.caption)
                    if let date = product.statusChangedAt { Text(date, style: .date).font(.caption).foregroundColor(.secondary) }
                }
            }
        }.padding(.vertical, 4)
    }
}

private struct ProductDetailView: View {
    @EnvironmentObject private var store: PersistentStore<Product>
    let id: UUID
    @State private var editing = false
    @State private var amount = 1
    var body: some View {
        Group {
            if let product = store.items.first(where: { $0.id == id }) {
                List {
                    ProductRow(product: product)
                    LabeledContentCompat(title: "Termin ważności", value: product.expirationDate.formatted(date: .numeric, time: .omitted))
                    if let code = product.barcode { LabeledContentCompat(title: "Kod kreskowy", value: code) }
                    if product.status == .active {
                        Stepper("Oznacz ilość: \(min(amount, product.quantity)) szt.", value: $amount, in: 1...max(product.quantity, 1))
                        Button("Zużyj") { update(.consumed) }
                        Button("Wyrzuć", role: .destructive) { update(.discarded) }
                    } else { Button("Przywróć do aktywnych") { update(.active) } }
                }
                .toolbar { Button("Edytuj") { editing = true } }
                .sheet(isPresented: $editing) { NavigationView { EditProductView(product: product) }.navigationViewStyle(.stack) }
            } else { Text("Produkt nie istnieje") }
        }.navigationTitle("Informacje o produkcie")
    }
    private func update(_ status: ProductStatus) {
        guard let i = store.items.firstIndex(where: { $0.id == id }) else { return }
        var product = store.items[i]
        let changedQuantity = min(amount, product.quantity)
        if product.status == .active && status != .active && changedQuantity < product.quantity {
            var items = store.items
            items[i].quantity -= changedQuantity
            items.append(Product(name: product.name, quantity: changedQuantity, category: product.category, imageName: product.imageName, expirationDate: product.expirationDate, status: status, createdAt: product.createdAt, statusChangedAt: Date(), barcode: product.barcode))
            store.items = items
        } else {
            product.status = status; product.statusChangedAt = status == .active ? nil : Date(); store.items[i] = product
        }
        amount = 1
    }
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
