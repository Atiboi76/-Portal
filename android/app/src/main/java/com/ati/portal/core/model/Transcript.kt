package com.ati.portal.core.model

import java.util.UUID

data class TranscriptCourse(
    val id: String = UUID.randomUUID().toString(),
    val code: String,
    val name: String,
    val grade: String,
    val ects: String,
    val surveyPath: String? = null
)

data class TranscriptSemester(
    val id: String = UUID.randomUUID().toString(),
    val name: String,
    val courses: List<TranscriptCourse>,
    val totalEcts: String
)

data class Transcript(
    val overallGpa: String,
    val semesters: List<TranscriptSemester>
)
