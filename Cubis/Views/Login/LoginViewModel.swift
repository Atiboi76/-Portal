import Foundation
import SwiftUI
import Combine

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var studentId: String = ""
    @Published var password: String = ""
    @Published var isLoading: Bool = false
    @Published var showError: Bool = false
    @Published var errorMessage: String = ""
    @Published var showForgotPassword: Bool = false

    @AppStorage("isRememberMeEnabled") var isRememberMeEnabled: Bool = false
    @AppStorage("savedStudentId") private var savedStudentId: String = ""

    var canAutoLogin: Bool {
        isRememberMeEnabled && !studentId.isEmpty && !password.isEmpty
    }

    func onAppear() {
        guard isRememberMeEnabled else { return }

        studentId = savedStudentId
        if let savedPass = KeychainHelper.shared.loadString(key: "savedPassword") {
            password = savedPass
        }
    }

    func login(lang: LanguageManager, onSuccess: @escaping () -> Void) {
        isLoading = true
        showError = false

        AuthService.shared.login(username: studentId, password: password) { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }
                self.isLoading = false

                switch result {
                case .success:
                    if self.isRememberMeEnabled {
                        self.savedStudentId = self.studentId
                        KeychainHelper.shared.saveString(key: "savedPassword", value: self.password)
                        GradeBackgroundRefreshManager.shared.requestNotificationAuthorizationIfNeeded()
                        GradeBackgroundRefreshManager.shared.scheduleIfNeeded()
                    } else {
                        self.savedStudentId = ""
                        KeychainHelper.shared.delete(key: "savedPassword")
                        GradeBackgroundRefreshManager.shared.cancel()
                    }
                    onSuccess()

                case .failure(let error):
                    self.showError = true
                    switch error {
                    case .invalidCredentials:
                        self.errorMessage = lang.s("login_error_credentials")
                    default:
                        self.errorMessage = lang.s("login_error_generic")
                    }
                }
            }
        }
    }
}
