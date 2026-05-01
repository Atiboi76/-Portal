package com.ati.portal.core.background

import android.content.Context
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import com.ati.portal.core.model.GradeChangeDetector
import com.ati.portal.core.network.AuthResult
import com.ati.portal.core.network.GradesResult
import com.ati.portal.core.network.PortalAuthService
import com.ati.portal.core.notification.GradeNotificationManager
import com.ati.portal.core.storage.GradeCacheStore
import com.ati.portal.core.storage.SecureCredentialStore

class GradeBackgroundRefreshWorker(
    appContext: Context,
    workerParams: WorkerParameters
) : CoroutineWorker(appContext, workerParams) {
    override suspend fun doWork(): Result {
        val preferences = BackgroundRefreshPreferences(applicationContext)
        if (!preferences.isEnabled()) return Result.success()

        val credentialStore = SecureCredentialStore(applicationContext)
        val credentials = credentialStore.load() ?: return Result.success()

        val authService = PortalAuthService()
        val loginResult = authService.login(credentials.studentNumber, credentials.password)
        if (loginResult !is AuthResult.Success) return Result.retry()

        val gradeCacheStore = GradeCacheStore(applicationContext)
        val cachedGrades = gradeCacheStore.loadLast(loginResult.student.studentId)
        val selectedSemester = cachedGrades?.selectedSemesterValue

        val gradesResult = authService.fetchGrades(selectedSemester)
        if (gradesResult !is GradesResult.Success) return Result.retry()

        val finalSemester = gradesResult.selectedSemesterValue ?: selectedSemester
        if (finalSemester != null) {
            val oldCourses = gradeCacheStore.load(loginResult.student.studentId, finalSemester)?.courses.orEmpty()
            val changes = GradeChangeDetector.detectChanges(oldCourses, gradesResult.courses)

            gradeCacheStore.save(
                studentId = loginResult.student.studentId,
                selectedSemesterValue = finalSemester,
                courses = gradesResult.courses,
                semesters = gradesResult.semesters
            )

            if (changes.isNotEmpty()) {
                GradeNotificationManager(applicationContext).notifyGradeChanges(changes)
            }
        }

        return Result.success()
    }
}
