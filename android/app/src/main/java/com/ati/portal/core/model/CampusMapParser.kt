package com.ati.portal.core.model

import org.json.JSONArray
import org.json.JSONObject

object CampusMapParser {
    fun parse(json: String): List<CampusBuilding> {
        val root = JSONObject(json)
        val features = root.optJSONArray("features") ?: return emptyList()
        return buildList {
            for (index in 0 until features.length()) {
                val feature = features.optJSONObject(index) ?: continue
                val properties = feature.optJSONObject("properties") ?: JSONObject()
                val geometry = feature.optJSONObject("geometry") ?: continue
                val name = properties.optString("name").ifBlank { "Kampüs Binası" }
                val polygons = geometry.toPolygons()
                if (polygons.isNotEmpty()) {
                    add(CampusBuilding(name = name, polygons = polygons))
                }
            }
        }
    }

    private fun JSONObject.toPolygons(): List<List<CampusCoordinate>> {
        val type = optString("type")
        val coordinates = optJSONArray("coordinates") ?: return emptyList()
        return when (type) {
            "Polygon" -> listOfNotNull(coordinates.toPolygon())
            "MultiPolygon" -> buildList {
                for (index in 0 until coordinates.length()) {
                    coordinates.optJSONArray(index)?.toPolygon()?.let(::add)
                }
            }
            else -> emptyList()
        }
    }

    private fun JSONArray.toPolygon(): List<CampusCoordinate>? {
        val exteriorRing = optJSONArray(0) ?: return null
        return buildList {
            for (index in 0 until exteriorRing.length()) {
                val point = exteriorRing.optJSONArray(index) ?: continue
                if (point.length() >= 2) {
                    add(
                        CampusCoordinate(
                            latitude = point.optDouble(1),
                            longitude = point.optDouble(0)
                        )
                    )
                }
            }
        }.takeIf { it.isNotEmpty() }
    }
}
