import SwiftUI
import Combine

@MainActor
final class InAppNotificationManager: ObservableObject {
    static let shared = InAppNotificationManager()

    @Published var current: InAppNotification? = nil

    private init() {}

    func show(title: String, message: String, systemImage: String = "bell.badge.fill") {
        current = InAppNotification(title: title, message: message, systemImage: systemImage)

        Task {
            try? await Task.sleep(nanoseconds: 4_500_000_000)
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                self.current = nil
            }
        }
    }
}

struct InAppNotification: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let message: String
    let systemImage: String
}

struct InAppNotificationBanner: View {
    let notification: InAppNotification
    let onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: notification.systemImage)
                .font(.headline.weight(.semibold))
                .foregroundStyle(Theme.cuGreen)
                .frame(width: 28, height: 28)
                .background {
                    Circle()
                        .fill(Theme.cuGreen.opacity(0.12))
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(notification.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text(notification.message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: Theme.CornerRadius.s, style: .continuous)
                .fill(.regularMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.CornerRadius.s, style: .continuous)
                        .strokeBorder(Theme.cuGreen.opacity(0.18), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.16), radius: 22, x: 0, y: 12)
        }
        .padding(.horizontal, Theme.Spacing.m)
    }
}
