import SwiftUI
import MapKit

// Poligon'a özel verileri (bina adını vs.) tutabilmek için alt sınıf
class CampusBuildingPolygon: MKPolygon {
    var building: CampusBuilding?
}

struct MapKitView: UIViewRepresentable {
    let buildings: [CampusBuilding]
    @Binding var selectedBuilding: CampusBuilding?
    
    // Kampüs merkezi: 37.0592, 35.3595
    private let campusCenter = CLLocationCoordinate2D(latitude: 37.0592, longitude: 35.3595)
    
    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView(frame: .zero)
        mapView.delegate = context.coordinator
        
        // 3D Binaları ve Dark Mode'u aç
        mapView.showsBuildings = true
        mapView.showsCompass = true
        mapView.showsUserLocation = true
        
        // Kamera ayarı (Kampüse odaklan, 3D için pitch/eğim ver)
        let camera = MKMapCamera(lookingAtCenter: campusCenter, fromDistance: 2500, pitch: 45, heading: 0)
        mapView.setCamera(camera, animated: false)
        
        // Tıklama tespiti için Gesture Recognizer
        let tapGesture = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        mapView.addGestureRecognizer(tapGesture)
        
        return mapView
    }
    
    func updateUIView(_ mapView: MKMapView, context: Context) {
        if context.coordinator.drawnBuildings != buildings.count {
            mapView.removeOverlays(mapView.overlays)
            
            for building in buildings {
                for coords in building.polygons {
                    // MKPolygon oluştur ve building verisini bağla
                    let polygon = CampusBuildingPolygon(coordinates: coords, count: coords.count)
                    polygon.building = building
                    mapView.addOverlay(polygon, level: .aboveRoads)
                }
            }
            context.coordinator.drawnBuildings = buildings.count
        }
        
        // Seçili bina değiştiyse kamerayı oraya kaydır
        if context.coordinator.lastSelectedBuildingName != selectedBuilding?.name {
            context.coordinator.lastSelectedBuildingName = selectedBuilding?.name
            
            if let building = selectedBuilding,
               let firstPolygon = building.polygons.first,
               let firstCoord = firstPolygon.first {
                let camera = MKMapCamera(lookingAtCenter: firstCoord, fromDistance: 800, pitch: 45, heading: mapView.camera.heading)
                mapView.setCamera(camera, animated: true)
            }
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, MKMapViewDelegate {
        var parent: MapKitView
        var drawnBuildings: Int = 0
        var lastSelectedBuildingName: String?
        
        init(_ parent: MapKitView) {
            self.parent = parent
        }
        
        // Stil ayarlaması
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let polygon = overlay as? CampusBuildingPolygon {
                let renderer = MKPolygonRenderer(polygon: polygon)
                let cuGreen = UIColor(red: 0.11, green: 0.51, blue: 0.28, alpha: 1.0)
                renderer.fillColor = cuGreen.withAlphaComponent(0.35)
                renderer.strokeColor = cuGreen
                renderer.lineWidth = 2.0
                return renderer
            }
            return MKOverlayRenderer(overlay: overlay)
        }
        
        // Tıklama olayı (Hit-Testing)
        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let mapView = gesture.view as? MKMapView else { return }
            
            let tapPoint = gesture.location(in: mapView)
            let tapCoordinate = mapView.convert(tapPoint, toCoordinateFrom: mapView)
            let mapPoint = MKMapPoint(tapCoordinate)
            
            var clickedBuilding: CampusBuilding? = nil
            
            // Tüm overlayleri (poligonları) döngüye al
            for overlay in mapView.overlays {
                if let polygon = overlay as? CampusBuildingPolygon,
                   let renderer = mapView.renderer(for: polygon) as? MKPolygonRenderer {
                    
                    let rendererPoint = renderer.point(for: mapPoint)
                    if renderer.path.contains(rendererPoint) {
                        clickedBuilding = polygon.building
                        break
                    }
                }
            }
            
            DispatchQueue.main.async {
                self.parent.selectedBuilding = clickedBuilding
            }
        }
    }
}
