import SwiftUI
import CoreLocation

struct CampusMapView: View {
    @State private var buildings: [CampusBuilding] = []
    @State private var selectedBuilding: CampusBuilding?
    @EnvironmentObject var lang: LanguageManager
    
    @State private var searchText = ""
    @State private var dragOffset: CGSize = .zero
    
    var filteredBuildings: [CampusBuilding] {
        if searchText.isEmpty {
            return []
        }
        return buildings.filter { building in
            building.name != "Kampüs Binası" &&
            building.name.lowercased().contains(searchText.lowercased())
        }
    }
    
    var body: some View {
        ZStack {
            // Apple Maps (MapKit) View
            MapKitView(buildings: buildings, selectedBuilding: $selectedBuilding)
                .ignoresSafeArea()
            
            // Üst Kısım: Arama Çubuğu ve Sonuçlar
            VStack(spacing: 0) {
                // Arama Çubuğu
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Bina Ara...", text: $searchText)
                        .textFieldStyle(PlainTextFieldStyle())
                    if !searchText.isEmpty {
                        Button(action: { searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .padding()
                .background(
                    BlurView(style: .systemUltraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(LinearGradient(colors: [.white.opacity(0.5), .clear], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
                        )
                )
                .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                .padding(.horizontal)
                .padding(.top, 16)
                
                // Arama Sonuçları (Sadece varsa)
                if !filteredBuildings.isEmpty {
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(filteredBuildings, id: \.name) { building in
                                Button(action: {
                                    selectedBuilding = building
                                    searchText = ""
                                    // Klavyeyi gizle
                                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                                }) {
                                    HStack {
                                        Image(systemName: "mappin.and.ellipse")
                                            .foregroundColor(Theme.cuGreen)
                                        Text(building.name)
                                            .foregroundColor(.primary)
                                            .font(.subheadline)
                                        Spacer()
                                    }
                                    .padding()
                                }
                                Divider()
                            }
                        }
                    }
                    .background(
                        BlurView(style: .systemUltraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(LinearGradient(colors: [.white.opacity(0.4), .clear], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
                            )
                    )
                    .shadow(color: Color.black.opacity(0.1), radius: 10, x: 0, y: 5)
                    .padding(.horizontal)
                    .padding(.top, 8)
                    .frame(maxHeight: 250) // Çok uzun listeleri sınırlar
                }
                
                Spacer()
            }
            
            // Alt Kısım: Bottom Sheet (Premium Liquid Glass Bilgi Kartı)
            VStack {
                Spacer()
                if let building = selectedBuilding {
                    VStack(spacing: 20) {
                        // Sürükleme çizgisi (Görsel amaçlı)
                        Capsule()
                            .fill(Color.secondary.opacity(0.3))
                            .frame(width: 40, height: 5)
                            .padding(.top, 16)
                        
                        Text(building.name)
                            .font(.system(.title3, design: .rounded).weight(.semibold))
                            .multilineTextAlignment(.center)
                            .foregroundColor(.primary)
                            .padding(.horizontal)
                        
                        Button(action: {
                            openDirections(for: building)
                        }) {
                            HStack {
                                Image(systemName: "location.fill")
                                Text("Yol Tarifi Al")
                            }
                            .font(.system(.headline, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                LinearGradient(colors: [Theme.cuGreen.opacity(0.85), Theme.cuGreen], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(Color.white.opacity(0.3), lineWidth: 1)
                            )
                            .shadow(color: Theme.cuGreen.opacity(0.4), radius: 8, x: 0, y: 4)
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                    }
                    .background(
                        BlurView(style: .systemUltraThinMaterial)
                            .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 32, style: .continuous)
                                    .stroke(LinearGradient(colors: [.white.opacity(0.6), .clear, .clear], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5)
                            )
                    )
                    .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 5)
                    .offset(y: dragOffset.height > 0 ? dragOffset.height : 0)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                if value.translation.height > 0 {
                                    dragOffset = value.translation
                                }
                            }
                            .onEnded { value in
                                if value.translation.height > 50 {
                                    selectedBuilding = nil
                                }
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    dragOffset = .zero
                                }
                            }
                    )
                    .padding(.horizontal, 16)
                    .padding(.bottom, 60) // Tab bar ile tam bitişik olması için
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .animation(.spring(response: 0.5, dampingFraction: 0.8), value: selectedBuilding?.name)
                }
            }
        }
        .onAppear {
            if buildings.isEmpty {
                MapDataManager.shared.loadBuildings { loaded in
                    self.buildings = loaded
                }
            }
        }
    }
    
    private func openDirections(for building: CampusBuilding) {
        // En iyi yol tarifi için poligonun ilk noktasını hedef olarak alıyoruz
        if let firstPolygon = building.polygons.first, let firstPoint = firstPolygon.first {
            let lat = firstPoint.latitude
            let lng = firstPoint.longitude
            
            // Apple Maps URL Scheme
            if let url = URL(string: "http://maps.apple.com/?daddr=\(lat),\(lng)&dirflg=d") {
                UIApplication.shared.open(url)
            }
        }
    }
}

// Blur efekti için yardımcı yapı
struct BlurView: UIViewRepresentable {
    let style: UIBlurEffect.Style
    
    func makeUIView(context: Context) -> UIVisualEffectView {
        UIVisualEffectView(effect: UIBlurEffect(style: style))
    }
    
    func updateUIView(_ uiView: UIVisualEffectView, context: Context) {}
}

// Önizleme
#Preview {
    CampusMapView()
}
