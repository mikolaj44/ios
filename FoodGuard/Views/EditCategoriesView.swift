import SwiftUI

struct EditCategoriesView: View {
    @EnvironmentObject private var categoryStore: PersistentStore<Category>
    
    @Environment(\.dismiss) private var dismiss

    @State private var showingSheet = false
   
    @Binding var selectedCategory: Category
    
    func addCategory(name: String) {
        if let _ = categoryStore.items.firstIndex(where: { $0.name == name }) {
            return;
        }
        
        categoryStore.items.append(Category(name: name, iconName: "star.fill"))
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

                    Button(action: { showingSheet = true }) {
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
                                            // some icons not showing on Big Sur
                                            Image(systemName: category.iconName)
                                                .font(.caption.bold())
                                                .foregroundStyle(.green)
                                            
                                            Text(category.name)
                                                .font(.headline)
                                                .foregroundStyle(.primary)
                                                .lineLimit(1)
                                            
                                            Spacer()
                                            
                                            if selectedCategory.id == category.id {
                                                Image(systemName: "checkmark")
                                                    .font(.system(size: 14, weight: .bold))
                                                    .foregroundColor(.green)
                                            }
                                        }
                                        .padding()
                                        .background(Color(.systemBackground))
                                        .cornerRadius(10)
                                        .contentShape(Rectangle())
                                        .onTapGesture {
                                            selectedCategory = category
                                        }
                                    }
                                }
                                .padding(.horizontal, 16)
                    }
                    
                }
                
                if showingSheet {
                        Color.black.opacity(0.3)
                            .ignoresSafeArea()
                            .onTapGesture {
                                showingSheet = false
                            }
                            .transition(.opacity)

                        VStack {
                            Spacer()
                            CustomCategorySheet(isPresented: $showingSheet) { newName in
                                addCategory(name: newName)
                            }
                        }
                        .ignoresSafeArea(.container, edges: .bottom)
                        .transition(.move(edge: .bottom))
                    }
            }
        }
        .navigationBarTitle("")
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
    }
}

private struct CustomCategorySheet: View {
    @Binding var isPresented: Bool
    var onSave: (String) -> Void
    
    @State private var categoryName = ""
    
    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Button() {
                    isPresented = false
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 40, height: 40)
                        .background(Color.white)
                        .clipShape(Circle())
                        .shadow(color: .black.opacity(0.08), radius: 4, x: 0, y: 2)
                }
                
                Spacer()
                
                Text("Wlasna kategoria")
                    .font(.headline)
                
                Spacer()
                
                Button() {
                    guard !categoryName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                    onSave(categoryName)
                    isPresented = false
                }
                label: {
                    Image(systemName: "checkmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(Color.blue)
                        .clipShape(Circle())
                        .shadow(color: .blue.opacity(0.25), radius: 4, x: 0, y: 2)
                }
                .disabled(categoryName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            
            TextField("Nazwa kategorii", text: $categoryName)
                .padding(12)
                .background(Color(.secondarySystemBackground))
                .cornerRadius(10)
            
            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(height: UIScreen.main.bounds.height * 0.22)
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.15), radius: 12, x: 0, y: -4)
    }
}
