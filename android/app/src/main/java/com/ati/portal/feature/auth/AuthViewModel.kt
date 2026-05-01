package com.ati.portal.feature.auth

import android.net.Uri
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.ViewModelProvider.AndroidViewModelFactory.Companion.APPLICATION_KEY
import androidx.lifecycle.viewModelScope
import com.ati.portal.core.background.BackgroundRefreshPreferences
import com.ati.portal.core.background.GradeBackgroundRefreshScheduler
import com.ati.portal.core.background.ExamReminderScheduler
import com.ati.portal.core.model.ExamEvent
import com.ati.portal.core.model.ExamImportParser
import com.ati.portal.core.model.GradeChangeDetector
import com.ati.portal.core.network.AuthResult
import com.ati.portal.core.network.CafeteriaResult
import com.ati.portal.core.network.CafeteriaService
import com.ati.portal.core.network.GradesResult
import com.ati.portal.core.network.PortalAuthService
import com.ati.portal.core.network.ScheduleResult
import com.ati.portal.core.network.TranscriptResult
import com.ati.portal.core.ocr.ExamTextExtractor
import com.ati.portal.core.storage.ExamCacheStore
import com.ati.portal.core.storage.CafeteriaCacheStore
import com.ati.portal.core.storage.AttendanceStore
import com.ati.portal.core.storage.CampusMapStore
import com.ati.portal.core.storage.GradeCacheStore
import com.ati.portal.core.storage.ScheduleCacheStore
import com.ati.portal.core.storage.SavedCredentials
import com.ati.portal.core.storage.SecureCredentialStore
import com.ati.portal.core.storage.TranscriptCacheStore
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch

