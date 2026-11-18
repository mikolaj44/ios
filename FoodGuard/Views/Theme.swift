import Foundation
import SwiftUI
import UIKit

enum AppTheme {
    static let green = Color(red: 0.10, green: 0.51, blue: 0.24)
    static let lightGreen = Color(red: 0.92, green: 0.97, blue: 0.91)
    static let background = Color(uiColor: .systemGroupedBackground)
    static let secondary = Color(red: 0.39, green: 0.42, blue: 0.43)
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
