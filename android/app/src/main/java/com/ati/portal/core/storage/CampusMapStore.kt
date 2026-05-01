package com.ati.portal.core.storage

import android.content.Context
import com.ati.portal.core.model.CampusBuilding
import com.ati.portal.core.model.CampusMapParser

class CampusMapStore(context: Context) {
    private val appContext = context.applicationContext

    fun loadBuildings(): List<CampusBuilding> {
        return runCatching {
            appContext.assets.open(BUILDINGS_ASSET).use { input ->
                val json = input.bufferedReader().use { it.readText() }
                CampusMapParser.parse(json)
            }
        }.getOrDefault(emptyList())
    }

    private companion object {
        const val BUILDINGS_ASSET = "buildings.json"
    }
}
