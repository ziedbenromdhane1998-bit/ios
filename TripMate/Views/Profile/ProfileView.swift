// L10N_KEYS: profile.title profile.trips profile.favorites profile.editName profile.settings profile.logout profile.logout.confirmTitle profile.logout.confirmMessage action.save action.ok action.cancel

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var container: AppContainer
    @StateObject private var viewModel = ProfileViewModel()
    @State private var showError = false
    @State private var showLogout = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                profileHeader
                statsRow
                editButton
                settingsLink
                logoutButton

                BannerAdView()
                    .frame(height: 50)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .padding()
        }
        .background(Color.appBackground)
        .navigationTitle(L10n["profile.title"])
        .sheet(isPresented: $viewModel.isEditing) {
            nameEditor
        }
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
            Button(L10n["profile.logout"], role: .destructive) {
                viewModel.logout()
            }
            Button(L10n["action.cancel"], role: .cancel) {}
        } message: {
            Text(L10n["profile.logout.confirmMessage"])
        }
        .task {
            viewModel.configure(with: container)
            await viewModel.load()
        }
    }

    private var profileHeader: some View {
        VStack(spacing: 12) {
            RemoteImageView(url: viewModel.photoURL) {
                PhotoPlaceholder(title: viewModel.name, systemImage: "person.crop.circle.fill")
            }
            .frame(width: 96, height: 96)
            .clipShape(Circle())
            .overlay {
                Circle().stroke(Color.divider, lineWidth: 1)
            }

            VStack(spacing: 4) {
                Text(viewModel.name)
                    .font(.tmTitle)
                    .foregroundStyle(Color.textPrimary)
                Text(viewModel.email)
                    .font(.tmCaption)
                    .foregroundStyle(Color.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .tmCard()
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            StatCard(value: "\(viewModel.tripCount)", label: L10n["profile.trips"])
            StatCard(value: "\(viewModel.favoriteCount)", label: L10n["profile.favorites"])
        }
    }

    private var editButton: some View {
        SecondaryButton(title: L10n["profile.editName"], systemImage: "square.and.pencil") {
            viewModel.isEditing = true
        }
    }

    private var settingsLink: some View {
        NavigationLink {
            SettingsView()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "gearshape.fill")
                    .foregroundStyle(Color.brandSecondary)
                Text(L10n["profile.settings"])
                    .font(.tmHeadline)
                    .foregroundStyle(Color.textPrimary)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.tmCaption)
                    .foregroundStyle(Color.textSecondary)
            }
            .tmCard(padding: 14, radius: 16)
        }
        .buttonStyle(.plain)
    }

    private var logoutButton: some View {
        Button(role: .destructive) {
            showLogout = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                Text(L10n["profile.logout"])
                    .font(.tmHeadline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.danger.opacity(0.12))
            .foregroundStyle(Color.danger)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private var nameEditor: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(L10n["field.fullName"], text: $viewModel.editedName)
                        .textContentType(.name)
                }
                Section {
                    PrimaryButton(title: L10n["action.save"], isLoading: viewModel.isSaving) {
                        Task { await saveName() }
                    }
                    Button(L10n["action.cancel"], role: .cancel) {
                        viewModel.isEditing = false
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle(L10n["profile.editName"])
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func saveName() async {
        _ = await viewModel.saveProfile()
    }
}

private struct StatCard: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.tmTitle)
                .foregroundStyle(Color.brandPrimary)
            Text(label)
                .font(.tmCaption)
                .foregroundStyle(Color.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .tmCard(padding: 10, radius: 16)
    }
}
