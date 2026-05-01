package com.ati.portal.core.storage

import android.content.Context
import android.content.SharedPreferences
import com.ati.portal.core.model.ScheduleItem
import org.json.JSONArray
import org.json.JSONObject

class ScheduleCacheStore(context: Context) {
    private val preferences: SharedPreferences = context.applicationContext.getSharedPreferences(
        PREFERENCES_NAME,
        Context.MODE_PRIVATE
    )

    fun save(studentId: String, items: List<ScheduleItem>) {
        preferences.edit()
            .putString(scheduleKey(studentId), items.toJsonArray().toString())
            .apply()
    }

    fun load(studentId: String): List<ScheduleItem> {
        val payload = preferences.getString(scheduleKey(studentId), null) ?: return emptyList()
        return runCatching { JSONArray(payload).toScheduleItems() }.getOrDefault(emptyList())
    }

    fun clearStudent(studentId: String) {
        preferences.edit()
            .remove(scheduleKey(studentId))
            .apply()
    }

    private fun List<ScheduleItem>.toJsonArray(): JSONArray {
        val array = JSONArray()
        forEach { item ->
            array.put(
                JSONObject()
                    .put("id", item.id)
                    .put("courseName", item.courseName)
                    .put("courseCode", item.courseCode)
                    .put("room", item.room)
                    .put("timeBlock", item.timeBlock)
                    .put("day", item.day)
            )
        }
        return array
    }

    private fun JSONArray.toScheduleItems(): List<ScheduleItem> {
        return buildList {
            for (index in 0 until length()) {
                val item = optJSONObject(index) ?: continue
                add(
                    ScheduleItem(
                        id = item.optString("id").ifBlank { java.util.UUID.randomUUID().toString() },
                        courseName = item.optString("courseName"),
                        courseCode = item.optString("courseCode"),
                        room = item.optString("room", "Belirtilmemiş"),
                        timeBlock = item.optString("timeBlock"),
                        day = item.optString("day", "Pazartesi")
                    )
                )
            }
        }
    }

    private fun scheduleKey(studentId: String): String = "schedule_${studentId}_items"

    private companion object {
        const val PREFERENCES_NAME = "cubis_schedule_cache"
    }
}
