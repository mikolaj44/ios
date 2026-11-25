import Foundation

struct StatisticsSnapshot {
    struct Week {
        let consumed: Int
        let discarded: Int
    }
    let consumed: Int
    let discarded: Int
    let active: Int
    let buckets: [Week]
    let consumedThisWeek: Int
    let improvement: Int?
    var total: Int { consumed + discarded + active }

    init(products: [Product], weeks: Int, now: Date = Date(), calendar: Calendar = .current) {
        let weeks = max(1, weeks)
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)!.start
        let start = calendar.date(byAdding: .weekOfYear, value: -(weeks - 1), to: thisWeek)!
        let end = calendar.date(byAdding: .weekOfYear, value: 1, to: thisWeek)!
        let previousStart = calendar.date(byAdding: .weekOfYear, value: -weeks, to: start)!
        func count(_ status: ProductStatus, from: Date, to: Date) -> Int {
            products.filter {
                $0.status == status && $0.statusChangedAt.map { $0 >= from && $0 < to && $0 <= now } == true
            }.reduce(0) { $0 + $1.quantity }
        }
        consumed = count(.consumed, from: start, to: end)
        discarded = count(.discarded, from: start, to: end)
        active = products.filter { $0.status == .active }.reduce(0) { $0 + $1.quantity }
        consumedThisWeek = count(.consumed, from: thisWeek, to: end)
        let previous = count(.discarded, from: previousStart, to: start)
        improvement = previous > discarded ? Int((1 - Double(discarded) / Double(previous)) * 100) : nil
        buckets = (0..<weeks).map { offset in
            let from = calendar.date(byAdding: .weekOfYear, value: offset, to: start)!
            let to = calendar.date(byAdding: .weekOfYear, value: 1, to: from)!
            return Week(consumed: count(.consumed, from: from, to: to), discarded: count(.discarded, from: from, to: to))
        }
    }
}
