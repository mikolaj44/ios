import SwiftUI

enum MoreDestination: String, Identifiable {
    case tutorial, information
    var id: String { rawValue }

    var title: String {
        switch self {
        case .tutorial: return "Jak używać?"
        case .information: return "Informacje"
        }
    }
}

struct MoreMenu: View {
    let dismiss: () -> Void
    let select: (MoreDestination) -> Void

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Color.black.opacity(0.001)
                .ignoresSafeArea()
                .onTapGesture(perform: dismiss)
            VStack(spacing: 0) {
                destinationButton(.tutorial)
                Divider()
                destinationButton(.information)
            }
            .frame(width: 230)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
            .shadow(color: .black.opacity(0.15), radius: 12, y: 4)
            .padding(.trailing, 16)
            .padding(.bottom, 60)
        }
    }

    private func destinationButton(_ destination: MoreDestination) -> some View {
        Button { select(destination) } label: {
            HStack { Text(destination.title); Spacer(); Image(systemName: "chevron.right") }
                .foregroundColor(.primary)
                .padding(.horizontal, 20)
                .frame(minHeight: 46)
                .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }
}
