import SwiftUI

/// Liquid-glass inspired background with subtle blobs and vignette.
/// Keeps CU green identity while feeling "2026".
struct GlassBackground: View {
    var body: some View {
        ZStack {
            Theme.background
                .ignoresSafeArea()

            // Soft blobs (no animation to keep it lightweight and battery-friendly).
            RadialGradient(
                colors: [
                    Theme.cuGreen.opacity(0.35),
                    Theme.lightGreen.opacity(0.12),
                    .clear
                ],
                center: .topLeading,
                startRadius: 20,
                endRadius: 420
            )
            .ignoresSafeArea()

            RadialGradient(
                colors: [
                    Color.blue.opacity(0.16),
                    Color.purple.opacity(0.10),
                    .clear
                ],
                center: .bottomTrailing,
                startRadius: 40,
                endRadius: 520
            )
            .ignoresSafeArea()

            // Vignette for depth.
            LinearGradient(
                colors: [
                    .black.opacity(0.10),
                    .clear,
                    .black.opacity(0.12)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .blendMode(.overlay)
        }
    }
}

