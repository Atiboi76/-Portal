package com.ati.portal.core.storage

import android.content.Context
import android.content.SharedPreferences
import com.ati.portal.core.model.Course
import com.ati.portal.core.model.ExtraGrade
import com.ati.portal.core.model.SemesterOption
import org.json.JSONArray
import org.json.JSONObject

data class CachedGrades(
    val courses: List<Course>,
    val semesters: List<SemesterOption>,
    val selectedSemesterValue: String
)

class GradeCacheStore(context: Context) {
    private val preferences: SharedPreferences = context.applicationContext.getSharedPreferences(
        PREFERENCES_NAME,
        Context.MODE_PRIVATE
    )

    fun save(studentId: String, selectedSemesterValue: String, courses: List<Course>, semesters: List<SemesterOption>) {
        val payload = JSONObject()
            .put("selectedSemesterValue", selectedSemesterValue)
            .put("courses", coursesToJsonArray(courses))
            .put("semesters", semestersToJsonArray(semesters))
            .toString()

        preferences.edit()
            .putString(cacheKey(studentId, selectedSemesterValue), payload)
            .putString(lastSemesterKey(studentId), selectedSemesterValue)
            .apply()
    }

    fun load(studentId: String, semesterValue: String): CachedGrades? {
        val payload = preferences.getString(cacheKey(studentId, semesterValue), null) ?: return null
        return parseCachedGrades(payload, semesterValue)
    }

    fun loadLast(studentId: String): CachedGrades? {
        val lastSemester = preferences.getString(lastSemesterKey(studentId), null) ?: return null
        return load(studentId, lastSemester)
    }

    fun clearStudent(studentId: String) {
        val prefix = "grades_${studentId}_"
        val keys = preferences.all.keys.filter { it.startsWith(prefix) || it == lastSemesterKey(studentId) }
        preferences.edit().apply {
            keys.forEach(::remove)
        }.apply()
    }

    private fun parseCachedGrades(payload: String, fallbackSemesterValue: String): CachedGrades? {
        return runCatching {
            val root = JSONObject(payload)
            CachedGrades(
                selectedSemesterValue = root.optString("selectedSemesterValue", fallbackSemesterValue),
                courses = root.optJSONArray("courses").orEmpty().toCourses(),
                semesters = root.optJSONArray("semesters").orEmpty().toSemesters()
            )
        }.getOrNull()
    }

    private fun coursesToJsonArray(courses: List<Course>): JSONArray {
        val array = JSONArray()
        courses.forEach { course ->
            array.put(
                JSONObject()
                    .put("code", course.code)
                    .put("name", course.name)
                    .put("credit", course.credit)
                    .put("midterm", course.midterm)
                    .put("final", course.final)
                    .put("makeUp", course.makeUp)
                    .put("letterGrade", course.letterGrade)
                    .putNullable("surveyPath", course.surveyPath)
                    .putNullable("detailsPath", course.detailsPath)
                    .putNullable("midtermContribution", course.midtermContribution)
                    .putNullable("finalContribution", course.finalContribution)
                    .putNullable("totalScore", course.totalScore)
                    .put("extraGrades", extraGradesToJsonArray(course.extraGrades))
            )
        }
        return array
    }

    private fun extraGradesToJsonArray(extraGrades: List<ExtraGrade>): JSONArray {
        val array = JSONArray()
        extraGrades.forEach { grade ->
            array.put(
                JSONObject()
                    .put("title", grade.title)
                    .put("score", grade.score)
                    .putNullable("contribution", grade.contribution)
            )
        }
        return array
    }

    private fun semestersToJsonArray(semesters: List<SemesterOption>): JSONArray {
        val array = JSONArray()
        semesters.forEach { semester ->
            array.put(
                JSONObject()
                    .put("value", semester.value)
                    .put("label", semester.label)
                    .put("isSelected", semester.isSelected)
            )
        }
        return array
    }

    private fun JSONArray?.orEmpty(): JSONArray = this ?: JSONArray()

    private fun JSONArray.toCourses(): List<Course> {
        return buildList {
            for (index in 0 until length()) {
                val item = optJSONObject(index) ?: continue
                add(
                    Course(
                        code = item.optString("code"),
                        name = item.optString("name"),
                        credit = item.optString("credit", "-"),
                        midterm = item.optString("midterm", "-"),
                        final = item.optString("final", "-"),
                        makeUp = item.optString("makeUp", "-"),
                        letterGrade = item.optString("letterGrade", "-"),
                        surveyPath = item.optNullableString("surveyPath"),
                        detailsPath = item.optNullableString("detailsPath"),
                        midtermContribution = item.optNullableString("midtermContribution"),
                        finalContribution = item.optNullableString("finalContribution"),
                        totalScore = item.optNullableString("totalScore"),
                        extraGrades = item.optJSONArray("extraGrades").orEmpty().toExtraGrades()
                    )
                )
            }
        }
    }

    private fun JSONArray.toExtraGrades(): List<ExtraGrade> {
        return buildList {
            for (index in 0 until length()) {
                val item = optJSONObject(index) ?: continue
                add(
                    ExtraGrade(
                        title = item.optString("title"),
                        score = item.optString("score", "-"),
                        contribution = item.optNullableString("contribution")
                    )
                )
            }
        }
    }

    private fun JSONArray.toSemesters(): List<SemesterOption> {
        return buildList {
            for (index in 0 until length()) {
                val item = optJSONObject(index) ?: continue
                add(
                    SemesterOption(
                        value = item.optString("value"),
                        label = item.optString("label"),
                        isSelected = item.optBoolean("isSelected")
                    )
                )
            }
        }
    }

    private fun JSONObject.putNullable(name: String, value: String?): JSONObject {
        return put(name, value ?: JSONObject.NULL)
    }

    private fun JSONObject.optNullableString(name: String): String? {
        if (isNull(name)) return null
        return optString(name).ifBlank { null }
    }

    private fun cacheKey(studentId: String, semesterValue: String): String = "grades_${studentId}_$semesterValue"

    private fun lastSemesterKey(studentId: String): String = "grades_${studentId}_last_semester"

    private companion object {
        const val PREFERENCES_NAME = "cubis_grade_cache"
    }
}
