import Foundation
import SwiftUI
import UIKit

enum AppTheme {
    static let green = Color(red: 0.10, green: 0.51, blue: 0.24)
    static let lightGreen = Color(red: 0.92, green: 0.97, blue: 0.91)
    static let background = Color(uiColor: .systemGroupedBackground)
    static let secondary = Color(red: 0.39, green: 0.42, blue: 0.43)
}

struct FoodGuardEditorHeader: View {
    let title: String
    let back: () -> Void
    var plus: (() -> Void)? = nil
    var body: some View {
        HStack(spacing: 8) {
            Button(action: back) {
                Image(systemName: "chevron.left").font(.system(size: 21, weight: .medium))
                    .frame(width: 44, height: 44).background(.regularMaterial, in: Circle())
            }.accessibilityLabel("Wstecz")
            Text(title).font(.system(size: 32, weight: .bold)).lineLimit(1).minimumScaleFactor(0.75)
            Spacer(minLength: 0)
            if let plus = plus {
                Button(action: plus) {
                    Image(systemName: "plus").font(.system(size: 23))
                        .frame(width: 44, height: 44).background(.regularMaterial, in: Circle())
                }.accessibilityLabel("Dodaj własną kategorię")
            }
        }.foregroundColor(.primary)
    }
}

struct ProductArtwork: View {
    let imageName: String
    var body: some View {
        Group {
            if let url = URL(string: imageName), url.scheme == "https" {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image): image.resizable().scaledToFit()
                    case .failure: placeholder
                    default: ProgressView()
                    }
                }
            } else if UIImage(named: imageName) != nil { Image(imageName).resizable().scaledToFit() }
            else { placeholder }
        }.accessibilityHidden(true)
    }
    private var placeholder: some View {
        Image(systemName: "shippingbox").resizable().scaledToFit().padding(8).foregroundColor(AppTheme.green)
    }
}

struct StatisticsView: View {
    @EnvironmentObject private var store: PersistentStore<Product>
    var showReminders: () -> Void = {}
    var showCategories: () -> Void = {}
    var addProduct: () -> Void = {}
    @State private var weeks = 4
    private let green = Color(red: 0.20, green: 0.65, blue: 0.18)
    private let orange = Color(red: 1, green: 0.65, blue: 0.18)
    private var data: StatisticsSnapshot { StatisticsSnapshot(products: store.items, weeks: weeks) }
    private var panel: Color { Color(red: 0.94, green: 0.98, blue: 0.95) }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 34) {
                HStack {
                    Text("Statystyki").font(.system(size: 32, weight: .bold))
                        .contextMenu {
                            Button("Powiadomienia", action: showReminders)
                            Button("Kategorie", action: showCategories)
                            Button("Dodaj produkt", action: addProduct)
                        }
                        .accessibilityHint("Przytrzymaj, aby otworzyć ustawienia")
                    Spacer(minLength: 8)
                    Menu {
                        ForEach([4, 8, 12], id: \.self) { value in Button("\(value) tygodni") { weeks = value } }
                    } label: {
                        HStack(spacing: 3) {
                            Text(weeks == 4 ? "4 Tygodnie" : "\(weeks) Tygodni")
                            Image(systemName: "chevron.up.chevron.down").font(.system(size: 11))
                        }.font(.system(size: 17, weight: .medium)).foregroundColor(.blue)
                    }
                }.padding(.horizontal, 6).padding(.top, 18)

                HStack(spacing: 14) {
                    badge("leaf.fill")
                    VStack(alignment: .leading, spacing: 2) {
                        Text(data.improvement == nil ? "Twoje postępy" : "Dobra robota!").font(.system(size: 13, weight: .bold))
                        Text(insight).font(.system(size: 10)).foregroundColor(.secondary)
                    }
                    Spacer(minLength: 0)
                }.padding(14).background(panel, in: RoundedRectangle(cornerRadius: 14))

                HStack(spacing: 22) {
                    donut.frame(width: 146, height: 146)
                    VStack(alignment: .leading, spacing: 24) {
                        legend("Zużyte produkty", value: data.consumed, color: AppTheme.green)
                        legend("Wyrzucone produkty", value: data.discarded, color: orange)
                        legend("Aktywne produkty", value: data.active, color: Color(uiColor: .systemGray4))
                    }
                }.padding(.horizontal, 6)

                VStack(spacing: 14) {
                    HStack(spacing: 16) {
                        Text("Twoje postępy").font(.system(size: 16, weight: .bold))
                        Spacer(minLength: 0)
                        chartKey("Zużyte", color: AppTheme.green)
                        chartKey("Wyrzucone", color: orange)
                    }.padding(.horizontal, 12)
                    WeeklyStatisticsChart(buckets: data.buckets, orange: orange).frame(height: 124)
                }

                HStack(spacing: 14) {
                    badge("globe.europe.africa.fill")
                    Text("Zużyłeś \(data.consumedThisWeek) \(productWord(data.consumedThisWeek)) w tym tygodniu!").font(.system(size: 13))
                    Spacer(minLength: 0)
                }.padding(14).background(panel, in: RoundedRectangle(cornerRadius: 14))
            }.padding(.horizontal, 20).padding(.bottom, 30)
        }
        .background(Color(uiColor: .systemBackground)).navigationBarHidden(true)
    }
    private var insight: String {
        if let improvement = data.improvement { return "Dzięki Tobie wyrzucono o \(improvement)% mniej jedzenia niż wcześniej" }
        return "Oznaczaj produkty jako zużyte lub wyrzucone, aby śledzić zmiany."
    }
    private var donut: some View {
        let total = CGFloat(max(data.total, 1))
        let consumed = CGFloat(data.consumed) / total
        let discarded = CGFloat(data.discarded) / total
        return ZStack {
            Circle().stroke(Color(uiColor: .systemGray4), lineWidth: 18)
            Circle().trim(from: 0, to: consumed).stroke(green, lineWidth: 18).rotationEffect(.degrees(-90))
            Circle().trim(from: consumed, to: consumed + discarded).stroke(orange, lineWidth: 18).rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(data.total)").font(.system(size: 24, weight: .bold))
                Text("produkty\nłącznie").font(.system(size: 14)).multilineTextAlignment(.center)
            }
        }.padding(9).accessibilityElement(children: .ignore).accessibilityLabel("Łącznie \(data.total) produktów")
    }
    private func legend(_ title: String, value: Int, color: Color) -> some View {
        HStack(spacing: 9) {
            Circle().fill(color).frame(width: 13, height: 13)
            Text("\(title)\n(\(data.total == 0 ? 0 : Int(Double(value) / Double(data.total) * 100))%)")
                .font(.system(size: 11)).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Text("\(value)").font(.system(size: 12, weight: .bold))
        }
    }
    private func badge(_ icon: String) -> some View {
        Image(systemName: icon).font(.system(size: 20)).foregroundColor(.white)
            .frame(width: 34, height: 34).background(green, in: Circle())
    }
    private func chartKey(_ title: String, color: Color) -> some View {
        HStack(spacing: 5) { Circle().fill(color).frame(width: 13, height: 13); Text(title).font(.system(size: 11)) }
    }
    private func productWord(_ count: Int) -> String {
        if count == 1 { return "produkt" }
        return (2...4).contains(count % 10) && !(12...14).contains(count % 100) ? "produkty" : "produktów"
    }
}

