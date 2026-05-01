package com.ati.portal.core.background

import android.content.Context
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import java.util.concurrent.TimeUnit

class GradeBackgroundRefreshScheduler(
    private val context: Context
) {
    private val workManager = WorkManager.getInstance(context.applicationContext)
    private val preferences = BackgroundRefreshPreferences(context)

    fun schedule() {
        preferences.setEnabled(true)

        val request = PeriodicWorkRequestBuilder<GradeBackgroundRefreshWorker>(
            15,
            TimeUnit.MINUTES
        )
            .setConstraints(
                Constraints.Builder()
                    .setRequiredNetworkType(NetworkType.CONNECTED)
                    .build()
            )
            .build()

        workManager.enqueueUniquePeriodicWork(
            WORK_NAME,
            ExistingPeriodicWorkPolicy.UPDATE,
            request
        )
    }

    fun cancel() {
        preferences.setEnabled(false)
        workManager.cancelUniqueWork(WORK_NAME)
    }

    companion object {
        const val WORK_NAME = "grade_background_refresh"
    }
}
