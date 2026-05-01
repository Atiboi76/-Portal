package com.ati.portal.core.model

import java.util.UUID

data class ScheduleItem(
    val id: String = UUID.randomUUID().toString(),
    val courseName: String,
    val courseCode: String,
    val room: String,
    val timeBlock: String,
    val day: String
)
