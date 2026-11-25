import Foundation

struct OpenFoodFactsService {
    var session: URLSession = .shared

    func lookup(barcode: String, categories: [Category]) async throws -> Product {
        let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(barcode)?fields=product_name,product_name_pl,categories_tags,image_front_url,image_url")!
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        request.setValue("FoodGuard-iOS/1.0 (student project)", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        var product = Product(name: "", category: categories.first ?? Category(name: "Inne", iconName: "shippingbox"), barcode: barcode)
        if http.statusCode == 404 { return product }
        guard http.statusCode == 200 else { throw URLError(.badServerResponse) }

        let info = try JSONDecoder().decode(LookupResponse.self, from: data).product
        product.name = [info?.product_name_pl, info?.product_name]
            .compactMap { $0 }.first { !$0.isEmpty } ?? ""
        if let image = [info?.image_front_url, info?.image_url]
            .compactMap({ $0 }).first(where: { URL(string: $0)?.scheme == "https" }) {
            product.imageName = image
        }
        let tags = info?.categories_tags ?? []
        if let mapping = Self.categoryMapping.first(where: { key, _ in tags.contains { $0.contains(key) } }),
           let category = categories.first(where: { $0.name == mapping.1 }) {
            product.category = category
        }
        return product
    }

    private static let categoryMapping = [
        ("dairies", "Nabiał"), ("meats", "Mięso"), ("vegetables", "Warzywa"),
        ("fruits", "Owoce"), ("beverages", "Napoje"), ("breads", "Pieczywo"),
        ("frozen", "Mrożone"), ("sweets", "Słodycze")
    ]

    private struct LookupResponse: Decodable {
        let product: Info?

        struct Info: Decodable {
            let product_name: String?
            let product_name_pl: String?
            let categories_tags: [String]?
            let image_front_url: String?
            let image_url: String?
        }
    }
}
