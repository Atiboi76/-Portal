package com.ati.portal.core.model

data class Student(
    val name: String,
    val studentId: String,
    val faculty: String = "",
    val department: String = "",
    val gpa: String = "",
    val profilePhotoUrl: String? = null
)
