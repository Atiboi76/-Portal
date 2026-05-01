package com.ati.portal.core.storage

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONObject

class AttendanceStore(context: Context) {
    private val preferences: SharedPreferences = context.applicationContext.getSharedPreferences(
        PREFERENCES_NAME,
        Context.MODE_PRIVATE
    )

    fun save(studentId: String, courseCode: String, hours: Int) {
        val current = loadAll(studentId).toMutableMap()
        current[courseCode] = hours.coerceAtLeast(0)
        preferences.edit()
            .putString(attendanceKey(studentId), current.toJson().toString())
            .apply()
    }

    fun loadAll(studentId: String): Map<String, Int> {
        val payload = preferences.getString(attendanceKey(studentId), null) ?: return emptyMap()
        return runCatching { JSONObject(payload).toAttendanceMap() }.getOrDefault(emptyMap())
    }

    fun clearStudent(studentId: String) {
        preferences.edit()
            .remove(attendanceKey(studentId))
            .apply()
    }

    private fun Map<String, Int>.toJson(): JSONObject {
        val json = JSONObject()
        forEach { (courseCode, hours) ->
            json.put(courseCode, hours)
        }
        return json
    }

    private fun JSONObject.toAttendanceMap(): Map<String, Int> {
        return buildMap {
            keys().forEach { key ->
                put(key, optInt(key, 0).coerceAtLeast(0))
            }
        }
    }

    private fun attendanceKey(studentId: String): String = "attendance_${studentId}_hours"

    private companion object {
        const val PREFERENCES_NAME = "cubis_attendance"
    }
}
