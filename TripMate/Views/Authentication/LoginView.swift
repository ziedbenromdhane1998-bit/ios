import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var container: AppContainer
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var showError = false

    private var auth: AuthViewModel { container.auth }

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 22) {
                    Spacer(minLength: 20)
                    brandHeader

                    VStack(spacing: 14) {
                        InputField(title: L10n["field.email"], text: $email, icon: "envelope", keyboard: .emailAddress)
                        SecureInputField(title: L10n["field.password"], text: $password, showText: $showPassword)

                        HStack {
                            Spacer()
                            Button(L10n["auth.forgotPassword"]) {
                                Task { await auth.sendPasswordReset(email: email) }
                            }
                            .font(.tmCaption)
                            .foregroundStyle(Color.brandSecondary)
                        }
                    }
                    .tmCard()

                    PrimaryButton(title: L10n["action.login"], isLoading: auth.isBusy) {
                        Task { await auth.login(email: email, password: password) }
                    }

                    HStack {
                        Rectangle().frame(height: 1).foregroundStyle(Color.divider)
                        Text(L10n["auth.or"]).font(.tmCaption).foregroundStyle(Color.textSecondary)
                        Rectangle().frame(height: 1).foregroundStyle(Color.divider)
                    }

                    Button {
                        Task { await auth.signInWithGoogle() }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "g.circle.fill").font(.title3)
                            Text(L10n["auth.google"]).font(.tmHeadline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.surface)
                        .foregroundStyle(Color.textPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Color.divider, lineWidth: 1)
                        }
                    }
                    .disabled(auth.isBusy)

                    NavigationLink(value: AuthRoute.register) {
                        Text(L10n["auth.noAccount"])
                            .font(.tmBody)
                            .foregroundStyle(Color.brandPrimary)
                    }
                    Spacer()
                }
                .padding()
            }
        }
        .navigationBarBackButtonHidden(true)
        .alert(L10n["state.error.title"], isPresented: $showError) {
            Button("OK", role: .cancel) { auth.clearError() }
        } message: {
            Text(auth.errorMessage ?? "")
        }
        .onChange(of: auth.errorMessage) { _, newValue in showError = newValue != nil }
    }

    private var brandHeader: some View {
        VStack(spacing: 12) {
            Image(systemName: "airplane.circle.fill")
                .font(.system(size: 68))
                .foregroundStyle(Color.brandSecondary)
            Text("TripMate").font(.tmLargeTitle).foregroundStyle(Color.textPrimary)
            Text(L10n["app.tagline"]).font(.tmBody).foregroundStyle(Color.textSecondary)
        }
    }
}

struct InputField: View {
    let title: String
    @Binding var text: String
    let icon: String
    var keyboard: UIKeyboardType = .default

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(Color.brandSecondary).frame(width: 22)
            TextField(title, text: $text)
                .textInputAutocapitalization(.never)
                .keyboardType(keyboard)
                .textContentType(.emailAddress)
                .font(.tmBody)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(Color.appBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct SecureInputField: View {
    let title: String
    @Binding var text: String
    @Binding var showText: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "lock.fill").foregroundStyle(Color.brandSecondary).frame(width: 22)
            Group {
                if showText {
                    TextField(title, text: $text)
                } else {
                    SecureField(title, text: $text)
                }
            }
            .textContentType(.password)
            .font(.tmBody)
            Button { showText.toggle() } label: {
                Image(systemName: showText ? "eye.slash" : "eye")
                    .foregroundStyle(Color.textSecondary)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(Color.appBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
