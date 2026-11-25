import SwiftUI
import Combine

struct ContentView: View {
    @EnvironmentObject private var products: PersistentStore<Product>
    @EnvironmentObject private var categories: PersistentStore<Category>
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab: AppTab = .home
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
    private let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    var body: some View {
        mainContent
            .navigationViewStyle(.stack).tint(AppTheme.green)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                AppNavigationBar(
                    selectedTab: tab,
                    selectTab: { selection in
                        moreMenu = false
                        newProduct = nil
                        tab = selection
                    },
                    toggleMore: { moreMenu.toggle() },
                    scan: { moreMenu = false; scanner = true }
                )
            }
            .overlay(alignment: .bottomTrailing) {
                if moreMenu {
                    MoreMenu(dismiss: { moreMenu = false }) { destination in
                        moreMenu = false
                        moreDestination = destination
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
            .onAppear {
                ReminderScheduler.refresh(products.items)
                storageAlert = products.storageError != nil || categories.storageError != nil
            }
            .onChange(of: scenePhase) { phase in
                if phase == .active { clock = Date() }
            }
            .onChange(of: products.storageError) { storageAlert = $0 != nil }
            .onChange(of: categories.storageError) { storageAlert = $0 != nil }
            .alert("Błąd przechowywania danych", isPresented: $storageAlert) {
                Button("OK", role: .cancel) {}
            } message: { Text(products.storageError ?? categories.storageError ?? "") }
    }

    @ViewBuilder
    private var mainContent: some View {
        if let draft = newProduct {
            NavigationView {
                EditProductView(product: draft, isEdit: false, onClose: { newProduct = nil })
            }
        } else {
            switch tab {
            case .home:
                NavigationView {
                    ProductListView(home: true, reset: productsReset, showAll: openProducts)
                }
            case .products:
                NavigationView {
                    ProductListView(home: false, reset: productsReset, showAll: {})
                }
            case .statistics:
                NavigationView {
                    StatisticsView(
                        showReminders: { reminders = true },
                        showCategories: { categorySettings = true },
                        addProduct: { newProduct = blankProduct() }
                    )
                }
            }
        }
    }

    private func blankProduct() -> Product {
        Product(name: "", category: categories.items.first ?? Category(name: "Inne", iconName: "shippingbox"))
    }
    private func openProducts() {
        newProduct = nil
        productsReset = UUID()
        moreMenu = false
        tab = .products
    }
}