private struct WeeklyStatisticsChart: View {
    let buckets: [StatisticsSnapshot.Week]
    let orange: Color
    private var axisStep: Int {
        let peak = buckets.map { max($0.consumed, $0.discarded) }.max() ?? 0
        return max(5, Int(ceil(Double(peak) / 3 / 5)) * 5)
    }
    var body: some View {
        GeometryReader { geometry in
            let height = max(geometry.size.height - 24, 1)
            HStack(alignment: .top, spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    ForEach(0...3, id: \.self) { index in
                        Text("\(index * axisStep)").font(.system(size: 13))
                            .position(x: 11, y: height * CGFloat(3 - index) / 3)
                    }
                }.frame(width: 22, height: height)
                VStack(spacing: 5) {
                    ZStack(alignment: .bottom) {
                        ForEach(0...3, id: \.self) { index in
                            Rectangle().fill(Color.primary.opacity(0.08)).frame(height: 1)
                                .offset(y: -height * CGFloat(index) / 3)
                        }
                        HStack(alignment: .bottom, spacing: 0) {
                            ForEach(Array(buckets.enumerated()), id: \.offset) { index, week in
                                HStack(alignment: .bottom, spacing: 5) {
                                    bar(week.consumed, color: AppTheme.green, height: height)
                                    bar(week.discarded, color: orange, height: height)
                                }
                                .frame(maxWidth: .infinity).frame(height: height, alignment: .bottom)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel("Tydzień \(index + 1): zużyte \(week.consumed), wyrzucone \(week.discarded)")
                            }
                        }
                    }.frame(height: height)
                    HStack(spacing: 0) {
                        ForEach(buckets.indices, id: \.self) { index in
                            Text(buckets.count <= 4 ? "Tydz. \(index + 1)" : "\(index + 1)")
                                .font(.system(size: buckets.count <= 4 ? 13 : 10)).lineLimit(1).frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
    }
    private func bar(_ value: Int, color: Color, height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 2).fill(color)
            .frame(maxWidth: 21).frame(height: CGFloat(value) / CGFloat(axisStep * 3) * height)
    }
}

struct BlurView: UIViewRepresentable {
    let style: UIBlurEffect.Style

    func makeUIView(context: Context) -> UIVisualEffectView {
        UIVisualEffectView(effect: UIBlurEffect(style: style))
    }

    func updateUIView(_ uiView: UIVisualEffectView, context: Context) {
        uiView.effect = UIBlurEffect(style: style)
    }
}
