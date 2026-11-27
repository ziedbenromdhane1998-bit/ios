import SwiftUI

struct RegisterView: View {
    @EnvironmentObject private var container: AppContainer
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showPassword = false
    @State private var showError = false

    private var auth: AuthViewModel { container.auth }

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 8) {
                        Image(systemName: "person.badge.plus.fill")
                            .font(.system(size: 54))
                            .foregroundStyle(Color.brandSecondary)
                        Text(L10n["register.title"]).font(.tmLargeTitle).foregroundStyle(Color.textPrimary)
                        Text(L10n["register.subtitle"]).font(.tmBody).foregroundStyle(Color.textSecondary)
                    }

                    VStack(spacing: 14) {
                        HStack(spacing: 10) {
                            Image(systemName: "person.fill").foregroundStyle(Color.brandSecondary).frame(width: 22)
                            TextField(L10n["field.fullName"], text: $name)
                                .textContentType(.name)
                                .font(.tmBody)
                        }
                        .fieldStyle()

                        InputField(title: L10n["field.email"], text: $email, icon: "envelope", keyboard: .emailAddress)
                        SecureInputField(title: L10n["field.password"], text: $password, showText: $showPassword)
                        SecureInputField(title: L10n["field.confirmPassword"], text: $confirmPassword, showText: $showPassword)

                        Text(L10n["register.passwordHint"])
                            .font(.tmCaption)
                            .foregroundStyle(Color.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .tmCard()

                    PrimaryButton(title: L10n["action.createAccount"], isLoading: auth.isBusy) {
                        Task {
                            let success = await auth.register(
                                name: name,
                                email: email,
                                password: password,
                                confirmPassword: confirmPassword
                            )
                            if success { dismiss() }
                        }
                    }

                    Button(L10n["auth.hasAccount"]) { dismiss() }
                        .font(.tmBody)
                        .foregroundStyle(Color.brandPrimary)
                }
                .padding()
            }
        }
        .navigationTitle(L10n["register.title"])
        .navigationBarTitleDisplayMode(.inline)
        .alert(L10n["state.error.title"], isPresented: $showError) {
            Button("OK", role: .cancel) { auth.clearError() }
        } message: {
            Text(auth.errorMessage ?? "")
        }
        .onChange(of: auth.errorMessage) { _, newValue in showError = newValue != nil }
    }
}

extension View {
    func fieldStyle() -> some View {
        self
            .padding(.vertical, 12)
            .padding(.horizontal, 14)
            .background(Color.appBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
