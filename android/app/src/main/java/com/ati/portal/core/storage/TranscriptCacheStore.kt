package com.ati.portal.core.storage

import android.content.Context
import android.content.SharedPreferences
import com.ati.portal.core.model.Transcript
import com.ati.portal.core.model.TranscriptCourse
import com.ati.portal.core.model.TranscriptSemester
import org.json.JSONArray
import org.json.JSONObject

class TranscriptCacheStore(context: Context) {
    private val preferences: SharedPreferences = context.applicationContext.getSharedPreferences(
        PREFERENCES_NAME,
        Context.MODE_PRIVATE
    )

    fun save(studentId: String, transcript: Transcript) {
        preferences.edit()
            .putString(transcriptKey(studentId), transcript.toJson().toString())
            .apply()
    }

    fun load(studentId: String): Transcript? {
        val payload = preferences.getString(transcriptKey(studentId), null) ?: return null
        return runCatching { JSONObject(payload).toTranscript() }.getOrNull()
    }

    fun clearStudent(studentId: String) {
        preferences.edit()
            .remove(transcriptKey(studentId))
            .apply()
    }

    private fun Transcript.toJson(): JSONObject {
        return JSONObject()
            .put("overallGpa", overallGpa)
            .put(
                "semesters",
                JSONArray().also { semestersArray ->
                    semesters.forEach { semester ->
                        semestersArray.put(
                            JSONObject()
                                .put("id", semester.id)
                                .put("name", semester.name)
                                .put("totalEcts", semester.totalEcts)
                                .put(
                                    "courses",
                                    JSONArray().also { coursesArray ->
                                        semester.courses.forEach { course ->
                                            coursesArray.put(
                                                JSONObject()
                                                    .put("id", course.id)
                                                    .put("code", course.code)
                                                    .put("name", course.name)
                                                    .put("grade", course.grade)
                                                    .put("ects", course.ects)
                                                    .put("surveyPath", course.surveyPath)
                                            )
                                        }
                                    }
                                )
                        )
                    }
                }
            )
    }

    private fun JSONObject.toTranscript(): Transcript {
        return Transcript(
            overallGpa = optString("overallGpa", "-"),
            semesters = optJSONArray("semesters").toSemesters()
        )
    }

    private fun JSONArray?.toSemesters(): List<TranscriptSemester> {
        if (this == null) return emptyList()
        return buildList {
            for (index in 0 until length()) {
                val item = optJSONObject(index) ?: continue
                add(
                    TranscriptSemester(
                        id = item.optString("id").ifBlank { java.util.UUID.randomUUID().toString() },
                        name = item.optString("name", "Dönem"),
                        totalEcts = item.optString("totalEcts", "0"),
                        courses = item.optJSONArray("courses").toCourses()
                    )
                )
            }
        }
    }

    private fun JSONArray?.toCourses(): List<TranscriptCourse> {
        if (this == null) return emptyList()
        return buildList {
            for (index in 0 until length()) {
                val item = optJSONObject(index) ?: continue
                add(
                    TranscriptCourse(
                        id = item.optString("id").ifBlank { java.util.UUID.randomUUID().toString() },
                        code = item.optString("code"),
                        name = item.optString("name"),
                        grade = item.optString("grade", "-"),
                        ects = item.optString("ects", "-"),
                        surveyPath = item.optString("surveyPath").ifBlank { null }
                    )
                )
            }
        }
    }

    private fun transcriptKey(studentId: String): String = "transcript_${studentId}_payload"

    private companion object {
        const val PREFERENCES_NAME = "cubis_transcript_cache"
    }
}
