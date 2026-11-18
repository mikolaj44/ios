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
            if UIImage(named: imageName) != nil { Image(imageName).resizable().scaledToFit() }
            else { Image(systemName: "shippingbox").resizable().scaledToFit().padding(8).foregroundColor(AppTheme.green) }
        }.accessibilityHidden(true)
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
