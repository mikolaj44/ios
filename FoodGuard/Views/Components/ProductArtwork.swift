import SwiftUI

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
