import SwiftUI

struct ConfigurationRequiredView: View {
    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    Image(systemName: "gearshape.2.fill")
                        .font(.system(size: 54))
                        .foregroundStyle(Color.brandSecondary)
                        .padding(.top, 40)

                    Text(L10n["setup.title"])
                        .font(.tmLargeTitle)
                        .foregroundStyle(Color.textPrimary)
                        .multilineTextAlignment(.center)

                    Text(L10n["setup.body"])
                        .font(.tmBody)
                        .foregroundStyle(Color.textSecondary)
                        .multilineTextAlignment(.center)

                    VStack(alignment: .leading, spacing: 12) {
                        SetupStep(number: 1, text: L10n["setup.step1"])
                        SetupStep(number: 2, text: L10n["setup.step2"])
                        SetupStep(number: 3, text: L10n["setup.step3"])
                        SetupStep(number: 4, text: L10n["setup.step4"])
                    }
                    .tmCard()

                    Text(L10n["setup.note"])
                        .font(.tmCaption)
                        .foregroundStyle(Color.textSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.bottom, 30)
                }
                .padding()
            }
        }
    }
}

private struct SetupStep: View {
    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.tmCaption.bold())
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(Color.brandPrimary)
                .clipShape(Circle())
            Text(text).font(.tmBody).foregroundStyle(Color.textPrimary)
            Spacer(minLength: 0)
        }
    }
}
