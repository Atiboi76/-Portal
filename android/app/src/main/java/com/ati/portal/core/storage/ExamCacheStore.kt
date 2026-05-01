package com.ati.portal.core.storage

import android.content.Context
import android.content.SharedPreferences
import com.ati.portal.core.model.ExamEvent
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.TimeUnit

class ExamCacheStore(context: Context) {
    private val preferences: SharedPreferences = context.applicationContext.getSharedPreferences(
        PREFERENCES_NAME,
        Context.MODE_PRIVATE
    )

    fun save(studentId: String, exams: List<ExamEvent>) {
        preferences.edit()
            .putString(examsKey(studentId), examsToJsonArray(exams).toString())
            .putLong(updatedAtKey(studentId), System.currentTimeMillis())
            .apply()
    }

    fun load(studentId: String): List<ExamEvent> {
        val updatedAt = preferences.getLong(updatedAtKey(studentId), 0L)
        if (updatedAt > 0L && System.currentTimeMillis() - updatedAt >= MAX_CACHE_AGE_MILLIS) {
            clearStudent(studentId)
            return emptyList()
        }

        val payload = preferences.getString(examsKey(studentId), null) ?: return emptyList()
        return runCatching { JSONArray(payload).toExams() }.getOrDefault(emptyList())
    }

    fun clearStudent(studentId: String) {
        preferences.edit()
            .remove(examsKey(studentId))
            .remove(updatedAtKey(studentId))
            .apply()
    }

    private fun examsToJsonArray(exams: List<ExamEvent>): JSONArray {
        val array = JSONArray()
        exams.forEach { exam ->
            array.put(
                JSONObject()
                    .put("id", exam.id)
                    .put("courseName", exam.courseName)
                    .put("courseCode", exam.courseCode)
                    .put("date", exam.date)
                    .put("time", exam.time)
                    .put("location", exam.location)
                    .put("examType", exam.examType.name)
                    .put("isNotFound", exam.isNotFound)
            )
        }
        return array
    }

    private fun JSONArray.toExams(): List<ExamEvent> {
        return buildList {
            for (index in 0 until length()) {
                val item = optJSONObject(index) ?: continue
                add(
                    ExamEvent(
                        id = item.optString("id").ifBlank { java.util.UUID.randomUUID().toString() },
                        courseName = item.optString("courseName"),
                        courseCode = item.optString("courseCode"),
                        date = item.optString("date", "-"),
                        time = item.optString("time", "-"),
                        location = item.optString("location", "-"),
                        examType = runCatching {
                            ExamEvent.ExamType.valueOf(item.optString("examType", ExamEvent.ExamType.OTHER.name))
                        }.getOrDefault(ExamEvent.ExamType.OTHER),
                        isNotFound = item.optBoolean("isNotFound")
                    )
                )
            }
        }
    }

    private fun examsKey(studentId: String): String = "exams_${studentId}_events"

    private fun updatedAtKey(studentId: String): String = "exams_${studentId}_updated_at"

    private companion object {
        const val PREFERENCES_NAME = "cubis_exam_cache"
        val MAX_CACHE_AGE_MILLIS: Long = TimeUnit.DAYS.toMillis(14)
    }
}
