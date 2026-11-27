import SwiftUI

struct OnboardingView: View {
    let onComplete: () -> Void
    @StateObject private var viewModel = OnboardingViewModel()

    var body: some View {
        ZStack {
            Color.appBackground.ignoresSafeArea()

            TabView(selection: $viewModel.page) {
                ForEach(Array(viewModel.pages.enumerated()), id: \.element.id) { index, page in
                    OnboardingPageView(
                        page: page,
                        pageIndex: index,
                        totalPages: viewModel.pages.count,
                        selection: $viewModel.page,
                        finish: onComplete
                    )
                    .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.easeInOut(duration: 0.35), value: viewModel.page)

            VStack {
                HStack {
                    Spacer()
                    Button(L10n["action.skip"]) { onComplete() }
                        .font(.tmCaption)
                        .foregroundStyle(Color.textSecondary)
                        .padding(.trailing, 20)
                        .padding(.top, 8)
                }
                Spacer()
                HStack(spacing: 8) {
                    ForEach(viewModel.pages.indices, id: \.self) { index in
                        Capsule()
                            .fill(index == viewModel.page ? Color.brandSecondary : Color.divider)
                            .frame(width: index == viewModel.page ? 22 : 7, height: 7)
                            .animation(.spring(response: 0.3), value: viewModel.page)
                    }
                }
                .padding(.bottom, 18)
            }
        }
    }
}

private struct OnboardingPageView: View {
    let page: OnboardingPage
    let pageIndex: Int
    let totalPages: Int
    @Binding var selection: Int
    let finish: () -> Void

    @State private var appeared = false

    var body: some View {
        VStack(spacing: 24) {
            RemoteImageView(url: URL(string: page.imageURL)) {
                PhotoPlaceholder(title: L10n["app.tagline"], systemImage: page.symbol)
            }
            .frame(height: UIScreen.main.bounds.height * 0.42)
            .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
            .shadow(color: Color.brandPrimary.opacity(0.16), radius: 20, x: 0, y: 10)
            .padding(.horizontal, 20)
            .scaleEffect(appeared ? 1 : 0.94)
            .opacity(appeared ? 1 : 0)

            VStack(spacing: 10) {
                Text(L10n[page.titleKey])
                    .font(.tmLargeTitle)
                    .foregroundStyle(Color.textPrimary)
                    .multilineTextAlignment(.center)
                Text(L10n[page.bodyKey])
                    .font(.tmBody)
                    .foregroundStyle(Color.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            .offset(y: appeared ? 0 : 16)
            .opacity(appeared ? 1 : 0)

            if pageIndex == totalPages - 1 {
                PrimaryButton(title: L10n["onboarding.getStarted"], action: finish)
                    .padding(.horizontal, 32)
            } else {
                Button {
                    withAnimation(.easeInOut) {
                        selection = min(pageIndex + 1, totalPages - 1)
                    }
                } label: {
                    Text(L10n["action.next"])
                        .font(.tmHeadline)
                        .foregroundStyle(Color.brandPrimary)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 14)
                }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.75).delay(0.05)) {
                appeared = true
            }
        }
    }
}
