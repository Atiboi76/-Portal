package com.ati.portal.feature.auth

import com.ati.portal.core.model.Course
import com.ati.portal.core.model.CampusBuilding
import com.ati.portal.core.model.ExamEvent
import com.ati.portal.core.model.GradeChange
import com.ati.portal.core.model.MealDay
import com.ati.portal.core.model.PriceRow
import com.ati.portal.core.model.ScheduleItem
import com.ati.portal.core.model.SemesterOption
import com.ati.portal.core.model.Student
import com.ati.portal.core.model.Transcript

data class AuthUiState(
    val studentNumber: String = "",
    val password: String = "",
    val rememberMe: Boolean = true,
    val isLoading: Boolean = false,
    val isGradesLoading: Boolean = false,
    val isExamImportLoading: Boolean = false,
    val isScheduleLoading: Boolean = false,
    val isTranscriptLoading: Boolean = false,
    val isCafeteriaLoading: Boolean = false,
    val isCampusMapLoading: Boolean = false,
    val isGradesFromCache: Boolean = false,
    val isScheduleFromCache: Boolean = false,
    val isTranscriptFromCache: Boolean = false,
    val isCafeteriaFromCache: Boolean = false,
    val isBackgroundRefreshEnabled: Boolean = false,
    val errorMessage: String? = null,
    val gradesErrorMessage: String? = null,
    val examsErrorMessage: String? = null,
    val scheduleErrorMessage: String? = null,
    val transcriptErrorMessage: String? = null,
    val cafeteriaErrorMessage: String? = null,
    val campusMapErrorMessage: String? = null,
    val examsStatusMessage: String? = null,
    val gradeChangeMessage: String? = null,
    val gradeChanges: List<GradeChange> = emptyList(),
    val student: Student? = null,
    val courses: List<Course> = emptyList(),
    val exams: List<ExamEvent> = emptyList(),
    val scheduleItems: List<ScheduleItem> = emptyList(),
    val transcript: Transcript? = null,
    val mealDays: List<MealDay> = emptyList(),
    val mealPrices: List<PriceRow> = emptyList(),
    val attendanceRecords: Map<String, Int> = emptyMap(),
    val campusBuildings: List<CampusBuilding> = emptyList(),
    val semesters: List<SemesterOption> = emptyList(),
    val selectedSemesterValue: String? = null
) {
    val canSubmit: Boolean
        get() = studentNumber.isNotBlank() && password.isNotBlank() && !isLoading
}
