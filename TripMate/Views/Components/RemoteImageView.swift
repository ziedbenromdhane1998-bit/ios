import SwiftUI
import UIKit

struct RemoteImageView<Placeholder: View>: View {
    let url: URL?
    let placeholder: Placeholder

    @EnvironmentObject private var container: AppContainer
    @State private var image: UIImage?
    @State private var failed = false

    init(url: URL?, @ViewBuilder placeholder: () -> Placeholder) {
        self.url = url
        self.placeholder = placeholder()
    }

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else if failed {
                placeholder
            } else {
                ZStack {
                    placeholder
                    ProgressView().tint(.white)
                }
            }
        }
        .task(id: url?.absoluteString) {
            await load()
        }
    }

    private func load() async {
        image = nil
        failed = false
        guard let url else { failed = true; return }
        do {
            image = try await container.imageCache.image(for: url)
        } catch {
            failed = true
        }
    }
}

struct PhotoPlaceholder: View {
    let title: String
    let systemImage: String

    var body: some View {
        ZStack {
            Color.brandPrimary.opacity(0.16)
            VStack(spacing: 8) {
                Image(systemName: systemImage).font(.system(size: 34, weight: .light))
                Text(title).font(.tmCaption).multilineTextAlignment(.center)
            }
            .foregroundStyle(Color.brandPrimary)
            .padding()
        }
    }
}
