import SwiftUI

struct InformationView: View {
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
