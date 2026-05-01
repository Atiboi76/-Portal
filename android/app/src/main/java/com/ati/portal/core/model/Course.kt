package com.ati.portal.core.model

data class Course(
    val code: String,
    val name: String,
    val credit: String,
    val midterm: String,
    val final: String,
    val makeUp: String,
    val letterGrade: String,
    val surveyPath: String? = null,
    val detailsPath: String? = null,
    val midtermContribution: String? = null,
    val finalContribution: String? = null,
    val totalScore: String? = null,
    val extraGrades: List<ExtraGrade> = emptyList()
)

data class ExtraGrade(
    val title: String,
    val score: String,
    val contribution: String? = null
)

data class SemesterOption(
    val value: String,
    val label: String,
    val isSelected: Boolean
)
