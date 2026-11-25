import SwiftUI
import UserNotifications

struct ReminderView: View {
    @EnvironmentObject private var products: PersistentStore<Product>
    @Environment(\.dismiss) private var dismiss
    @AppStorage("expiryReminders") private var enabled = false
    @State private var message = ""
    var body: some View {
        Form {
            Toggle("Przypomnienia o terminie", isOn: $enabled)
                .onChange(of: enabled) { value in
                    if value {
                        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
                            DispatchQueue.main.async {
                                enabled = granted
                                message = granted ? "Przypomnienia są włączone." : "Zezwól na powiadomienia FoodGuard w Ustawieniach iOS."
                                ReminderScheduler.refresh(products.items)
                            }
                        }
                    } else { ReminderScheduler.refresh(products.items) }
                }
            Text("Przypomnienia o 9:00 dzień przed terminem oraz w dniu terminu. Zaplanowanych jest maksymalnie 60 najbliższych przypomnień.")
            if !message.isEmpty { Text(message) }
            Button("Otwórz ustawienia iOS") { if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) } }
            Section("Najbliższe terminy") {
                ForEach(products.items.filter { $0.status == .active && $0.daysLeft <= 3 }.sorted { $0.expirationDate < $1.expirationDate }) { ProductRow(product: $0) }
            }
        }.navigationTitle("Powiadomienia")
        .toolbar { Button("Gotowe") { dismiss() } }
    }
}