class AuthViewModel(
    private val authService: PortalAuthService,
    private val cafeteriaService: CafeteriaService,
    private val credentialStore: SecureCredentialStore,
    private val cafeteriaCacheStore: CafeteriaCacheStore,
    private val attendanceStore: AttendanceStore,
    private val campusMapStore: CampusMapStore,
    private val gradeCacheStore: GradeCacheStore,
    private val examCacheStore: ExamCacheStore,
    private val scheduleCacheStore: ScheduleCacheStore,
    private val transcriptCacheStore: TranscriptCacheStore,
    private val examTextExtractor: ExamTextExtractor,
    private val examReminderScheduler: ExamReminderScheduler,
    private val backgroundRefreshScheduler: GradeBackgroundRefreshScheduler,
    private val backgroundRefreshPreferences: BackgroundRefreshPreferences
) : ViewModel() {
    private val _uiState = MutableStateFlow(
        AuthUiState(isBackgroundRefreshEnabled = backgroundRefreshPreferences.isEnabled())
    )
    val uiState: StateFlow<AuthUiState> = _uiState.asStateFlow()

    init {
        applyCachedCafeteria()
        loadCampusBuildings()
        restoreSavedSession()
    }

    fun onStudentNumberChange(value: String) {
        _uiState.update { it.copy(studentNumber = value, errorMessage = null) }
    }

    fun onPasswordChange(value: String) {
        _uiState.update { it.copy(password = value, errorMessage = null) }
    }

    fun onRememberMeChange(value: Boolean) {
        _uiState.update { it.copy(rememberMe = value) }
        if (!value) {
            credentialStore.clear()
            backgroundRefreshScheduler.cancel()
            _uiState.update { it.copy(isBackgroundRefreshEnabled = false) }
        }
    }

    fun login() {
        val currentState = _uiState.value
        if (!currentState.canSubmit) return

        viewModelScope.launch {
            _uiState.update { it.copy(isLoading = true, errorMessage = null) }

            when (val result = authService.login(currentState.studentNumber, currentState.password)) {
                AuthResult.InvalidCredentials -> {
                    _uiState.update {
                        it.copy(
                            isLoading = false,
                            errorMessage = "Öğrenci numarası veya şifre hatalı."
                        )
                    }
                }

                is AuthResult.NetworkError -> {
                    _uiState.update {
                        it.copy(
                            isLoading = false,
                            errorMessage = result.message
                        )
                    }
                }

                AuthResult.ParseError -> {
                    _uiState.update {
                        it.copy(
                            isLoading = false,
                            errorMessage = "Portal yanıtı okunamadı. Daha sonra tekrar dene."
                        )
                    }
                }

                is AuthResult.Success -> {
                    if (currentState.rememberMe) {
                        credentialStore.save(
                            SavedCredentials(
                                studentNumber = currentState.studentNumber,
                                password = currentState.password
                            )
                        )
                    } else {
                        credentialStore.clear()
                        backgroundRefreshScheduler.cancel()
                    }

                    _uiState.update {
                        it.copy(
                            isLoading = false,
                            password = "",
                            student = result.student
                        )
                    }
                    loadAuthenticatedDashboard(result.student.studentId)
                }
            }
        }
    }

    fun logout() {
        authService.logout()
        credentialStore.clear()
        backgroundRefreshScheduler.cancel()
        _uiState.value.student?.studentId?.let { studentId ->
            gradeCacheStore.clearStudent(studentId)
            examCacheStore.clearStudent(studentId)
            scheduleCacheStore.clearStudent(studentId)
            transcriptCacheStore.clearStudent(studentId)
            attendanceStore.clearStudent(studentId)
        }
        _uiState.update {
            AuthUiState(
                studentNumber = it.studentNumber,
                rememberMe = false
            )
        }
    }

    fun saveExam(exam: ExamEvent) {
        val studentId = _uiState.value.student?.studentId ?: return
        val currentExams = _uiState.value.exams
        val nextExams = if (currentExams.any { it.id == exam.id }) {
            currentExams.map { existing -> if (existing.id == exam.id) exam else existing }
        } else {
            currentExams + exam
        }.sortedForDisplay()

        examCacheStore.save(studentId, nextExams)
        examReminderScheduler.rescheduleAll(nextExams)
        _uiState.update {
            it.copy(
                exams = nextExams,
                examsErrorMessage = null,
                examsStatusMessage = null
            )
        }
    }

    fun deleteExam(examId: String) {
        val studentId = _uiState.value.student?.studentId ?: return
        val nextExams = _uiState.value.exams.filterNot { it.id == examId }
        examCacheStore.save(studentId, nextExams)
        examReminderScheduler.cancel(examId)
        _uiState.update { it.copy(exams = nextExams, examsStatusMessage = null) }
    }

    fun clearExams() {
        val studentId = _uiState.value.student?.studentId ?: return
        examCacheStore.clearStudent(studentId)
        examReminderScheduler.cancelAll()
        _uiState.update { it.copy(exams = emptyList(), examsErrorMessage = null, examsStatusMessage = null) }
    }

    fun importExamsFromFile(uri: Uri) {
        val courses = _uiState.value.courses

        if (courses.isEmpty()) {
            _uiState.update {
                it.copy(examsErrorMessage = "İçe aktarmadan önce notları getirerek ders listesini yükle.")
            }
            return
        }

        viewModelScope.launch {
            _uiState.update {
                it.copy(
                    isExamImportLoading = true,
                    examsErrorMessage = null,
                    examsStatusMessage = "Sınav takvimi analiz ediliyor..."
                )
            }

            runCatching { examTextExtractor.extractText(uri) }
                .onSuccess { text -> importExamsFromOcrText(text) }
                .onFailure { error ->
                    _uiState.update {
                        it.copy(
                            isExamImportLoading = false,
                            examsErrorMessage = error.localizedMessage ?: "Sınav takvimi okunamadı.",
                            examsStatusMessage = null
                        )
                    }
                }
        }
    }

    private fun importExamsFromOcrText(text: String) {
        val studentId = _uiState.value.student?.studentId ?: return
        val courses = _uiState.value.courses

        val result = ExamImportParser.parseOcrText(text, courses)
        if (result.events.isEmpty()) {
            _uiState.update {
                it.copy(
                    isExamImportLoading = false,
                    examsErrorMessage = "Metinde derslerine ait sınav bulunamadı.",
                    examsStatusMessage = null
                )
            }
            return
        }

        val nextExams = result.events.sortedForDisplay()
        examCacheStore.save(studentId, nextExams)
        examReminderScheduler.rescheduleAll(nextExams)
        _uiState.update {
            it.copy(
                isExamImportLoading = false,
                exams = nextExams,
                examsErrorMessage = null,
                examsStatusMessage = "${result.matchedCount} sınav bulundu, ${result.unmatchedCount} ders manuel tamamlanmak üzere eklendi."
            )
        }
    }

    fun enableBackgroundRefresh() {
        if (credentialStore.load() == null) {
            _uiState.update {
                it.copy(gradesErrorMessage = "Arka plan kontrolü için beni hatırla açık olmalı.")
            }
            return
        }

        backgroundRefreshScheduler.schedule()
        _uiState.update {
            it.copy(
                isBackgroundRefreshEnabled = true,
                gradesErrorMessage = null
            )
        }
    }

    fun disableBackgroundRefresh() {
        backgroundRefreshScheduler.cancel()
        _uiState.update { it.copy(isBackgroundRefreshEnabled = false) }
    }

    fun fetchSchedule() {
        if (_uiState.value.isScheduleLoading) return

        val studentId = _uiState.value.student?.studentId
        if (studentId != null) {
            val cachedSchedule = scheduleCacheStore.load(studentId)
            if (cachedSchedule.isNotEmpty()) {
                _uiState.update {
                    it.copy(
                        scheduleItems = cachedSchedule.sortedForScheduleDisplay(),
                        isScheduleFromCache = true
                    )
                }
            }
        }

        viewModelScope.launch {
            _uiState.update {
                it.copy(
                    isScheduleLoading = true,
                    scheduleErrorMessage = null
                )
            }

            when (val result = authService.fetchSchedule()) {
                is ScheduleResult.Success -> {
                    val items = result.items.sortedForScheduleDisplay()
                    if (studentId != null && items.isNotEmpty()) {
                        scheduleCacheStore.save(studentId, items)
                    }
                    _uiState.update {
                        it.copy(
                            isScheduleLoading = false,
                            isScheduleFromCache = false,
                            scheduleItems = items,
                            scheduleErrorMessage = if (items.isEmpty()) "Ders programı bulunamadı." else null
                        )
                    }
                }

                is ScheduleResult.NetworkError -> {
                    _uiState.update {
                        it.copy(
                            isScheduleLoading = false,
                            scheduleErrorMessage = result.message
                        )
                    }
                }

                ScheduleResult.ParseError -> {
                    _uiState.update {
                        it.copy(
                            isScheduleLoading = false,
                            scheduleErrorMessage = "Ders programı okunamadı. Daha sonra tekrar dene."
                        )
                    }
                }
            }
        }
    }

    fun fetchTranscript() {
        if (_uiState.value.isTranscriptLoading) return

        val studentId = _uiState.value.student?.studentId
        if (studentId != null) {
            transcriptCacheStore.load(studentId)?.let { cachedTranscript ->
                _uiState.update {
                    it.copy(
                        transcript = cachedTranscript,
                        isTranscriptFromCache = true
                    )
                }
            }
        }

        viewModelScope.launch {
            _uiState.update {
                it.copy(
                    isTranscriptLoading = true,
                    transcriptErrorMessage = null
                )
            }

            when (val result = authService.fetchTranscript()) {
                is TranscriptResult.Success -> {
                    if (studentId != null && result.transcript.semesters.isNotEmpty()) {
                        transcriptCacheStore.save(studentId, result.transcript)
                    }
                    _uiState.update {
                        it.copy(
                            isTranscriptLoading = false,
                            isTranscriptFromCache = false,
                            transcript = result.transcript,
                            transcriptErrorMessage = if (result.transcript.semesters.isEmpty()) "Transkript bulunamadı." else null
                        )
                    }
                }

                is TranscriptResult.NetworkError -> {
                    _uiState.update {
                        it.copy(
                            isTranscriptLoading = false,
                            transcriptErrorMessage = result.message
                        )
                    }
                }

                TranscriptResult.ParseError -> {
                    _uiState.update {
                        it.copy(
                            isTranscriptLoading = false,
                            transcriptErrorMessage = "Transkript okunamadı. Daha sonra tekrar dene."
                        )
                    }
                }
            }
        }
    }

    fun fetchCafeteria() {
        if (_uiState.value.isCafeteriaLoading) return

        applyCachedCafeteria()

        viewModelScope.launch {
            _uiState.update {
                it.copy(
                    isCafeteriaLoading = true,
                    cafeteriaErrorMessage = null
                )
            }

            when (val result = cafeteriaService.fetchMenu()) {
                is CafeteriaResult.Success -> {
                    cafeteriaCacheStore.save(result.menu)
                    _uiState.update {
                        it.copy(
                            isCafeteriaLoading = false,
                            isCafeteriaFromCache = false,
                            mealDays = result.menu.mealDays,
                            mealPrices = result.menu.prices,
                            cafeteriaErrorMessage = if (result.menu.mealDays.isEmpty()) "Yemek listesi bulunamadı." else null
                        )
                    }
                }

                is CafeteriaResult.NetworkError -> {
                    _uiState.update {
                        it.copy(
                            isCafeteriaLoading = false,
                            cafeteriaErrorMessage = result.message
                        )
                    }
                }

                CafeteriaResult.ParseError -> {
                    _uiState.update {
                        it.copy(
                            isCafeteriaLoading = false,
                            cafeteriaErrorMessage = "Yemek listesi okunamadı. Daha sonra tekrar dene."
                        )
                    }
                }
            }
        }
    }

    fun updateAttendance(courseCode: String, hours: Int) {
        val studentId = _uiState.value.student?.studentId ?: return
        val nextHours = hours.coerceAtLeast(0)
        attendanceStore.save(studentId, courseCode, nextHours)
        _uiState.update {
            it.copy(
                attendanceRecords = it.attendanceRecords.toMutableMap().apply {
                    put(courseCode, nextHours)
                }
            )
        }
    }

    fun loadCampusBuildings() {
        if (_uiState.value.campusBuildings.isNotEmpty() || _uiState.value.isCampusMapLoading) return

        viewModelScope.launch {
            _uiState.update {
                it.copy(
                    isCampusMapLoading = true,
                    campusMapErrorMessage = null
                )
            }
            val buildings = campusMapStore.loadBuildings()
            _uiState.update {
                it.copy(
                    isCampusMapLoading = false,
                    campusBuildings = buildings,
                    campusMapErrorMessage = if (buildings.isEmpty()) "Kampüs haritası verisi okunamadı." else null
                )
            }
        }
    }

    fun fetchGrades(semesterValue: String? = _uiState.value.selectedSemesterValue) {
        if (_uiState.value.isGradesLoading) return

        val studentId = _uiState.value.student?.studentId
        if (studentId != null && semesterValue != null) {
            gradeCacheStore.load(studentId, semesterValue)?.let { cachedGrades ->
                _uiState.update {
                    it.copy(
                        courses = cachedGrades.courses,
                        semesters = cachedGrades.semesters,
                        selectedSemesterValue = cachedGrades.selectedSemesterValue,
                        isGradesFromCache = true
                    )
                }
            }
        }

        viewModelScope.launch {
            _uiState.update {
                it.copy(
                    isGradesLoading = true,
                    gradesErrorMessage = null,
                    gradeChangeMessage = null,
                    gradeChanges = emptyList(),
                    selectedSemesterValue = semesterValue ?: it.selectedSemesterValue
                )
            }

            when (val result = authService.fetchGrades(semesterValue)) {
                is GradesResult.Success -> {
                    val selectedSemesterValue = result.selectedSemesterValue
                    val oldCourses = if (studentId != null && selectedSemesterValue != null) {
                        gradeCacheStore.load(studentId, selectedSemesterValue)?.courses.orEmpty()
                    } else {
                        emptyList()
                    }
                    val gradeChanges = GradeChangeDetector.detectChanges(oldCourses, result.courses)

                    if (studentId != null && selectedSemesterValue != null) {
                        gradeCacheStore.save(
                            studentId = studentId,
                            selectedSemesterValue = selectedSemesterValue,
                            courses = result.courses,
                            semesters = result.semesters
                        )
                    }

                    _uiState.update {
                        it.copy(
                            isGradesLoading = false,
                            courses = result.courses,
                            semesters = result.semesters,
                            selectedSemesterValue = selectedSemesterValue,
                            isGradesFromCache = false,
                            gradeChanges = gradeChanges,
                            gradeChangeMessage = GradeChangeDetector.messageFor(gradeChanges).ifBlank { null },
                            gradesErrorMessage = if (result.courses.isEmpty()) "Bu dönem için not bilgisi bulunamadı." else null
                        )
                    }
                }

                is GradesResult.NetworkError -> {
                    _uiState.update {
                        it.copy(
                            isGradesLoading = false,
                            gradesErrorMessage = result.message
                        )
                    }
                }

                GradesResult.ParseError -> {
                    _uiState.update {
                        it.copy(
                            isGradesLoading = false,
                            gradesErrorMessage = "Not bilgileri okunamadı. Daha sonra tekrar dene."
                        )
                    }
                }
            }
        }
    }

    private fun restoreSavedSession() {
        val savedCredentials = credentialStore.load() ?: return
        _uiState.update {
            it.copy(
                studentNumber = savedCredentials.studentNumber,
                rememberMe = true,
                isLoading = true,
                errorMessage = null
            )
        }

        viewModelScope.launch {
            when (val result = authService.login(savedCredentials.studentNumber, savedCredentials.password)) {
                is AuthResult.Success -> {
                    _uiState.update {
                        it.copy(
                            isLoading = false,
                            password = "",
                            student = result.student
                        )
                    }
                    loadAuthenticatedDashboard(result.student.studentId)
                }

                AuthResult.InvalidCredentials -> {
                    credentialStore.clear()
                    _uiState.update {
                        it.copy(
                            isLoading = false,
                            errorMessage = "Kayıtlı oturum açılamadı. Lütfen tekrar giriş yap."
                        )
                    }
                }

                is AuthResult.NetworkError -> {
                    _uiState.update {
                        it.copy(
                            isLoading = false,
                            errorMessage = result.message
                        )
                    }
                }

                AuthResult.ParseError -> {
                    _uiState.update {
                        it.copy(
                            isLoading = false,
                            errorMessage = "Kayıtlı oturum doğrulanamadı. Lütfen tekrar dene."
                        )
                    }
                }
            }
        }
    }

    private fun applyLastCachedGrades(studentId: String) {
        val cachedGrades = gradeCacheStore.loadLast(studentId) ?: return
        _uiState.update {
            it.copy(
                courses = cachedGrades.courses,
                semesters = cachedGrades.semesters,
                selectedSemesterValue = cachedGrades.selectedSemesterValue,
                isGradesFromCache = true
            )
        }
    }

    private fun loadAuthenticatedDashboard(studentId: String) {
        applyLastCachedGrades(studentId)
        applyCachedExams(studentId)
        applyCachedSchedule(studentId)
        applyCachedTranscript(studentId)
        applyCachedAttendance(studentId)

        fetchGrades()
        fetchSchedule()
        fetchTranscript()
    }

    private fun applyCachedExams(studentId: String) {
        val exams = examCacheStore.load(studentId).sortedForDisplay()
        examReminderScheduler.rescheduleAll(exams)
        _uiState.update { it.copy(exams = exams) }
    }

    private fun applyCachedSchedule(studentId: String) {
        val scheduleItems = scheduleCacheStore.load(studentId).sortedForScheduleDisplay()
        if (scheduleItems.isNotEmpty()) {
            _uiState.update {
                it.copy(
                    scheduleItems = scheduleItems,
                    isScheduleFromCache = true
                )
            }
        }
    }

    private fun applyCachedTranscript(studentId: String) {
        transcriptCacheStore.load(studentId)?.let { transcript ->
            _uiState.update {
                it.copy(
                    transcript = transcript,
                    isTranscriptFromCache = true
                )
            }
        }
    }

    private fun applyCachedCafeteria() {
        cafeteriaCacheStore.load()?.let { menu ->
            _uiState.update {
                it.copy(
                    mealDays = menu.mealDays,
                    mealPrices = menu.prices,
                    isCafeteriaFromCache = true
                )
            }
        }
    }

    private fun applyCachedAttendance(studentId: String) {
        _uiState.update {
            it.copy(attendanceRecords = attendanceStore.loadAll(studentId))
        }
    }

    private fun List<ExamEvent>.sortedForDisplay(): List<ExamEvent> {
        return sortedWith(
            compareBy<ExamEvent> { it.sortTimeMillis ?: Long.MAX_VALUE }
                .thenBy { it.courseCode }
        )
    }

    private fun List<com.ati.portal.core.model.ScheduleItem>.sortedForScheduleDisplay(): List<com.ati.portal.core.model.ScheduleItem> {
        val dayOrder = listOf("Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar")
        return sortedWith(
            compareBy<com.ati.portal.core.model.ScheduleItem> { dayOrder.indexOf(it.day).takeIf { index -> index >= 0 } ?: Int.MAX_VALUE }
                .thenBy { it.timeBlock }
                .thenBy { it.courseCode }
        )
    }

    companion object {
        val Factory: ViewModelProvider.Factory = object : ViewModelProvider.Factory {
            @Suppress("UNCHECKED_CAST")
            override fun <T : ViewModel> create(modelClass: Class<T>, extras: androidx.lifecycle.viewmodel.CreationExtras): T {
                val application = checkNotNull(extras[APPLICATION_KEY])
                return AuthViewModel(
                    authService = PortalAuthService(),
                    cafeteriaService = CafeteriaService(),
                    credentialStore = SecureCredentialStore(application),
                    cafeteriaCacheStore = CafeteriaCacheStore(application),
                    attendanceStore = AttendanceStore(application),
                    campusMapStore = CampusMapStore(application),
                    gradeCacheStore = GradeCacheStore(application),
                    examCacheStore = ExamCacheStore(application),
                    scheduleCacheStore = ScheduleCacheStore(application),
                    transcriptCacheStore = TranscriptCacheStore(application),
                    examTextExtractor = ExamTextExtractor(application),
                    examReminderScheduler = ExamReminderScheduler(application),
                    backgroundRefreshScheduler = GradeBackgroundRefreshScheduler(application),
                    backgroundRefreshPreferences = BackgroundRefreshPreferences(application)
                ) as T
            }
        }
    }
}
