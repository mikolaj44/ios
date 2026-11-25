import SwiftUI

enum AppTab: CaseIterable, Hashable {
    case home, products, statistics

    var title: String {
        switch self {
        case .home: return "Start"
        case .products: return "Produkty"
        case .statistics: return "Statystyki"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .products: return "list.bullet"
        case .statistics: return "chart.bar"
        }
    }
}

struct AppNavigationBar: View {
    let selectedTab: AppTab
    let selectTab: (AppTab) -> Void
    let toggleMore: () -> Void
    let scan: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: 0) {
                ForEach(AppTab.allCases, id: \.self) { tab in
                    tabButton(tab.title, icon: tab.icon, selected: selectedTab == tab) { selectTab(tab) }
                }
                tabButton("Więcej", icon: "ellipsis", selected: false, action: toggleMore)
            }
            .padding(4)
            .background(.regularMaterial, in: Capsule())
            Button(action: scan) {
                Image(systemName: "camera").font(.system(size: 25))
                    .frame(width: 60, height: 56)
                    .background(.regularMaterial, in: Capsule())
            }.accessibilityLabel("Skanuj produkt")
        }
        .foregroundColor(.primary)
        .padding(.horizontal, 20).padding(.vertical, 6)
        .background(Color(uiColor: .systemBackground).opacity(0.95))
    }

    private func tabButton(_ title: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 23))
                Text(title).font(.system(size: 9, weight: .medium)).lineLimit(1)
            }
            .foregroundColor(selected ? AppTheme.green : .primary)
            .frame(maxWidth: .infinity).frame(height: 46)
            .background(selected ? Color.primary.opacity(0.06) : Color.clear, in: Capsule())
        }.buttonStyle(.plain)
    }
}
