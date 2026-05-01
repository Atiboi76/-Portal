package com.ati.portal.core.model

import org.junit.Assert.assertEquals
import org.junit.Test

class CampusMapParserTest {
    @Test
    fun parse_convertsGeoJsonLngLatToLatLng() {
        val json = """
            {
              "type": "FeatureCollection",
              "features": [
                {
                  "type": "Feature",
                  "properties": {"name": "Merkez Kütüphane", "building": "yes"},
                  "geometry": {
                    "type": "Polygon",
                    "coordinates": [[[35.1,37.2],[35.2,37.3],[35.3,37.4]]]
                  }
                }
              ]
            }
        """.trimIndent()

        val buildings = CampusMapParser.parse(json)

        assertEquals(1, buildings.size)
        assertEquals("Merkez Kütüphane", buildings.single().name)
        assertEquals(37.2, buildings.single().polygons.single().first().latitude, 0.0)
        assertEquals(35.1, buildings.single().polygons.single().first().longitude, 0.0)
    }
}
