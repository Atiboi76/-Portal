package com.ati.portal.core.background

import android.content.Context
import androidx.work.CoroutineWorker
import androidx.work.WorkerParameters
import com.ati.portal.core.notification.ExamNotificationManager

class ExamReminderWorker(
    appContext: Context,
    workerParams: WorkerParameters
) : CoroutineWorker(appContext, workerParams) {
    override suspend fun doWork(): Result {
        val examId = inputData.getString(KEY_EXAM_ID) ?: return Result.success()
        val courseName = inputData.getString(KEY_COURSE_NAME) ?: return Result.success()
        val time = inputData.getString(KEY_TIME) ?: "-"
        val location = inputData.getString(KEY_LOCATION) ?: "-"
        val reminderType = inputData.getString(KEY_REMINDER_TYPE) ?: return Result.success()

        ExamNotificationManager(applicationContext).notifyExamReminder(
            courseName = courseName,
            time = time,
            location = location,
            reminderType = reminderType,
            examId = examId
        )

        return Result.success()
    }

    companion object {
        const val KEY_EXAM_ID = "exam_id"
        const val KEY_COURSE_NAME = "course_name"
        const val KEY_TIME = "time"
        const val KEY_LOCATION = "location"
        const val KEY_REMINDER_TYPE = "reminder_type"
    }
}
