import Foundation
import CoreLocation

struct CampusBuilding {
    let name: String
    let polygons: [[CLLocationCoordinate2D]] // Birden fazla poligon (MultiPolygon veya holes) desteklemek için
}

class MapDataManager {
    static let shared = MapDataManager()
    
    private init() {}
    
    func loadBuildings(completion: @escaping ([CampusBuilding]) -> Void) {
        guard let url = Bundle.main.url(forResource: "buildings", withExtension: "json") else {
            print("buildings.json bulunamadı.")
            completion([])
            return
        }
        
        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            let featureCollection = try decoder.decode(GeoJSONFeatureCollection.self, from: data)
            
            var buildings: [CampusBuilding] = []
            
            for feature in featureCollection.features {
                let name = feature.properties.name ?? "Kampüs Binası"
                var coordinatesArray: [[CLLocationCoordinate2D]] = []
                
                switch feature.geometry {
                case .polygon(let coords):
                    // Sadece dış hattı alıyoruz (index 0)
                    if let exteriorRing = coords.first {
                        let clCoords = exteriorRing.compactMap { point -> CLLocationCoordinate2D? in
                            guard point.count >= 2 else { return nil }
                            // GeoJSON formatı: [Lng, Lat]
                            return CLLocationCoordinate2D(latitude: point[1], longitude: point[0])
                        }
                        coordinatesArray.append(clCoords)
                    }
                case .multiPolygon(let multiCoords):
                    for polygon in multiCoords {
                        if let exteriorRing = polygon.first {
                            let clCoords = exteriorRing.compactMap { point -> CLLocationCoordinate2D? in
                                guard point.count >= 2 else { return nil }
                                // GeoJSON formatı: [Lng, Lat]
                                return CLLocationCoordinate2D(latitude: point[1], longitude: point[0])
                            }
                            coordinatesArray.append(clCoords)
                        }
                    }
                }
                
                if !coordinatesArray.isEmpty {
                    let building = CampusBuilding(name: name, polygons: coordinatesArray)
                    buildings.append(building)
                }
            }
            
            completion(buildings)
        } catch {
            print("buildings.json parse hatası: \(error)")
            completion([])
        }
    }
}
