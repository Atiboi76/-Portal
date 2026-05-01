package com.ati.portal.core.network

import com.ati.portal.core.model.Course
import com.ati.portal.core.model.ScheduleItem
import com.ati.portal.core.model.ScheduleParser
import com.ati.portal.core.model.SemesterOption
import com.ati.portal.core.model.Student
import com.ati.portal.core.model.Transcript
import com.ati.portal.core.model.TranscriptParser
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.Cookie
import okhttp3.CookieJar
import okhttp3.FormBody
import okhttp3.HttpUrl
import okhttp3.OkHttpClient
import okhttp3.Request
import java.io.IOException
import java.util.concurrent.TimeUnit

sealed interface AuthResult {
    data class Success(val student: Student) : AuthResult
    data object InvalidCredentials : AuthResult
    data object ParseError : AuthResult
    data class NetworkError(val message: String) : AuthResult
}

sealed interface GradesResult {
    data class Success(
        val courses: List<Course>,
        val semesters: List<SemesterOption>,
        val selectedSemesterValue: String?
    ) : GradesResult
    data class NetworkError(val message: String) : GradesResult
    data object ParseError : GradesResult
}

sealed interface ScheduleResult {
    data class Success(val items: List<ScheduleItem>) : ScheduleResult
    data class NetworkError(val message: String) : ScheduleResult
    data object ParseError : ScheduleResult
}

sealed interface TranscriptResult {
    data class Success(val transcript: Transcript) : TranscriptResult
    data class NetworkError(val message: String) : TranscriptResult
    data object ParseError : TranscriptResult
}

