import Foundation
import CoreLocation

// Ana GeoJSON Yapısı
struct GeoJSONFeatureCollection: Codable {
    let type: String
    let features: [GeoJSONFeature]
}

struct GeoJSONFeature: Codable {
    let type: String
    let properties: GeoJSONProperties
    let geometry: GeoJSONGeometry
}

struct GeoJSONProperties: Codable {
    let name: String?
    let building: String?
    
    // Gerekirse diğer özellikleri buraya ekleyebilirsiniz.
    enum CodingKeys: String, CodingKey {
        case name
        case building
    }
    
    // Güvenli decoding için
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try? container.decodeIfPresent(String.self, forKey: .name)
        building = try? container.decodeIfPresent(String.self, forKey: .building)
    }
}

enum GeoJSONGeometry: Codable {
    case polygon([[[Double]]])
    case multiPolygon([[[[Double]]]])
    
    enum CodingKeys: String, CodingKey {
        case type
        case coordinates
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        
        switch type {
        case "Polygon":
            let coords = try container.decode([[[Double]]].self, forKey: .coordinates)
            self = .polygon(coords)
        case "MultiPolygon":
            let coords = try container.decode([[[[Double]]]].self, forKey: .coordinates)
            self = .multiPolygon(coords)
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Bilinmeyen geometry type: \(type)")
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .polygon(let coords):
            try container.encode("Polygon", forKey: .type)
            try container.encode(coords, forKey: .coordinates)
        case .multiPolygon(let coords):
            try container.encode("MultiPolygon", forKey: .type)
            try container.encode(coords, forKey: .coordinates)
        }
    }
}
