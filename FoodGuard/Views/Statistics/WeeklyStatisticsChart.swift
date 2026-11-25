import SwiftUI

struct WeeklyStatisticsChart: View {
    let buckets: [StatisticsSnapshot.Week]
    let orange: Color
    private var axisStep: Int {
        let peak = buckets.map { max($0.consumed, $0.discarded) }.max() ?? 0
        return max(5, Int(ceil(Double(peak) / 3 / 5)) * 5)
    }
    var body: some View {
        GeometryReader { geometry in
            let height = max(geometry.size.height - 24, 1)
            HStack(alignment: .top, spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    ForEach(0...3, id: \.self) { index in
                        Text("\(index * axisStep)").font(.system(size: 13))
                            .position(x: 11, y: height * CGFloat(3 - index) / 3)
                    }
                }.frame(width: 22, height: height)
                VStack(spacing: 5) {
                    ZStack(alignment: .bottom) {
                        ForEach(0...3, id: \.self) { index in
                            Rectangle().fill(Color.primary.opacity(0.08)).frame(height: 1)
                                .offset(y: -height * CGFloat(index) / 3)
                        }
                        HStack(alignment: .bottom, spacing: 0) {
                            ForEach(Array(buckets.enumerated()), id: \.offset) { index, week in
                                HStack(alignment: .bottom, spacing: 5) {
                                    bar(week.consumed, color: AppTheme.green, height: height)
                                    bar(week.discarded, color: orange, height: height)
                                }
                                .frame(maxWidth: .infinity).frame(height: height, alignment: .bottom)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel("Tydzień \(index + 1): zużyte \(week.consumed), wyrzucone \(week.discarded)")
                            }
                        }
                    }.frame(height: height)
                    HStack(spacing: 0) {
                        ForEach(buckets.indices, id: \.self) { index in
                            Text(buckets.count <= 4 ? "Tydz. \(index + 1)" : "\(index + 1)")
                                .font(.system(size: buckets.count <= 4 ? 13 : 10)).lineLimit(1).frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
    }
    private func bar(_ value: Int, color: Color, height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 2).fill(color)
            .frame(maxWidth: 21).frame(height: CGFloat(value) / CGFloat(axisStep * 3) * height)
    }
}
