import SwiftUI

@MainActor
struct ApartmentView: View {
    @Environment(ApartmentViewModel.self) private var vm

    private var total: Decimal {
        vm.rentAmount + vm.electricityAmount + vm.zhkuAmount
    }

    var body: some View {
        ScreenContainer(
            title: "Квартира",
            subtitle: "Аренда, электричество и ЖКУ",
            trailing: {
                PrimaryButton("Сохранить", systemImage: "checkmark") { vm.save() }
            },
            content: {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Всего за месяц")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                    MoneyText(amount: total, size: 48, weight: .bold, color: Theme.accentStrong)
                    Text("Эта сумма входит в обязательные платежи и уменьшает «Можно потратить».")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassCard(radius: Theme.heroRadius, padding: 28, prominent: true)

                ZhkuRentView()
                ElectricityMeterView()
            }
        )
    }
}
