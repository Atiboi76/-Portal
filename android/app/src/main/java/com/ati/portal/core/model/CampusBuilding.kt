package com.ati.portal.core.model

data class CampusCoordinate(
    val latitude: Double,
    val longitude: Double
)

data class CampusBuilding(
    val name: String,
    val polygons: List<List<CampusCoordinate>>
) {
    val center: CampusCoordinate?
        get() {
            val points = polygons.flatten()
            if (points.isEmpty()) return null
            return CampusCoordinate(
                latitude = points.map { it.latitude }.average(),
                longitude = points.map { it.longitude }.average()
            )
        }
}
