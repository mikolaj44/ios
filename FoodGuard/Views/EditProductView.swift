import SwiftUI

struct EditProductView: View {
    @EnvironmentObject private var productStore: PersistentStore<Product>
    
    let product: Product
    let isEdit: Bool
    
    @State private var productName: String
    @State private var quantity: Int
    @State private var expirationDate: Date
    @State private var productCategory: Category
    
    @Environment(\.dismiss) private var dismiss
    
    @Binding var isPresented: Bool
    
    init(product: Product, isEdit: Bool = true, isPresented: Binding<Bool>) {
        self.product = product
        self.isEdit = isEdit
        self._isPresented = isPresented
        
        _productName = State(initialValue: product.name)
        _quantity = State(initialValue: product.quantity)
        _expirationDate = State(initialValue: product.expirationDate)
        _productCategory = State(initialValue: product.category)
    }
    
    private var expirationText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pl_PL")
        formatter.dateFormat = "d MMM, yyyy"
        return formatter.string(from: expirationDate).capitalized
    }
    
    private func goBack() {
        isPresented = false

        dismiss()
    }
    
    private func editOrAddProduct() {
        if isEdit {
            // find the product by its ID and update the values
            if let index = productStore.items.firstIndex(where: { $0.id == product.id }) {
                productStore.items[index].name = productName
                productStore.items[index].quantity = quantity
                productStore.items[index].expirationDate = expirationDate
                productStore.items[index].category = productCategory
            }
        } else {
            // only increase the quantity if matching product already found (same name, category, expiration date)
            if let index = productStore.items.firstIndex(where: { item in
                item.name == productName &&
                item.category == productCategory &&
                Calendar.current.isDate(item.expirationDate, inSameDayAs: expirationDate)
            }) {
                productStore.items[index].quantity += quantity
            } else {
                // else add a new one
                let newProduct = Product(
                    name: productName,
                    quantity: quantity,
                    category: productCategory,
                    imageName: product.imageName,
                    expirationDate: expirationDate
                )
                productStore.items.append(newProduct)
            }
        }
        
        goBack()
    }

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Button(action: { goBack() }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(width: 40, height: 40)
                            .background(Color(.systemBackground))
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.black.opacity(0.08), lineWidth: 1))
                    }

                    Text(isEdit ? "Edytuj produkt" : "Nowy produkt")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.primary)

                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 36)
                .padding(.bottom, 12)

                ScrollView {
                    VStack(alignment: .leading, spacing: 32) {
                        HStack(spacing: 16) {
                            Image(product.imageName)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 80, height: 80)
                                .clipShape(RoundedRectangle(cornerRadius: 12))

                            VStack(alignment: .leading, spacing: 4) {
                                Text(product.name)
                                    .font(.headline)
                                    .fontWeight(.bold)

                                Text(product.category.name)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color(.systemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Podstawowe informacje")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 16)

                            VStack(spacing: 0) {
                                HStack {
                                    Text("Nazwa")
                                        .foregroundColor(.primary)
                                    Spacer()
                                    TextField("Nazwa produktu", text: $productName)
                                        .multilineTextAlignment(.trailing)
                                        .foregroundColor(.secondary)
                                }
                                .frame(minHeight: 50)

                                Divider()

                                HStack {
                                    Text("Ilość")
                                        .foregroundColor(.primary)
                                    Spacer()
                                    Text("\(quantity) szt.")
                                        .foregroundColor(.secondary)

                                    Stepper("", value: $quantity, in: 1...99)
                                        .labelsHidden()
                                }
                                .frame(minHeight: 50)
                            }
                            .padding(.horizontal, 16)
                            .background(Color(.systemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Z kodu kreskowego")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.secondary)
                                .padding(.horizontal, 16)

                            VStack(spacing: 0) {
                                HStack {
                                    Text("Termin ważności")
                                        .foregroundColor(.primary)
                                    Spacer()

                                    Text(expirationText)
                                        .font(.subheadline)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 7)
                                        .background(Color(.systemGray6))
                                        .clipShape(Capsule())
                                        .overlay(
                                            DatePicker("", selection: $expirationDate, in: Date()..., displayedComponents: .date)
                                                .labelsHidden()
                                                .colorMultiply(.clear)
                                        )
                                }
                                .frame(minHeight: 50)

                                Divider()

                                HStack {
                                    Text("Kategoria")
                                        .foregroundColor(.primary)
                                    Spacer()
                                    HStack(spacing: 4) {
                                        // todo: return the category from here and set it
                                        NavigationLink(destination: EditCategoriesView(selectedCategory: $productCategory)) {
                                            Text("\(productCategory.name)")
                                                .foregroundColor(.secondary)
                                        }
                                        Image(systemName: "chevron.right")
                                            .font(.footnote)
                                            .foregroundColor(Color(.tertiaryLabel))
                                        .buttonStyle(.borderedProminent)
                                        .tint(AppTheme.green)
                                    }
                                }
                                .frame(minHeight: 50)
                                .contentShape(Rectangle())
                            }
                            .padding(.horizontal, 16)
                            .background(Color(.systemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }

                        Button(action: {
                            editOrAddProduct()
                        }) {
                            Text(isEdit ? "Zatwierdz zmiany" : "Dodaj produkt")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundColor(.primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(
                                    ZStack {
                                        BlurView(style: .systemUltraThinMaterial)
                                        Color(.systemBackground).opacity(0.5)
                                    }
                                )
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule().stroke(
                                        LinearGradient(
                                            colors: [Color.white.opacity(0.9), Color.black.opacity(0.08)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 1
                                    )
                                )
                                .shadow(color: Color.black.opacity(0.10), radius: 10, x: 0, y: 4)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .padding(.top, 24)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .padding(.bottom, 32)
                }
                .onAppear {
                    UIScrollView.appearance().backgroundColor = .clear
                }
            }
        }
        .navigationBarTitle("")
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
    }
}
