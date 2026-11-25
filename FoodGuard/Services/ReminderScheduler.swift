import Foundation
import UserNotifications

enum ReminderScheduler {
    static func refresh(_ products: [Product]) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard UserDefaults.standard.bool(forKey: "expiryReminders") else { return }
        var pending: [(Date, Product, Int)] = []
        for product in products where product.status == .active {
            for offset in [-1, 0] {
                guard let day = Calendar.current.date(byAdding: .day, value: offset, to: product.expirationDate),
                      let date = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: day), date > Date() else { continue }
                pending.append((date, product, offset))
            }
        }
        for (date, product, offset) in pending.sorted(by: { $0.0 < $1.0 }).prefix(60) {
            let content = UNMutableNotificationContent(); content.title = "FoodGuard"
            content.body = "\(product.name): \(offset == 0 ? "termin ważności dzisiaj" : "termin ważności jutro")."; content.sound = .default
            let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            center.add(UNNotificationRequest(identifier: "expiry-\(product.id)-\(offset)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)))
        }
    }
}
