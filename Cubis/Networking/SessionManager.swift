import Foundation
import Alamofire

class SessionManager {
    static let shared = SessionManager()
    
    let session: Session
    
    private init() {
        // Çerezi (Cookie) yönetecek configuration
        let configuration = URLSessionConfiguration.default
        configuration.httpCookieAcceptPolicy = .always
        configuration.httpShouldSetCookies = true
        configuration.timeoutIntervalForRequest = 30
        
        // Alamofire Session kurulumu
        self.session = Session(configuration: configuration)
    }
    
    func clearCookies() {
        let cookieStorage = HTTPCookieStorage.shared
        if let cookies = cookieStorage.cookies {
            for cookie in cookies {
                cookieStorage.deleteCookie(cookie)
            }
        }
    }
}
