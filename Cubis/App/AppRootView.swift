import SwiftUI

struct AppRootView: View {
    @EnvironmentObject private var session: SessionStore
    @EnvironmentObject private var deepLinks: DeepLinkManager
    @StateObject private var notifications = InAppNotificationManager.shared

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                if session.isLoggedIn {
                    MainTabView()
                        .transition(.opacity)
                } else {
                    LoginView()
                        .transition(.opacity)
                }
            }

            if let notification = notifications.current {
                InAppNotificationBanner(notification: notification) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                        notifications.current = nil
                    }
                }
                .padding(.top, 10)
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(10)
            }
        }
        .onOpenURL { url in
            deepLinks.handle(url)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: notifications.current)
    }
}

#Preview {
    AppRootView()
        .environmentObject(SessionStore.shared)
        .environmentObject(LanguageManager.shared)
}
