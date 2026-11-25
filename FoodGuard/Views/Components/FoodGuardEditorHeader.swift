import SwiftUI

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
