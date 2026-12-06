import SwiftUI

/// Аренда и ЖКУ: ввод сумм.
@MainActor
struct ZhkuRentView: View {
    @Environment(ApartmentViewModel.self) private var vm

    var body: some View {
        @Bindable var vm = vm

        VStack(alignment: .leading, spacing: 16) {
            SectionTitle(text: "Аренда и ЖКУ", symbol: "house")

            ColumnsLayout(minColumnWidth: 220, spacing: 16, maxColumns: 2) {
                VStack(alignment: .leading, spacing: 6) {
                    AmountField("Аренда", value: $vm.rentAmount)
                    caption("Ежемесячная сумма аренды")
                }
                VStack(alignment: .leading, spacing: 6) {
                    AmountField("ЖКУ", value: $vm.zhkuAmount)
                    caption("Сумма по квитанции за месяц")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12))
            .foregroundStyle(Theme.textSecondary)
    }
}
