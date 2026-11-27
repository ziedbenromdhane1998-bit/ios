// L10N_KEYS: settings.title settings.appearance settings.theme settings.theme.system settings.theme.light settings.theme.dark settings.language settings.language.en settings.language.fr settings.language.ar settings.notifications settings.notifications.enabled settings.notifications.tripReminders settings.notifications.weatherAlerts settings.passwordReset settings.reset.send settings.about settings.about.body app.name action.logout action.cancel action.ok profile.logout.confirmTitle profile.logout.confirmMessage

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var container: AppContainer
    @StateObject private var viewModel = SettingsViewModel()
    @State private var didConfigure = false
    @State private var showError = false
    @State private var showLogout = false

    var body: some View {
        Group {
            if didConfigure {
                settingsForm
            } else {
                LoadingStateView(message: L10n["state.loading"])
            }
        }
        .background(Color.appBackground)
        .navigationTitle(L10n["settings.title"])
        .navigationBarTitleDisplayMode(.inline)
        .alert(L10n["state.error.title"], isPresented: $showError) {
            Button(L10n["action.ok"], role: .cancel) {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .onChange(of: viewModel.errorMessage) { _, newValue in
            showError = newValue != nil
        }
        .confirmationDialog(
            L10n["profile.logout.confirmTitle"],
            isPresented: $showLogout
        ) {
            Button(L10n["action.logout"], role: .destructive) {
                viewModel.logout()
            }
            Button(L10n["action.cancel"], role: .cancel) {}
        } message: {
            Text(L10n["profile.logout.confirmMessage"])
        }
        .task {
            viewModel.configure(with: container)
            didConfigure = true
        }
    }

    private var settingsForm: some View {
        Form {
            Section {
                Picker(L10n["settings.theme"], selection: themeBinding) {
                    ForEach(ThemeMode.allCases) { mode in
                        Text(themeTitle(mode)).tag(mode)
                    }
                }
                Picker(L10n["settings.language"], selection: languageBinding) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(languageTitle(language)).tag(language)
                    }
                }
            } header: {
                Text(L10n["settings.appearance"])
            }

            Section {
                Toggle(L10n["settings.notifications.enabled"], isOn: notificationsBinding)
                Toggle(L10n["settings.notifications.tripReminders"], isOn: tripRemindersBinding)
                Toggle(L10n["settings.notifications.weatherAlerts"], isOn: weatherAlertsBinding)
            } header: {
                Text(L10n["settings.notifications"])
            }

            Section {
                TextField(L10n["field.email"], text: $viewModel.resetEmail)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                Button {
                    Task { await viewModel.sendPasswordReset() }
                } label: {
                    HStack(spacing: 8) {
                        if viewModel.isSendingReset { ProgressView().tint(Color.brandSecondary) }
                        Text(L10n["settings.reset.send"])
                            .font(.tmHeadline)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .disabled(viewModel.isSendingReset)
                if let info = viewModel.infoMessage {
                    Text(info)
                        .font(.tmCaption)
                        .foregroundStyle(Color.success)
                }
            } header: {
                Text(L10n["settings.passwordReset"])
            }

            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n["app.name"])
                        .font(.tmHeadline)
                        .foregroundStyle(Color.textPrimary)
                    Text(L10n["settings.about.body"])
                        .font(.tmBody)
                        .foregroundStyle(Color.textSecondary)
                }
            } header: {
                Text(L10n["settings.about"])
            }

            Section {
                Button(role: .destructive) {
                    showLogout = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                        Text(L10n["action.logout"])
                            .font(.tmHeadline)
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            Section {
                BannerAdView()
                    .frame(height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
    }

    private var themeBinding: Binding<ThemeMode> {
        Binding(
            get: { viewModel.theme },
            set: { viewModel.theme = $0 }
        )
    }

    private var languageBinding: Binding<AppLanguage> {
        Binding(
            get: { viewModel.language },
            set: { viewModel.language = $0 }
        )
    }

    private var notificationsBinding: Binding<Bool> {
        Binding(
            get: { viewModel.notificationsEnabled },
            set: { viewModel.notificationsEnabled = $0 }
        )
    }

    private var tripRemindersBinding: Binding<Bool> {
        Binding(
            get: { viewModel.tripReminders },
            set: { viewModel.tripReminders = $0 }
        )
    }

    private var weatherAlertsBinding: Binding<Bool> {
        Binding(
            get: { viewModel.weatherAlerts },
            set: { viewModel.weatherAlerts = $0 }
        )
    }

    private func themeTitle(_ mode: ThemeMode) -> String {
        switch mode {
        case .system: return L10n["settings.theme.system"]
        case .light: return L10n["settings.theme.light"]
        case .dark: return L10n["settings.theme.dark"]
        }
    }

    private func languageTitle(_ language: AppLanguage) -> String {
        switch language {
        case .en: return L10n["settings.language.en"]
        case .fr: return L10n["settings.language.fr"]
        case .ar: return L10n["settings.language.ar"]
        }
    }
}
