package com.ati.portal.core.notification

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.ati.portal.R
import kotlin.math.absoluteValue

class ExamNotificationManager(
    private val context: Context
) {
    fun ensureChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return

        val channel = NotificationChannel(
            CHANNEL_ID,
            "Sınav hatırlatıcıları",
            NotificationManager.IMPORTANCE_DEFAULT
        ).apply {
            description = "Kaydedilen sınavlar için yaklaşan sınav hatırlatmaları"
        }

        context.getSystemService(NotificationManager::class.java)
            .createNotificationChannel(channel)
    }

    fun notifyExamReminder(courseName: String, time: String, location: String, reminderType: String, examId: String) {
        ensureChannel()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            return
        }

        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val pendingIntent = launchIntent?.let {
            PendingIntent.getActivity(
                context,
                examId.hashCode().absoluteValue,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        val body = when (reminderType) {
            REMINDER_DAY_BEFORE -> "$courseName sınavınız yarın saat $time. Yer: $location"
            REMINDER_HOUR_BEFORE -> "$courseName sınavınız 1 saat sonra. Saat $time, yer: $location"
            else -> "$courseName sınavınız yaklaşıyor. Saat $time, yer: $location"
        }

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_launcher_foreground)
            .setContentTitle("Sınav hatırlatıcısı")
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setContentIntent(pendingIntent)
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .build()

        NotificationManagerCompat.from(context).notify(notificationId(examId, reminderType), notification)
    }

    private fun notificationId(examId: String, reminderType: String): Int {
        return "$examId-$reminderType".hashCode().absoluteValue
    }

    companion object {
        const val CHANNEL_ID = "exam_reminders"
        const val REMINDER_DAY_BEFORE = "day-before"
        const val REMINDER_HOUR_BEFORE = "hour-before"
    }
}
