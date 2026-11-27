import SwiftUI

extension Color {
    // Asset names use a TM prefix so Xcode's generated asset symbols (Color.tmPrimary,
    // Color.tmSurface, ...) cannot collide with these public aliases.
    static let brandPrimary = Color("TMPrimary")
    static let brandSecondary = Color("TMSecondary")
    static let brandAccent = Color("TMAccent")
    static let appBackground = Color("TMAppBackground")
    static let surface = Color("TMSurface")
    static let textPrimary = Color("TMTextPrimary")
    static let textSecondary = Color("TMTextSecondary")
    static let divider = Color("TMDivider")
    static let success = Color("TMSuccess")
    static let danger = Color("TMDanger")
}

extension Font {
    static let tmLargeTitle = Font.system(size: 32, weight: .bold, design: .rounded)
    static let tmTitle = Font.system(size: 22, weight: .semibold, design: .rounded)
    static let tmHeadline = Font.system(size: 17, weight: .semibold, design: .rounded)
    static let tmBody = Font.system(size: 15, weight: .regular, design: .rounded)
    static let tmCaption = Font.system(size: 12, weight: .medium, design: .rounded)
}

struct CardModifier: ViewModifier {
    var padding: CGFloat = 16
    var cornerRadius: CGFloat = 20

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.surface)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(Color.divider.opacity(0.6), lineWidth: 0.5)
            }
            .shadow(color: Color.brandPrimary.opacity(0.08), radius: 12, x: 0, y: 6)
    }
}

extension View {
    func tmCard(padding: CGFloat = 16, radius: CGFloat = 20) -> some View {
        modifier(CardModifier(padding: padding, cornerRadius: radius))
    }
}

struct PrimaryButton: View {
    let title: String
    var isLoading: Bool = false
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if isLoading { ProgressView().tint(.white) }
                Text(title).font(.tmHeadline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(isDisabled || isLoading ? Color.textSecondary.opacity(0.5) : Color.brandPrimary)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: Color.brandPrimary.opacity(0.22), radius: 10, x: 0, y: 5)
        }
        .disabled(isDisabled || isLoading)
        .scaleEffect(isLoading ? 0.99 : 1)
        .animation(.easeInOut(duration: 0.2), value: isLoading)
    }
}

struct SecondaryButton: View {
    let title: String
    let systemImage: String?
    let action: () -> Void

    init(title: String, systemImage: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage { Image(systemName: systemImage) }
                Text(title).font(.tmHeadline)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.brandSecondary.opacity(0.12))
            .foregroundStyle(Color.brandPrimary)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

struct SectionHeader: View {
    let title: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        HStack {
            Text(title).font(.tmTitle).foregroundStyle(Color.textPrimary)
            Spacer(minLength: 8)
            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle).font(.tmCaption).foregroundStyle(Color.brandSecondary)
                }
            }
        }
    }
}

struct LoadingStateView: View {
    var message: String? = nil

    var body: some View {
        VStack(spacing: 14) {
            ProgressView().tint(Color.brandSecondary).scaleEffect(1.2)
            if let message { Text(message).font(.tmBody).foregroundStyle(Color.textSecondary) }
        }
        .frame(maxWidth: .infinity, minHeight: 180)
    }
}

struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 42, weight: .light))
                .foregroundStyle(Color.brandSecondary)
            Text(title).font(.tmHeadline).foregroundStyle(Color.textPrimary)
            Text(message).font(.tmBody).foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle).font(.tmHeadline).foregroundStyle(Color.brandPrimary)
                        .padding(.horizontal, 20).padding(.vertical, 10)
                        .background(Color.brandPrimary.opacity(0.1))
                        .clipShape(Capsule())
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 260)
        .tmCard()
    }
}

struct ErrorStateView: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        EmptyStateView(
            systemImage: "exclamationmark.triangle",
            title: L10n["state.error.title"],
            message: message,
            actionTitle: L10n["action.retry"],
            action: retry
        )
    }
}
