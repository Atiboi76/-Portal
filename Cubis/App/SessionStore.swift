import Foundation
import Combine

@MainActor
final class SessionStore: ObservableObject {
    static let shared = SessionStore()

    private static let isLoggedInKey = "isLoggedIn"

    @Published var isLoggedIn: Bool {
        didSet {
            UserDefaults.standard.set(isLoggedIn, forKey: Self.isLoggedInKey)
        }
    }

    private init() {
        UserDefaults.standard.set(false, forKey: Self.isLoggedInKey)
        self.isLoggedIn = false
    }

    func logIn() {
        isLoggedIn = true
        WidgetDataStore.saveSchedule(LocalDatabaseManager.shared.getSchedule())
    }

    func logOut() {
        isLoggedIn = false
        SessionManager.shared.clearCookies()
        LocalDatabaseManager.shared.clearAllData()
        GradeBackgroundRefreshManager.shared.cancel()
    }

}
