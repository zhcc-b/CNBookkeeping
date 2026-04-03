import SwiftUI

struct TransactionRowView: View {
    let transaction: Transaction
    let category: Category?

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial.opacity(0.5))
                    .overlay {
                        Circle()
                            .strokeBorder(Color.white.opacity(0.22), lineWidth: 0.9)
                    }
                Image(systemName: category?.icon ?? "tray")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(category.map { Color(hex: $0.colorHex) } ?? .secondary)
            }
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 4) {
                Text(category?.name ?? "Uncategorized")
                    .font(.system(size: 17, weight: .bold, design: .rounded))

                if !transaction.note.isEmpty {
                    Text(transaction.note)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Text(transaction.date.formatted(.dateTime.year().month(.abbreviated).day().hour().minute()))
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary.opacity(0.9))
                    .lineLimit(1)
            }

            Spacer(minLength: 12)

            Text(amountText)
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(amountColor)
        }
        .padding(.vertical, 4)
    }

    private var amountText: String {
        let prefix = transaction.isIncome ? "+" : "-"
        return "\(prefix)\(CurrencyFormatter.string(from: transaction.amount))"
    }

    private var amountColor: Color {
        transaction.isIncome ? .green : AppTheme.accent
    }
}
