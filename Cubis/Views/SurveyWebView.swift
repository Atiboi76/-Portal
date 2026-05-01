import SwiftUI
import WebKit

// Oturum çerezlerini paylaşan uygulama içi tarayıcı

struct SurveyWebViewInternal: UIViewRepresentable {
    let url: URL
    var onDetectedSuccess: () -> Void
    
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        
        // Alamofire oturumundaki TÜM çerezleri WKWebView'a aktar
        let allCookies = HTTPCookieStorage.shared.cookies ?? []
        let cookieStore = webView.configuration.websiteDataStore.httpCookieStore
        
        let group = DispatchGroup()
        for cookie in allCookies {
            group.enter()
            cookieStore.setCookie(cookie) {
                group.leave()
            }
        }
        
        group.notify(queue: .main) {
            let request = URLRequest(url: self.url)
            webView.load(request)
        }
        
        return webView
    }
    
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }
    
    class Coordinator: NSObject, WKNavigationDelegate {
        var parent: SurveyWebViewInternal
        private var initialLoadCompleted = false
        
        init(parent: SurveyWebViewInternal) {
            self.parent = parent
        }
        
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            if !initialLoadCompleted {
                initialLoadCompleted = true
                print("İlk sayfa yüklendi: \(webView.url?.absoluteString ?? "")")
                return
            }
            
            // Eğer buraya geldiysek, sayfa ya yenilendi ya da başka bir yere yönlendi.
            // Kullanıcının deneyimine göre bu anket bitti demektir.
            print("Sayfa değişimi veya yenileme algılandı, otomatik kapatılıyor...")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                self.parent.onDetectedSuccess()
            }
        }
        
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            print("WebView hata: \(error.localizedDescription)")
        }
        
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            print("WebView geçici hata: \(error.localizedDescription)")
        }
    }
}

// Anket sayfasını tam ekran gösterecek Sheet
struct SurveySheetView: View {
    let url: URL
    var title: String? = nil
    var onDismiss: (() -> Void)?
    @Environment(\.dismiss) var dismiss
    @State private var isLoading = true
    @EnvironmentObject var lang: LanguageManager
    
    var body: some View {
        NavigationView {
            ZStack {
                SurveyWebViewInternal(url: url) {
                    onDismiss?()
                    dismiss()
                }
                .ignoresSafeArea(edges: .bottom)
                
                if isLoading {
                    GlassCard(cornerRadius: Theme.CornerRadius.l, padding: Theme.Spacing.m) {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text(lang.s("survey_loading"))
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                    .padding(.horizontal, Theme.Spacing.l)
                }
            }
            .navigationTitle(title ?? lang.s("survey_default_title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(lang.s("close")) {
                        onDismiss?()
                        dismiss()
                    }
                }
            }
            .onAppear {
                // 2 saniye sonra yükleme göstergesini kapat
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                    withAnimation { isLoading = false }
                }
            }
        }
    }
}
