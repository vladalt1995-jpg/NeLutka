import SwiftUI

/// Электричество: предыдущие и текущие показания, тариф и расчёт суммы.
@MainActor
struct ElectricityMeterView: View {
    @Environment(ApartmentViewModel.self) private var vm

    var body: some View {
        @Bindable var vm = vm

        VStack(alignment: .leading, spacing: 16) {
            SectionTitle(text: "Электричество", symbol: "bolt.fill")

            ColumnsLayout(minColumnWidth: 200, spacing: 16, maxColumns: 3) {
                AmountField("Предыдущие показания", value: $vm.previousReading, unit: "кВт·ч", maxFractionDigits: 3)
                AmountField("Текущие показания", value: $vm.currentReading, unit: "кВт·ч", maxFractionDigits: 3)
                AmountField("Тариф", value: $vm.electricityTariff, unit: "₽/кВт·ч")
            }

            Divider().overlay(Theme.hairline)

            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Расход")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                    Text("\(vm.consumption.plain) кВт·ч")
                        .font(.system(size: 17, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(Theme.textPrimary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("К оплате")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                    MoneyText(amount: vm.electricityAmount, size: 28, weight: .bold, color: Theme.accentStrong, animatesChange: true)
                }
            }

            if let error = vm.readingError {
                Label("\(error). Сумма за электричество не сохранится, пока показания не исправлены.", systemImage: "exclamationmark.triangle")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.expenseText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }
}
