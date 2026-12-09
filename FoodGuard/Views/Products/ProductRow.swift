import SwiftUI

struct ProductRow: View {
    let product: Product
    var body: some View {
        HStack(spacing: 12) {
            ProductArtwork(imageName: product.imageName)
                .frame(width: 60, height: 60).clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 4) {
                Text(product.quantity > 1 ? "\(product.name) x\(product.quantity)" : product.name)
                    .font(.system(size: 13, weight: .medium)).lineLimit(1)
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

struct ParticleBurst: View {
    let color: Color
    @State private var isEmitting = false
    private let particleCount = 18

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(0..<particleCount, id: \.self) { index in
                    let angle = Double(index) * (2 * .pi / Double(particleCount))
                    let distance = isEmitting ? 48 + Double(index % 3) * 49 : 0
                    let diameter = CGFloat((index % 2) * 3 + (index % 3) * 2 + 5)
                    let usedDiameter = isEmitting ? 0 : diameter
                    Circle()
                        .fill(index.isMultiple(of: 3) ? color : color.opacity(0.7))
                        .frame(width: usedDiameter, height: usedDiameter)
                        .position(
                            x: geometry.size.width / 2 + CGFloat(cos(angle) * distance),
                            y: geometry.size.height / 2 + CGFloat(sin(angle) * distance)
                        )
                        .opacity(isEmitting ? 0 : 1)
                }
            }
            .onAppear {
                withAnimation(.easeOut(duration: 0.55)) {
                    isEmitting = true
                }
            }
        }
    }
}