class PortalAuthService(
    private val cookieJar: InMemoryCookieJar = InMemoryCookieJar(),
    private val client: OkHttpClient = OkHttpClient.Builder()
        .cookieJar(cookieJar)
        .connectTimeout(30, TimeUnit.SECONDS)
        .readTimeout(30, TimeUnit.SECONDS)
        .build()
) {
    private val loginUrl = "https://login.cu.edu.tr/Login.aspx"
    private val dashboardUrl = "https://derskayit.cu.edu.tr"
    private val gradesUrl = "https://derskayit.cu.edu.tr/Ogrenci/SecilenDersler"
    private val scheduleUrl = "https://derskayit.cu.edu.tr/Ogrenci/DersProgrami"
    private val transcriptUrl = "https://derskayit.cu.edu.tr/Ogrenci/Transkript"

    suspend fun login(username: String, password: String): AuthResult = withContext(Dispatchers.IO) {
        try {
            val loginHtml = executeGet(loginUrl) ?: return@withContext AuthResult.NetworkError("Giriş sayfasına ulaşılamadı.")
            val hiddenFields = PortalHtmlParser.parseHiddenFields(loginHtml) ?: return@withContext AuthResult.ParseError

            val formBody = FormBody.Builder()
                .add("__VIEWSTATE", hiddenFields.viewState)
                .add("__VIEWSTATEGENERATOR", hiddenFields.viewStateGenerator)
                .add("__EVENTVALIDATION", hiddenFields.eventValidation)
                .add("__EVENTTARGET", "ctl06\$LbLogin")
                .add("__EVENTARGUMENT", "")
                .add("ctl06\$txtKullaniciAdi", username)
                .add("ctl06\$txtSifre", password)
                .build()

            val postHtml = executePost(loginUrl, formBody)
                ?: return@withContext AuthResult.NetworkError("Giriş isteği tamamlanamadı.")

            if (postHtml.contains("Hatalı", ignoreCase = true) ||
                postHtml.contains("yanlış", ignoreCase = true) ||
                postHtml.contains("Bulunamadı", ignoreCase = true)
            ) {
                return@withContext AuthResult.InvalidCredentials
            }

            validateCurrentSession()
        } catch (error: IOException) {
            AuthResult.NetworkError("Ağ bağlantısı kurulamadı.")
        } catch (error: Exception) {
            AuthResult.ParseError
        }
    }

    fun logout() {
        cookieJar.clear()
    }

    suspend fun fetchGrades(semesterValue: String? = null): GradesResult = withContext(Dispatchers.IO) {
        try {
            val initialHtml = executeGet(gradesUrl)
                ?: return@withContext GradesResult.NetworkError("Not bilgilerine ulaşılamadı.")

            val targetHtml = if (semesterValue.isNullOrBlank()) {
                initialHtml
            } else {
                val hiddenFields = PortalHtmlParser.parseHiddenFields(initialHtml) ?: return@withContext GradesResult.ParseError
                val formBody = FormBody.Builder()
                    .add("__EVENTTARGET", GRADES_SEMESTER_EVENT_TARGET)
                    .add("__EVENTARGUMENT", "")
                    .add("__VIEWSTATE", hiddenFields.viewState)
                    .add("__VIEWSTATEGENERATOR", hiddenFields.viewStateGenerator)
                    .add("__EVENTVALIDATION", hiddenFields.eventValidation)
                    .add(GRADES_SEMESTER_EVENT_TARGET, semesterValue)
                    .build()
                executePost(gradesUrl, formBody)
                    ?: return@withContext GradesResult.NetworkError("Seçilen dönem notlarına ulaşılamadı.")
            }

            val semesters = PortalHtmlParser.parseSemesters(targetHtml)
            GradesResult.Success(
                courses = PortalHtmlParser.parseGrades(targetHtml),
                semesters = semesters,
                selectedSemesterValue = semesters.firstOrNull { it.isSelected }?.value ?: semesterValue
            )
        } catch (error: IOException) {
            GradesResult.NetworkError("Ağ bağlantısı kurulamadı.")
        } catch (error: Exception) {
            GradesResult.ParseError
        }
    }

    suspend fun fetchSchedule(): ScheduleResult = withContext(Dispatchers.IO) {
        try {
            val html = executeGet(scheduleUrl)
                ?: return@withContext ScheduleResult.NetworkError("Ders programına ulaşılamadı.")
            ScheduleResult.Success(ScheduleParser.parse(html))
        } catch (error: IOException) {
            ScheduleResult.NetworkError("Ağ bağlantısı kurulamadı.")
        } catch (error: Exception) {
            ScheduleResult.ParseError
        }
    }

    suspend fun fetchTranscript(): TranscriptResult = withContext(Dispatchers.IO) {
        try {
            val html = executeGet(transcriptUrl)
                ?: return@withContext TranscriptResult.NetworkError("Transkripte ulaşılamadı.")
            TranscriptResult.Success(TranscriptParser.parse(html))
        } catch (error: IOException) {
            TranscriptResult.NetworkError("Ağ bağlantısı kurulamadı.")
        } catch (error: Exception) {
            TranscriptResult.ParseError
        }
    }

    private fun validateCurrentSession(): AuthResult {
        val dashboardHtml = executeGet(dashboardUrl) ?: return AuthResult.NetworkError("Oturum doğrulanamadı.")
        val student = PortalHtmlParser.parseStudent(dashboardHtml)

        return if (student != null) {
            AuthResult.Success(student)
        } else {
            AuthResult.InvalidCredentials
        }
    }

    private fun executeGet(url: String): String? {
        val request = Request.Builder()
            .url(url)
            .get()
            .build()

        client.newCall(request).execute().use { response ->
            return if (response.isSuccessful) response.body?.string() else null
        }
    }

    private fun executePost(url: String, formBody: FormBody): String? {
        val request = Request.Builder()
            .url(url)
            .post(formBody)
            .build()

        client.newCall(request).execute().use { response ->
            return if (response.isSuccessful) response.body?.string() else null
        }
    }
}

class InMemoryCookieJar : CookieJar {
    private val cookies = mutableListOf<Cookie>()

    override fun saveFromResponse(url: HttpUrl, cookies: List<Cookie>) {
        this.cookies.removeAll { existing ->
            cookies.any { incoming ->
                existing.name == incoming.name && existing.domain == incoming.domain && existing.path == incoming.path
            }
        }
        this.cookies.addAll(cookies)
    }

    override fun loadForRequest(url: HttpUrl): List<Cookie> {
        val validCookies = cookies.filter { it.expiresAt > System.currentTimeMillis() }
        if (validCookies.size != cookies.size) {
            cookies.clear()
            cookies.addAll(validCookies)
        }
        return validCookies.filter { it.matches(url) }
    }

    fun clear() {
        cookies.clear()
    }
}

private const val GRADES_SEMESTER_EVENT_TARGET =
    "ctl00\$ctl00\$ContentPlaceHolderOrtaAlan\$ContentPlaceHolderIcerik\$dersBilgileri\$ddlYilDonem"
