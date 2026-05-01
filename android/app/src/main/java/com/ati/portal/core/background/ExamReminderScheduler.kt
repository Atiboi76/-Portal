package com.ati.portal.core.background

import android.content.Context
import androidx.work.ExistingWorkPolicy
import androidx.work.Data
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import com.ati.portal.core.model.ExamEvent
import com.ati.portal.core.notification.ExamNotificationManager
import java.util.concurrent.TimeUnit

class ExamReminderScheduler(context: Context) {
    private val appContext = context.applicationContext
    private val workManager = WorkManager.getInstance(appContext)

    fun rescheduleAll(exams: List<ExamEvent>) {
        workManager.cancelAllWorkByTag(WORK_TAG)
        exams.forEach(::schedule)
    }

    fun cancel(examId: String) {
        workManager.cancelUniqueWork(uniqueWorkName(examId, ExamNotificationManager.REMINDER_DAY_BEFORE))
        workManager.cancelUniqueWork(uniqueWorkName(examId, ExamNotificationManager.REMINDER_HOUR_BEFORE))
    }

    fun cancelAll() {
        workManager.cancelAllWorkByTag(WORK_TAG)
    }

    private fun schedule(exam: ExamEvent) {
        if (exam.isNotFound) return
        val examTime = exam.sortTimeMillis ?: return

        scheduleReminder(
            exam = exam,
            reminderType = ExamNotificationManager.REMINDER_DAY_BEFORE,
            fireAtMillis = examTime - TimeUnit.DAYS.toMillis(1)
        )
        scheduleReminder(
            exam = exam,
            reminderType = ExamNotificationManager.REMINDER_HOUR_BEFORE,
            fireAtMillis = examTime - TimeUnit.HOURS.toMillis(1)
        )
    }

    private fun scheduleReminder(exam: ExamEvent, reminderType: String, fireAtMillis: Long) {
        val delayMillis = fireAtMillis - System.currentTimeMillis()
        if (delayMillis <= 0L) return

        val data = Data.Builder()
            .putString(ExamReminderWorker.KEY_EXAM_ID, exam.id)
            .putString(ExamReminderWorker.KEY_COURSE_NAME, exam.courseName)
            .putString(ExamReminderWorker.KEY_TIME, exam.time)
            .putString(ExamReminderWorker.KEY_LOCATION, exam.location)
            .putString(ExamReminderWorker.KEY_REMINDER_TYPE, reminderType)
            .build()

        val request = OneTimeWorkRequestBuilder<ExamReminderWorker>()
            .setInitialDelay(delayMillis, TimeUnit.MILLISECONDS)
            .setInputData(data)
            .addTag(WORK_TAG)
            .addTag(examTag(exam.id))
            .build()

        workManager.enqueueUniqueWork(
            uniqueWorkName(exam.id, reminderType),
            ExistingWorkPolicy.REPLACE,
            request
        )
    }

    private fun uniqueWorkName(examId: String, reminderType: String): String {
        return "exam_reminder_${examId}_$reminderType"
    }

    private fun examTag(examId: String): String = "exam_reminder_$examId"

    companion object {
        const val WORK_TAG = "exam_reminders"
    }
}
