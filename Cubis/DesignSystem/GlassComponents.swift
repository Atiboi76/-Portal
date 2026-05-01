import SwiftUI

// MARK: - Glass Card

struct GlassCard<Content: View>: View {
    var cornerRadius: CGFloat = Theme.CornerRadius.m
    var padding: CGFloat = Theme.Spacing.m
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.thinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(.white.opacity(0.18), lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.10), radius: 18, x: 0, y: 10)
                    .shadow(color: Theme.cuGreen.opacity(0.10), radius: 22, x: 0, y: 14)
            }
    }
}

// MARK: - Pills / Badges

struct GlassPill: View {
    let text: String
    var tint: Color = Theme.cuGreen
    var iconSystemName: String? = nil

    var body: some View {
        HStack(spacing: 6) {
            if let iconSystemName {
                Image(systemName: iconSystemName)
                    .font(.caption.bold())
            }
            Text(text)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background {
            Capsule(style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(tint.opacity(0.22), lineWidth: 1)
                }
        }
    }
}

// MARK: - Buttons

struct GlassPrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var isLoading: Bool = false
    var isEnabled: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.subheadline.weight(.semibold))
                }
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .foregroundStyle(.white)
            .background {
                RoundedRectangle(cornerRadius: Theme.CornerRadius.s, style: .continuous)
                    .fill(LinearGradient(
                        colors: [Theme.cuGreen, Theme.lightGreen],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .overlay {
                        RoundedRectangle(cornerRadius: Theme.CornerRadius.s, style: .continuous)
                            .strokeBorder(.white.opacity(0.18), lineWidth: 1)
                    }
                    .shadow(color: Theme.cuGreen.opacity(0.35), radius: 18, x: 0, y: 12)
            }
        }
        .disabled(!isEnabled || isLoading)
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.6)
    }
}

// MARK: - TextField styling

struct GlassFieldStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background {
                RoundedRectangle(cornerRadius: Theme.CornerRadius.s, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: Theme.CornerRadius.s, style: .continuous)
                            .strokeBorder(.white.opacity(0.14), lineWidth: 1)
                    }
            }
    }
}

extension View {
    func glassField() -> some View { modifier(GlassFieldStyle()) }
}

