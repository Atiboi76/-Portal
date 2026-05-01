import Foundation
import Alamofire
import SwiftSoup

enum AuthError: Error {
    case networkError(Error)
    case parseError
    case invalidCredentials
    case unknown
}

class AuthService {
    static let shared = AuthService()
    
    // Çukurova Üniversitesi portal adresi
    private let loginUrl = "https://login.cu.edu.tr/Login.aspx"
    private let dashboardUrl = "https://derskayit.cu.edu.tr"
    
    func login(username: String, password: String, completion: @escaping (Result<Bool, AuthError>) -> Void) {
        
        // 1. GET İsteği: ViewState ve Token vb. gizli alanları almak için sayfayı çek
        SessionManager.shared.session.request(loginUrl, method: .get).responseString { response in
            switch response.result {
            case .success(let html):
                do {
                    // HTML'i parse et
                    let document = try SwiftSoup.parse(html)
                    
                    // ASP.NET ViewState ve EventValidation alanlarını bul
                    let viewState = try document.select("input[name=__VIEWSTATE]").attr("value")
                    let viewStateGenerator = try document.select("input[name=__VIEWSTATEGENERATOR]").attr("value")
                    let eventValidation = try document.select("input[name=__EVENTVALIDATION]").attr("value")
                    
                    // 2. POST İsteği
                    let parameters: [String: String] = [
                        "__VIEWSTATE": viewState,
                        "__VIEWSTATEGENERATOR": viewStateGenerator,
                        "__EVENTVALIDATION": eventValidation,
                        "__EVENTTARGET": "ctl06$LbLogin",
                        "__EVENTARGUMENT": "",
                        "ctl06$txtKullaniciAdi": username,
                        "ctl06$txtSifre": password
                    ]
                    
                    SessionManager.shared.session.request(self.loginUrl, method: .post, parameters: parameters).responseString { postResponse in
                        switch postResponse.result {
                        case .success(let postHtml):
                            // Eğer hatalı kullanıcı adı şifre girilirse genelde aynı sayfada hata label'ı ile döner.
                            if postHtml.contains("Hatalı") || postHtml.contains("yanlış") || postHtml.contains("Bulunamadı") {
                                completion(.failure(.invalidCredentials))
                            } else {
                                self.validateCurrentSession { isValid in
                                    completion(isValid ? .success(true) : .failure(.invalidCredentials))
                                }
                            }
                        case .failure(let error):
                            completion(.failure(.networkError(error)))
                        }
                    }
                    
                } catch {
                    completion(.failure(.parseError))
                }
                
            case .failure(let error):
                completion(.failure(.networkError(error)))
            }
        }
    }

    func validateCurrentSession(completion: @escaping (Bool) -> Void) {
        SessionManager.shared.session.request(dashboardUrl, method: .get).responseString { response in
            guard case .success(let html) = response.result else {
                completion(false)
                return
            }

            do {
                let document = try SwiftSoup.parse(html)
                let name = try document.select("span[id$=lblAdSoyad]").text()
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                let studentId = try document.select("span[id$=lblOgrenciNo]").text()
                    .trimmingCharacters(in: .whitespacesAndNewlines)

                completion(!name.isEmpty && !studentId.isEmpty)
            } catch {
                completion(false)
            }
        }
    }
}
