import SwiftUI

struct EditCategoriesView: View {
    @EnvironmentObject private var categoryStore: PersistentStore<Category>
    
    @Environment(\.dismiss) private var dismiss

    func addCategory() {
        // todo
    }
    
    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(width: 40, height: 40)
                            .background(Color(.systemBackground))
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.black.opacity(0.08), lineWidth: 1))
                    }

                    Text("Kategoria")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Spacer()

                    Button(action: { addCategory() }) {
                        Image(systemName: "plus")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(width: 40, height: 40)
                            .background(Color(.systemBackground))
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.black.opacity(0.08), lineWidth: 1))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 36)
                .padding(.bottom, 12)

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(spacing: 12) {
                                    ForEach(categoryStore.items) { category in
                                        HStack(spacing: 12) {
                                            // todo: most icons not showing for some reason
                                            Image(systemName: category.iconName)
                                                .font(.caption.bold())
                                                .foregroundStyle(.green)
                                            
                                            Text(category.name)
                                                .font(.headline)
                                                .foregroundStyle(.primary)
                                                .lineLimit(1)
                                            
                                            Spacer()
                                            
                                            Image(systemName: "line.3.horizontal")
                                                .foregroundStyle(.secondary)
                                        }
                                        .padding()
                                        .background(Color(.systemBackground))
                                        .cornerRadius(10)
                                    }
                                }
                                .padding(.horizontal, 16)
                    }
                    
//                    VStack(alignment: .leading, spacing: 16) {
//                        ForEach(categoryStore.items) { category in
//                                CategoryRow(category: category)
//                            }
////                            .buttonStyle(.plain)
//                        }
                        
//                        HStack(spacing: 16) {
//                            Image(product.imageName)
//                                .resizable()
//                                .scaledToFit()
//                                .frame(width: 80, height: 80)
//                                .clipShape(RoundedRectangle(cornerRadius: 12))
//
//                            VStack(alignment: .leading, spacing: 4) {
//                                Text(product.name)
//                                    .font(.headline)
//                                    .fontWeight(.bold)
//
//                                Text(product.category.name)
//                                    .font(.subheadline)
//                                    .foregroundColor(.secondary)
//                            }
//
//                            Spacer()
//                        }
//                        .padding(.horizontal, 16)
//                        .padding(.vertical, 10)
//                        .background(Color(.systemBackground))
//                        .clipShape(RoundedRectangle(cornerRadius: 16))
//
//                        // Podstawowe informacje
//                        VStack(alignment: .leading, spacing: 8) {
//                            Text("Podstawowe informacje")
//                                .font(.subheadline)
//                                .fontWeight(.medium)
//                                .foregroundColor(.secondary)
//                                .padding(.horizontal, 16)
//
//                            VStack(spacing: 0) {
//                                HStack {
//                                    Text("Nazwa")
//                                        .foregroundColor(.primary)
//                                    Spacer()
//                                    TextField("Nazwa produktu", text: $productName)
//                                        .multilineTextAlignment(.trailing)
//                                        .foregroundColor(.secondary)
//                                }
//                                .frame(minHeight: 50)
//
//                                Divider()
//
//                                HStack {
//                                    Text("Ilość")
//                                        .foregroundColor(.primary)
//                                    Spacer()
//                                    Text("\(quantity) szt.")
//                                        .foregroundColor(.secondary)
//
//                                    Stepper("", value: $quantity, in: 1...99)
//                                        .labelsHidden()
//                                }
//                                .frame(minHeight: 50)
//                            }
//                            .padding(.horizontal, 16)
//                            .background(Color(.systemBackground))
//                            .clipShape(RoundedRectangle(cornerRadius: 16))
//                        }
//
//                        // Z kodu kreskowego
//                        VStack(alignment: .leading, spacing: 8) {
//                            Text("Z kodu kreskowego")
//                                .font(.subheadline)
//                                .fontWeight(.medium)
//                                .foregroundColor(.secondary)
//                                .padding(.horizontal, 16)
//
//                            VStack(spacing: 0) {
//                                HStack {
//                                    Text("Termin ważności")
//                                        .foregroundColor(.primary)
//                                    Spacer()
//
//                                    // Formatted date badge with an invisible picker on top
//                                    Text(expirationText)
//                                        .font(.subheadline)
//                                        .padding(.horizontal, 14)
//                                        .padding(.vertical, 7)
//                                        .background(Color(.systemGray6))
//                                        .clipShape(Capsule())
//                                        .overlay(
//                                            DatePicker("", selection: $expirationDate, in: Date()..., displayedComponents: .date)
//                                                .labelsHidden()
//                                                .colorMultiply(.clear)
//                                        )
//                                }
//                                .frame(minHeight: 50)
//
//                                Divider()
//
//                                HStack {
//                                    Text("Kategoria")
//                                        .foregroundColor(.primary)
//                                    Spacer()
//                                    HStack(spacing: 4) {
//                                        Text(product.category.name)
//                                            .foregroundColor(.secondary)
//                                        Image(systemName: "chevron.right")
//                                            .font(.footnote)
//                                            .foregroundColor(Color(.tertiaryLabel))
//                                    }
//                                }
//                                .frame(minHeight: 50)
//                                .contentShape(Rectangle())
//                            }
//                            .padding(.horizontal, 16)
//                            .background(Color(.systemBackground))
//                            .clipShape(RoundedRectangle(cornerRadius: 16))
//                        }
//
//                        // Glass button
//                        Button(action: {
//                            editOrAddProduct()
//                        }) {
//                            Text(isEdit ? "Zatwierdz zmiany" : "Dodaj produkt")
//                                .font(.system(size: 17, weight: .semibold))
//                                .foregroundColor(.primary)
//                                .frame(maxWidth: .infinity)
//                                .padding(.vertical, 13)
//                                .background(
//                                    ZStack {
//                                        BlurView(style: .systemUltraThinMaterial)
//                                        Color(.systemBackground).opacity(0.5)
//                                    }
//                                )
//                                .clipShape(Capsule())
//                                .overlay(
//                                    Capsule().stroke(
//                                        LinearGradient(
//                                            colors: [Color.white.opacity(0.9), Color.black.opacity(0.08)],
//                                            startPoint: .topLeading,
//                                            endPoint: .bottomTrailing
//                                        ),
//                                        lineWidth: 1
//                                    )
//                                )
//                                .shadow(color: Color.black.opacity(0.10), radius: 10, x: 0, y: 4)
//                        }
//                        .buttonStyle(PlainButtonStyle())
//                        .padding(.top, 24)
//                    }
//                    .padding(.horizontal, 24)
//                    .padding(.top, 20)
//                    .padding(.bottom, 32)
//                }
//                .onAppear {
//                    UIScrollView.appearance().backgroundColor = .clear
                }
            }
        }
        .navigationBarTitle("")
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
    }
}

    private struct CategoryRow: View {
        let category: Category

        var body: some View {
            HStack(spacing: 12) {
                Image(systemName: category.iconName)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Text(category.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
//            .padding(10)
//            .background(.background, in: RoundedRectangle(cornerRadius: 16))
//            .overlay {
//                RoundedRectangle(cornerRadius: 0)
//                    .stroke(Color.primary.opacity(0.06))
//            }
        }
    }

