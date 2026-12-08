import SwiftUI

struct SlidingProductCard: View {
    let product: Product
    let expanded: Bool
    let completionColor: Color?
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
            .overlay {
                if let color = completionColor {
                    ParticleBurst(color: color).allowsHitTesting(false)
                }
            }
            .gesture(DragGesture(minimumDistance: 25).onEnded { value in
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                if (value.translation.width < 0 && !expanded) || (value.translation.width > 0 && expanded) { toggle() }
            })
        }.frame(height: 84)
            .allowsHitTesting(completionColor == nil)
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
