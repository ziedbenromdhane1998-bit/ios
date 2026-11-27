import SwiftUI

struct DestinationCardView: View {
    let destination: Destination
    var compact: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                RemoteImageView(url: destination.photoURLValue) {
                    PhotoPlaceholder(title: destination.name, systemImage: "globe.americas")
                }
                .frame(height: compact ? 110 : 150)
                .clipped()

                if let flag = destination.flagURLValue {
                    RemoteImageView(url: flag) {
                        Color.white.opacity(0.8)
                    }
                    .frame(width: 34, height: 24)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .padding(10)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
                    .padding(10)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(destination.name)
                    .font(.tmHeadline)
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)
                HStack {
                    Label(destination.region, systemImage: "map")
                    if let capital = destination.capital {
                        Label(capital, systemImage: "building.2")
                            .lineLimit(1)
                    }
                }
                .font(.tmCaption)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(1)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.divider.opacity(0.6), lineWidth: 0.5)
        }
        .shadow(color: Color.brandPrimary.opacity(0.08), radius: 10, x: 0, y: 5)
    }
}
