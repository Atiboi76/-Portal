package com.ati.portal.feature.auth

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.*
import androidx.compose.material.icons.filled.*
import androidx.compose.material.icons.outlined.History
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.core.content.ContextCompat
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.ati.portal.core.model.*
import com.ati.portal.ui.components.*
import com.ati.portal.ui.theme.CULightGreen
import com.ati.portal.ui.theme.CUGreen
import com.ati.portal.ui.theme.CubisTheme
import com.ati.portal.ui.theme.cubisReadableGreen

@Composable
fun LoginRoute(
    viewModel: AuthViewModel = viewModel(factory = AuthViewModel.Factory)
) {
    val uiState by viewModel.uiState.collectAsStateWithLifecycle()
    val context = LocalContext.current

    val notificationPermissionLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.RequestPermission(),
        onResult = { granted ->
            if (granted) {
                viewModel.enableBackgroundRefresh()
            }
        }
    )

    val examNotificationPermissionLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.RequestPermission(),
        onResult = {}
    )

    val examFileLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.OpenDocument(),
        onResult = { uri ->
            uri?.let(viewModel::importExamsFromFile)
        }
    )

    val examGalleryLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.PickVisualMedia(),
        onResult = { uri ->
            uri?.let(viewModel::importExamsFromFile)
        }
    )

    LoginScreen(
        uiState = uiState,
        onOpenDirectionsClick = { building ->
            building.center?.let { center ->
                val uri = Uri.parse("geo:${center.latitude},${center.longitude}?q=${center.latitude},${center.longitude}(${Uri.encode(building.name)})")
                val intent = Intent(Intent.ACTION_VIEW, uri)
                context.startActivity(intent)
            }
        },
        onStudentNumberChange = viewModel::onStudentNumberChange,
        onPasswordChange = viewModel::onPasswordChange,
        onRememberMeChange = viewModel::onRememberMeChange,
        onLoginClick = viewModel::login,
        onLogoutClick = viewModel::logout,
        onFetchGradesClick = viewModel::fetchGrades,
        onFetchScheduleClick = viewModel::fetchSchedule,
        onFetchTranscriptClick = viewModel::fetchTranscript,
        onFetchCafeteriaClick = viewModel::fetchCafeteria,
        onAttendanceChange = viewModel::updateAttendance,
        onSaveExam = { exam ->
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
            ) {
                examNotificationPermissionLauncher.launch(Manifest.permission.POST_NOTIFICATIONS)
            }
            viewModel.saveExam(exam)
        },
        onImportExamFileClick = {
            examFileLauncher.launch(arrayOf("application/pdf"))
        },
        onImportExamGalleryClick = {
            examGalleryLauncher.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))
        },
        onDeleteExam = viewModel::deleteExam,
        onClearExams = viewModel::clearExams,
        onEnableBackgroundRefreshClick = {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                notificationPermissionLauncher.launch(Manifest.permission.POST_NOTIFICATIONS)
            } else {
                viewModel.enableBackgroundRefresh()
            }
        },
        onDisableBackgroundRefreshClick = viewModel::disableBackgroundRefresh
    )
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun LoginScreen(
    uiState: AuthUiState,
    onOpenDirectionsClick: (CampusBuilding) -> Unit,
    onStudentNumberChange: (String) -> Unit,
    onPasswordChange: (String) -> Unit,
    onRememberMeChange: (Boolean) -> Unit,
    onLoginClick: () -> Unit,
    onLogoutClick: () -> Unit,
    onFetchGradesClick: (String?) -> Unit,
    onFetchScheduleClick: () -> Unit,
    onFetchTranscriptClick: () -> Unit,
    onFetchCafeteriaClick: () -> Unit,
    onAttendanceChange: (String, Int) -> Unit,
    onSaveExam: (ExamEvent) -> Unit,
    onImportExamFileClick: () -> Unit,
    onImportExamGalleryClick: () -> Unit,
    onDeleteExam: (String) -> Unit,
    onClearExams: () -> Unit,
    onEnableBackgroundRefreshClick: () -> Unit,
    onDisableBackgroundRefreshClick: () -> Unit
) {
    var showCafeteria by remember { mutableStateOf(false) }

    LaunchedEffect(showCafeteria, uiState.mealDays.isEmpty(), uiState.isCafeteriaLoading) {
        if (showCafeteria && uiState.mealDays.isEmpty() && !uiState.isCafeteriaLoading) {
            onFetchCafeteriaClick()
        }
    }

    if (showCafeteria) {
        Scaffold(
            topBar = {
                TopAppBar(
                    title = { Text("Yemekhane") },
                    navigationIcon = {
                        IconButton(onClick = { showCafeteria = false }) {
                            Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Geri")
                        }
                    }
                )
            }
        ) { innerPadding ->
            Column(modifier = Modifier.padding(innerPadding)) {
                CafeteriaSection(uiState = uiState, onFetch = onFetchCafeteriaClick)
            }
        }
        return
    }

    if (uiState.student == null) {
        CubisGradientBackground {
            LoginContent(
                uiState = uiState,
                onStudentNumberChange = onStudentNumberChange,
                onPasswordChange = onPasswordChange,
                onRememberMeChange = onRememberMeChange,
                onLoginClick = onLoginClick,
                onCafeteriaClick = { showCafeteria = true }
            )
        }
    } else {
        DashboardContent(
            uiState = uiState,
            onLogoutClick = onLogoutClick,
            onFetchGradesClick = onFetchGradesClick,
            onFetchScheduleClick = onFetchScheduleClick,
            onFetchTranscriptClick = onFetchTranscriptClick,
            onFetchCafeteriaClick = onFetchCafeteriaClick,
            onAttendanceChange = onAttendanceChange,
            onSaveExam = onSaveExam,
            onImportExamFileClick = onImportExamFileClick,
            onImportExamGalleryClick = onImportExamGalleryClick,
            onDeleteExam = onDeleteExam,
            onClearExams = onClearExams,
            onEnableBackgroundRefreshClick = onEnableBackgroundRefreshClick,
            onDisableBackgroundRefreshClick = onDisableBackgroundRefreshClick,
            onOpenDirectionsClick = onOpenDirectionsClick
        )
    }
}

@Composable
private fun LoginContent(
    uiState: AuthUiState,
    onStudentNumberChange: (String) -> Unit,
    onPasswordChange: (String) -> Unit,
    onRememberMeChange: (Boolean) -> Unit,
    onLoginClick: () -> Unit,
    onCafeteriaClick: () -> Unit
) {
    Box(
        modifier = Modifier
            .fillMaxSize()
            .statusBarsPadding(),
        contentAlignment = Alignment.Center
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .padding(24.dp)
                .verticalScroll(rememberScrollState()),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(20.dp)
        ) {
            // ... logo part ...
            Surface(
                modifier = Modifier.size(80.dp),
                shape = CircleShape,
                color = Color.White.copy(alpha = 0.9f)
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Text(
                        text = "ÇÜ",
                        style = MaterialTheme.typography.headlineLarge,
                        color = CUGreen
                    )
                }
            }

            Text(
                text = "Hoş Geldin",
                style = MaterialTheme.typography.displaySmall,
                color = MaterialTheme.colorScheme.onBackground
            )

            CubisCard(
                contentPadding = PaddingValues(24.dp)
            ) {
                Text(
                    text = "Giriş Yap",
                    style = MaterialTheme.typography.titleLarge,
                    color = MaterialTheme.colorScheme.onSurface
                )
                Text(
                    text = "Ders kayıt portalındaki hesabınla giriş yap.",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )

                Spacer(modifier = Modifier.height(8.dp))

                CubisTextField(
                    value = uiState.studentNumber,
                    onValueChange = onStudentNumberChange,
                    label = "Öğrenci numarası",
                    enabled = !uiState.isLoading,
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number)
                )

                CubisTextField(
                    value = uiState.password,
                    onValueChange = onPasswordChange,
                    label = "Şifre",
                    enabled = !uiState.isLoading,
                    visualTransformation = PasswordVisualTransformation()
                )

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Checkbox(
                        checked = uiState.rememberMe,
                        onCheckedChange = onRememberMeChange,
                        enabled = !uiState.isLoading,
                        colors = CheckboxDefaults.colors(checkedColor = MaterialTheme.colorScheme.primary)
                    )
                    Text(
                        text = "Beni hatırla",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurface
                    )
                }

                Spacer(modifier = Modifier.height(4.dp))

                CubisPrimaryButton(
                    text = "Giriş Yap",
                    onClick = onLoginClick,
                    isLoading = uiState.isLoading,
                    enabled = uiState.canSubmit,
                    icon = Icons.AutoMirrored.Filled.Login
                )
                
                uiState.errorMessage?.let { message ->
                    Text(
                        text = message,
                        color = MaterialTheme.colorScheme.error,
                        style = MaterialTheme.typography.bodySmall,
                        modifier = Modifier.padding(top = 8.dp)
                    )
                }
            }

            // Yemekhane Hızlı Erişim
            CubisCard(
                onClick = onCafeteriaClick,
                contentPadding = PaddingValues(16.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(16.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Surface(
                        modifier = Modifier.size(44.dp),
                        shape = CircleShape,
                        color = MaterialTheme.colorScheme.primary.copy(alpha = 0.1f)
                    ) {
                        Box(contentAlignment = Alignment.Center) {
                            Icon(Icons.Default.Restaurant, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                        }
                    }
                    Text(
                        text = "Yemekhane",
                        style = MaterialTheme.typography.titleMedium,
                        color = MaterialTheme.colorScheme.onSurface,
                        modifier = Modifier.weight(1f)
                    )
                    Icon(
                        Icons.AutoMirrored.Filled.KeyboardArrowRight,
                        contentDescription = null,
                        tint = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun DashboardContent(
    uiState: AuthUiState,
    onLogoutClick: () -> Unit,
    onFetchGradesClick: (String?) -> Unit,
    onFetchScheduleClick: () -> Unit,
    onFetchTranscriptClick: () -> Unit,
    onFetchCafeteriaClick: () -> Unit,
    onAttendanceChange: (String, Int) -> Unit,
    onSaveExam: (ExamEvent) -> Unit,
    onImportExamFileClick: () -> Unit,
    onImportExamGalleryClick: () -> Unit,
    onDeleteExam: (String) -> Unit,
    onClearExams: () -> Unit,
    onEnableBackgroundRefreshClick: () -> Unit,
    onDisableBackgroundRefreshClick: () -> Unit,
    onOpenDirectionsClick: (CampusBuilding) -> Unit
) {
    var selectedSection by remember { mutableStateOf(DashboardSection.Portal) }
    var showExamImportSheet by remember { mutableStateOf(false) }
    var manualExamDraft by remember { mutableStateOf<ExamEvent?>(null) }
    val isRefreshing = when (selectedSection) {
        DashboardSection.Portal -> uiState.isGradesLoading
        DashboardSection.Program -> uiState.isScheduleLoading
        DashboardSection.Transcript -> uiState.isTranscriptLoading
        else -> false
    }
    val refreshCurrentSection = {
        when (selectedSection) {
            DashboardSection.Portal -> onFetchGradesClick(uiState.selectedSemesterValue)
            DashboardSection.Program -> onFetchScheduleClick()
            DashboardSection.Transcript -> onFetchTranscriptClick()
            DashboardSection.Attendance, DashboardSection.Map -> Unit
        }
    }

    CubisGradientBackground {
        Box(modifier = Modifier.fillMaxSize()) {
            PullToRefreshBox(
                isRefreshing = isRefreshing,
                onRefresh = refreshCurrentSection,
                modifier = Modifier
                    .fillMaxSize()
                    .statusBarsPadding()
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .verticalScroll(rememberScrollState())
                    .padding(horizontal = 22.dp)
                    .padding(top = 34.dp, bottom = 118.dp),
                    verticalArrangement = Arrangement.spacedBy(18.dp)
                ) {
                    when (selectedSection) {
                        DashboardSection.Portal -> PortalSection(
                            uiState = uiState,
                            onLogoutClick = onLogoutClick,
                            onFetchGradesClick = onFetchGradesClick
                        )
                        DashboardSection.Program -> ScheduleSection(
                            uiState = uiState,
                            onFetchScheduleClick = onFetchScheduleClick,
                            onOpenExamImportClick = { showExamImportSheet = true }
                        )
                        DashboardSection.Attendance -> AttendanceSection(uiState, onAttendanceChange)
                        DashboardSection.Transcript -> TranscriptSection(uiState, onFetchTranscriptClick)
                        DashboardSection.Map -> MapSection(uiState, onOpenDirectionsClick)
                    }
                }
            }

            FloatingDashboardNavBar(
                selectedSection = selectedSection,
                onSectionSelected = { selectedSection = it },
                modifier = Modifier
                    .align(Alignment.BottomCenter)
                    .navigationBarsPadding()
                    .padding(horizontal = 20.dp, vertical = 14.dp)
            )
        }
    }

    if (showExamImportSheet) {
        ExamImportDialog(
            onDismiss = { showExamImportSheet = false },
            onImportFile = {
                showExamImportSheet = false
                onImportExamFileClick()
            },
            onImportGallery = {
                showExamImportSheet = false
                onImportExamGalleryClick()
            },
            onManualEntry = {
                showExamImportSheet = false
                manualExamDraft =
                    ExamEvent(
                        id = java.util.UUID.randomUUID().toString(),
                        courseName = "",
                        courseCode = "",
                        date = "",
                        time = "",
                        location = "",
                        examType = ExamEvent.ExamType.OTHER
                    )
            }
        )
    }

    manualExamDraft?.let { exam ->
        ExamEditorDialog(
            exam = exam,
            courses = uiState.courses,
            onDismiss = { manualExamDraft = null },
            onSave = {
                onSaveExam(it)
                manualExamDraft = null
            }
        )
    }
}

private enum class DashboardSection(val label: String) {
    Portal("Portal"),
    Program("Program"),
    Attendance("Devamsızlık"),
    Transcript("Transkript"),
    Map("Harita")
}

@Composable
private fun FloatingDashboardNavBar(
    selectedSection: DashboardSection,
    onSectionSelected: (DashboardSection) -> Unit,
    modifier: Modifier = Modifier
) {
    val sections = listOf(
        DashboardSection.Portal,
        DashboardSection.Program,
        DashboardSection.Attendance,
        DashboardSection.Transcript,
        DashboardSection.Map
    )

    Surface(
        modifier = modifier.fillMaxWidth(),
        shape = RoundedCornerShape(32.dp),
        color = MaterialTheme.colorScheme.surface.copy(alpha = 0.74f),
        border = BorderStroke(0.8.dp, Color.White.copy(alpha = if (isSystemInDarkTheme()) 0.14f else 0.36f)),
        tonalElevation = 0.dp,
        shadowElevation = 14.dp
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .height(82.dp)
                .padding(horizontal = 8.dp, vertical = 8.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            sections.forEach { section ->
                FloatingDashboardNavItem(
                    section = section,
                    selected = section == selectedSection,
                    onClick = { onSectionSelected(section) },
                    modifier = Modifier.weight(1f)
                )
            }
        }
    }
}

@Composable
private fun FloatingDashboardNavItem(
    section: DashboardSection,
    selected: Boolean,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    val icon = when (section) {
        DashboardSection.Portal -> Icons.Default.School
        DashboardSection.Program -> Icons.Default.CalendarToday
        DashboardSection.Attendance -> Icons.Outlined.History
        DashboardSection.Transcript -> Icons.AutoMirrored.Filled.Article
        DashboardSection.Map -> Icons.Default.Map
    }
    val tint = if (selected) cubisReadableGreen() else MaterialTheme.colorScheme.onSurface

    Surface(
        onClick = onClick,
        modifier = modifier.fillMaxHeight(),
        shape = RoundedCornerShape(24.dp),
        color = Color.Transparent
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(vertical = 4.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(3.dp, Alignment.CenterVertically)
        ) {
            Surface(
                shape = CircleShape,
                color = Color.Transparent,
                border = if (selected) BorderStroke(1.4.dp, tint.copy(alpha = 0.82f)) else null,
                modifier = Modifier.size(32.dp)
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Icon(icon, contentDescription = section.label, tint = tint, modifier = Modifier.size(20.dp))
                }
            }
            Text(
                text = section.label,
                style = MaterialTheme.typography.labelSmall.copy(
                    fontSize = 10.sp,
                    lineHeight = 12.sp,
                    fontWeight = FontWeight.Normal
                ),
                modifier = Modifier.height(14.dp),
                color = tint,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
        }
    }
}

@Composable
private fun DashboardTitle(
    title: String,
    subtitle: String? = null,
    trailing: @Composable (() -> Unit)? = null
) {
    Column(verticalArrangement = Arrangement.spacedBy(18.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                text = title,
                modifier = Modifier.weight(1f),
                style = MaterialTheme.typography.displaySmall,
                color = MaterialTheme.colorScheme.onBackground,
                fontWeight = FontWeight.ExtraBold
            )
            trailing?.invoke()
        }
        subtitle?.let {
            Text(
                text = it,
                modifier = Modifier.padding(horizontal = 28.dp),
                style = MaterialTheme.typography.titleMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
        }
    }
}

@Composable
private fun PortalSection(
    uiState: AuthUiState,
    onLogoutClick: () -> Unit,
    onFetchGradesClick: (String?) -> Unit
) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.spacedBy(14.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(
            text = "Öğrenci Portalı",
            modifier = Modifier.weight(1f),
            style = MaterialTheme.typography.headlineSmall,
            color = MaterialTheme.colorScheme.onBackground,
            fontWeight = FontWeight.Light
        )
        Surface(
            onClick = onLogoutClick,
            shape = RoundedCornerShape(22.dp),
            color = MaterialTheme.colorScheme.surface.copy(alpha = 0.72f),
            border = BorderStroke(0.8.dp, Color.White.copy(alpha = if (isSystemInDarkTheme()) 0.12f else 0.34f))
        ) {
            Text(
                text = "Çıkış Yap",
                modifier = Modifier.padding(horizontal = 16.dp, vertical = 9.dp),
                style = MaterialTheme.typography.titleSmall,
                color = MaterialTheme.colorScheme.error
            )
        }
    }

    uiState.student?.let { StudentSummaryCard(student = it) }

    GradesSection(
        uiState = uiState,
        onFetchGradesClick = onFetchGradesClick
    )
}

@Composable
private fun StudentSummaryCard(student: Student) {
    CubisCard(contentPadding = PaddingValues(horizontal = 18.dp, vertical = 16.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(16.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            CubisAvatar(letter = student.name.firstOrNull() ?: 'U', size = 56.dp)
            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(4.dp)
            ) {
                Text(
                    text = student.name.uppercase(),
                    style = MaterialTheme.typography.titleMedium,
                    color = MaterialTheme.colorScheme.onSurface,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    fontWeight = FontWeight.Medium
                )
                Text(
                    text = student.department.ifBlank { student.faculty }.uppercase(),
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                    fontWeight = FontWeight.Normal
                )
            }
            Column(horizontalAlignment = Alignment.End) {
                Text(
                    text = "GANO",
                    style = MaterialTheme.typography.labelLarge,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Text(
                    text = student.gpa.ifBlank { "-" },
                    style = MaterialTheme.typography.headlineMedium,
                    color = MaterialTheme.colorScheme.primary,
                    fontWeight = FontWeight.Light
                )
            }
        }
    }
}

@Composable
private fun GradesSection(
    uiState: AuthUiState,
    onFetchGradesClick: (String?) -> Unit
) {
    var semestersExpanded by remember { mutableStateOf(false) }
    val selectedSemesterLabel = uiState.semesters.find { it.isSelected }?.label
        ?: uiState.semesters.firstOrNull { it.value == uiState.selectedSemesterValue }?.label
        ?: "Derslerim"

    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column(modifier = Modifier.weight(1f)) {
            Text(
                text = selectedSemesterLabel,
                style = MaterialTheme.typography.headlineSmall,
                color = MaterialTheme.colorScheme.onBackground,
                fontWeight = FontWeight.Medium,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
            if (uiState.isGradesFromCache) {
                Text(
                    text = "Önbellekten gösteriliyor",
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
        if (uiState.semesters.isNotEmpty()) {
            Box {
                SemesterPickerPill(
                    text = "Dönem",
                    onClick = { semestersExpanded = true },
                    modifier = Modifier.widthIn(min = 124.dp)
                )
                DropdownMenu(
                    expanded = semestersExpanded,
                    onDismissRequest = { semestersExpanded = false }
                ) {
                    uiState.semesters.forEach { semester ->
                        DropdownMenuItem(
                            text = { Text(text = semester.label) },
                            onClick = {
                                onFetchGradesClick(semester.value)
                                semestersExpanded = false
                            }
                        )
                    }
                }
            }
        }
    }

    uiState.gradeChangeMessage?.let { message ->
        CubisCard(
            modifier = Modifier.padding(vertical = 4.dp)
        ) {
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Icon(Icons.Default.Info, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                Text(text = message, style = MaterialTheme.typography.bodyMedium)
            }
        }
    }

    uiState.courses.forEach { course ->
        CourseCard(course = course)
    }
}

@Composable
private fun SemesterPickerPill(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    Surface(
        onClick = onClick,
        modifier = modifier.height(42.dp),
        shape = RoundedCornerShape(21.dp),
        color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.70f),
        border = BorderStroke(0.8.dp, Color.White.copy(alpha = if (isSystemInDarkTheme()) 0.12f else 0.34f))
    ) {
        Row(
            modifier = Modifier.padding(horizontal = 14.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Icon(Icons.Default.CalendarToday, contentDescription = null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(18.dp))
            Text(
                text = text,
                style = MaterialTheme.typography.titleSmall,
                color = MaterialTheme.colorScheme.onSurface,
                maxLines = 1
            )
        }
    }
}

@Composable
private fun CourseCard(course: Course) {
    var showTotalScore by remember(course.code, course.totalScore) { mutableStateOf(false) }
    val totalScore = course.totalScore.orEmpty()
    val gradeLabel = if (showTotalScore && totalScore.isNotBlank()) "Başarı" else "Harf"
    val gradeValue = if (showTotalScore && totalScore.isNotBlank()) totalScore else course.letterGrade.ifBlank { "-" }
    val gradeColor = if (showTotalScore && totalScore.isNotBlank()) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.primary

    CubisCard(contentPadding = PaddingValues(18.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.Top
        ) {
            Text(
                text = course.name,
                modifier = Modifier.weight(1f),
                style = MaterialTheme.typography.titleLarge,
                color = MaterialTheme.colorScheme.onSurface,
                fontWeight = FontWeight.Light,
                lineHeight = MaterialTheme.typography.titleLarge.lineHeight,
                overflow = TextOverflow.Ellipsis
            )
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
                Surface(
                    shape = CircleShape,
                    color = MaterialTheme.colorScheme.primary.copy(alpha = 0.14f)
                ) {
                    Icon(
                        Icons.Default.BarChart,
                        contentDescription = null,
                        modifier = Modifier.padding(7.dp).size(16.dp),
                        tint = MaterialTheme.colorScheme.primary
                    )
                }
                CubisPill(text = course.code)
            }
        }

        HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.45f))

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.Bottom
        ) {
            Row(
                modifier = Modifier.weight(1f).horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(24.dp)
            ) {
                course.scoreItems().forEach { item ->
                    ScoreColumn(item = item)
                }
            }
            Surface(
                onClick = {
                    if (totalScore.isNotBlank()) showTotalScore = !showTotalScore
                },
                shape = RoundedCornerShape(12.dp),
                color = Color.Transparent
            ) {
                Column(
                    modifier = Modifier.padding(start = 10.dp, top = 4.dp, bottom = 4.dp),
                    horizontalAlignment = Alignment.End,
                    verticalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Text(
                        text = gradeLabel,
                        style = MaterialTheme.typography.bodyLarge,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Text(
                        text = gradeValue,
                        style = MaterialTheme.typography.titleLarge,
                        color = gradeColor,
                        fontWeight = FontWeight.Normal
                    )
                }
            }
        }

        if (course.detailsPath != null) {
            Surface(
                shape = RoundedCornerShape(14.dp),
                color = MaterialTheme.colorScheme.primary.copy(alpha = 0.12f),
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.primary.copy(alpha = 0.26f))
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 14.dp, vertical = 12.dp),
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Icon(Icons.Default.Folder, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                    Text(
                        text = "Ders Dokümanları",
                        modifier = Modifier.weight(1f),
                        style = MaterialTheme.typography.titleSmall,
                        color = MaterialTheme.colorScheme.primary,
                        maxLines = 1
                    )
                    Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                }
            }
        }
    }
}

@Composable
private fun ScoreColumn(item: ScoreItem) {
    var showContribution by remember(item) { mutableStateOf(false) }
    val weightedScore = item.weightedScoreText()
    val hasWeightedScore = weightedScore != null
    val scoreText = if (showContribution && hasWeightedScore) weightedScore.orEmpty() else item.score.ifBlank { "-" }

    Surface(
        onClick = { if (hasWeightedScore) showContribution = !showContribution },
        shape = RoundedCornerShape(10.dp),
        color = Color.Transparent
    ) {
        Column(
            modifier = Modifier.padding(vertical = 2.dp),
            verticalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            Text(
                text = item.label,
                style = MaterialTheme.typography.bodyLarge,
                color = MaterialTheme.colorScheme.onSurfaceVariant
            )
            Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(3.dp)) {
                Text(
                    text = scoreText,
                    style = MaterialTheme.typography.titleLarge,
                    color = if (showContribution && hasWeightedScore) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurface,
                    fontWeight = FontWeight.Normal
                )
                if (showContribution && hasWeightedScore) {
                    Text(
                        text = "katkı",
                        style = MaterialTheme.typography.labelSmall,
                        color = MaterialTheme.colorScheme.primary
                    )
                }
            }
        }
    }
}

@Composable
private fun AttendanceSection(uiState: AuthUiState, onAttendanceChange: (String, Int) -> Unit) {
    DashboardTitle(
        title = "Devamsızlık Takibi",
        subtitle = "Ders devamsızlıklarınızı buradan manuel olarak takip edebilirsiniz. Sınır genellikle 4 veya 8 haftadır."
    )
    uiState.courses.forEach { course ->
        val absentHours = uiState.attendanceRecords[course.code] ?: 0
        AttendanceCard(course, absentHours) { newHours ->
            onAttendanceChange(course.code, newHours)
        }
    }
}

@Composable
private fun AttendanceCard(course: Course, absentHours: Int, onAbsentHoursChange: (Int) -> Unit) {
    val maxHours = 15
    CubisCard(contentPadding = PaddingValues(24.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.Top
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = course.name,
                    style = MaterialTheme.typography.titleLarge,
                    color = MaterialTheme.colorScheme.onSurface
                )
            }
            CubisPill(text = course.code)
        }
        HorizontalDivider(color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.42f))
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(
                    text = "Devamsız Saat",
                    style = MaterialTheme.typography.titleMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(
                        text = absentHours.toString(),
                        style = MaterialTheme.typography.headlineMedium,
                        color = if (absentHours > maxHours - 3) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.primary,
                        fontWeight = FontWeight.ExtraBold
                    )
                    Text(
                        text = "/ $maxHours",
                        style = MaterialTheme.typography.titleMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }
            }
            Row(horizontalArrangement = Arrangement.spacedBy(18.dp)) {
                RoundCounterButton(
                    text = "-",
                    tint = MaterialTheme.colorScheme.error,
                    enabled = absentHours > 0,
                    onClick = { onAbsentHoursChange(absentHours - 1) }
                )
                RoundCounterButton(
                    text = "+",
                    tint = MaterialTheme.colorScheme.primary,
                    onClick = { onAbsentHoursChange(absentHours + 1) }
                )
            }
        }
    }
}

@Composable
private fun RoundCounterButton(
    text: String,
    tint: Color,
    enabled: Boolean = true,
    onClick: () -> Unit
) {
    Surface(
        onClick = onClick,
        enabled = enabled,
        modifier = Modifier.size(58.dp),
        shape = CircleShape,
        color = tint.copy(alpha = if (enabled) 0.92f else 0.24f)
    ) {
        Box(contentAlignment = Alignment.Center) {
            Text(
                text = text,
                style = MaterialTheme.typography.headlineMedium,
                color = Color.White,
                fontWeight = FontWeight.ExtraBold
            )
        }
    }
}

@Composable
private fun ScheduleSection(
    uiState: AuthUiState,
    onFetchScheduleClick: () -> Unit,
    onOpenExamImportClick: () -> Unit
) {
    val days = listOf("Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma")
    var selectedDay by remember { mutableStateOf(days.firstOrNull { day -> uiState.scheduleItems.any { it.day == day } } ?: "Cuma") }
    val itemsForDay = uiState.scheduleItems.filter { it.day == selectedDay }

    LaunchedEffect(uiState.scheduleItems) {
        if (uiState.scheduleItems.isNotEmpty() && uiState.scheduleItems.none { it.day == selectedDay }) {
            selectedDay = days.firstOrNull { day -> uiState.scheduleItems.any { it.day == day } }
                ?: uiState.scheduleItems.first().day
        }
    }

    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(
            text = "Ders Programı",
            style = MaterialTheme.typography.displaySmall,
            color = MaterialTheme.colorScheme.onBackground,
            fontWeight = FontWeight.ExtraBold
        )
        Surface(
            onClick = onOpenExamImportClick,
            shape = RoundedCornerShape(26.dp),
            color = MaterialTheme.colorScheme.surface.copy(alpha = 0.88f),
            contentColor = MaterialTheme.colorScheme.onSurface,
            border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f))
        ) {
            Row(
                modifier = Modifier.padding(horizontal = 14.dp, vertical = 10.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Icon(Icons.Default.Plagiarism, contentDescription = null, tint = MaterialTheme.colorScheme.onSurface)
                Text(
                    text = "Sınav Takvimi",
                    style = MaterialTheme.typography.titleSmall,
                    color = MaterialTheme.colorScheme.onSurface
                )
            }
        }
    }

    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.End
    ) {
        IconButton(onClick = onFetchScheduleClick, enabled = !uiState.isScheduleLoading) {
            if (uiState.isScheduleLoading) {
                CircularProgressIndicator(modifier = Modifier.size(20.dp), strokeWidth = 2.dp)
            } else {
                Icon(Icons.Default.Refresh, contentDescription = "Yenile")
            }
        }
    }

    if (uiState.isScheduleFromCache) {
        Text(text = "Önbellekten gösteriliyor", style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }

    Surface(
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(28.dp),
        color = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.72f)
    ) {
        Row(
            modifier = Modifier.padding(4.dp),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            days.forEach { day ->
                Surface(
                    onClick = { selectedDay = day },
                    modifier = Modifier.weight(1f),
                    shape = RoundedCornerShape(24.dp),
                    color = if (day == selectedDay) MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.42f) else Color.Transparent
                ) {
                    Text(
                        text = day,
                        modifier = Modifier.padding(vertical = 10.dp),
                        style = MaterialTheme.typography.titleMedium,
                        color = MaterialTheme.colorScheme.onSurface,
                        textAlign = TextAlign.Center,
                        maxLines = 1
                    )
                }
            }
        }
    }

    if (itemsForDay.isEmpty()) {
        EmptyStateCard(
            icon = Icons.Default.CalendarToday,
            title = "$selectedDay için ders bulunamadı",
            message = "Programı yenileyerek güncel dersleri getirebilirsiniz."
        )
    } else {
        itemsForDay.forEach { item ->
            ScheduleCard(item)
        }
    }
}

@Composable
private fun ScheduleCard(item: ScheduleItem) {
    val times = item.timeBlock.split("-").map { it.trim() }
    CubisCard(contentPadding = PaddingValues(24.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(22.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(modifier = Modifier.width(78.dp), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text(
                    text = times.getOrNull(0) ?: item.timeBlock,
                    style = MaterialTheme.typography.headlineSmall,
                    color = MaterialTheme.colorScheme.primary,
                    fontWeight = FontWeight.ExtraBold
                )
                Text(
                    text = times.getOrNull(1).orEmpty(),
                    style = MaterialTheme.typography.titleMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
            VerticalDivider(
                modifier = Modifier.height(86.dp),
                color = MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.42f)
            )
            Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.Top
                ) {
                    Text(
                        text = item.courseName,
                        modifier = Modifier.weight(1f),
                        style = MaterialTheme.typography.headlineSmall,
                        color = MaterialTheme.colorScheme.onSurface
                    )
                    CubisPill(text = item.courseCode)
                }
                if (item.room.isNotBlank()) {
                    CubisPill(text = item.room, tint = MaterialTheme.colorScheme.onSurfaceVariant, icon = Icons.Default.PinDrop)
                }
            }
        }
    }
}

@Composable
private fun ExamsSection(
    uiState: AuthUiState,
    onSaveExam: (ExamEvent) -> Unit,
    onImportFile: () -> Unit,
    onImportGallery: () -> Unit,
    onDelete: (String) -> Unit,
    onClear: () -> Unit
) {
    var showEditor by remember { mutableStateOf<ExamEvent?>(null) }

    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Text(text = "Sınav Takvimi", style = MaterialTheme.typography.titleLarge)
        IconButton(onClick = onClear) {
            Icon(Icons.Default.DeleteSweep, contentDescription = "Temizle", tint = MaterialTheme.colorScheme.error)
        }
    }

    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        CubisSecondaryButton(
            text = "PDF Yükle",
            onClick = onImportFile,
            modifier = Modifier.weight(1f),
            icon = Icons.Default.UploadFile
        )
        CubisSecondaryButton(
            text = "Galeri",
            onClick = onImportGallery,
            modifier = Modifier.weight(1f),
            icon = Icons.Default.PhotoLibrary
        )
    }
    
    CubisPrimaryButton(
        text = "Sınav Ekle",
        onClick = { 
            showEditor = ExamEvent(
                id = java.util.UUID.randomUUID().toString(),
                courseName = "",
                courseCode = "",
                date = "",
                time = "",
                location = "",
                examType = ExamEvent.ExamType.OTHER
            ) 
        },
        icon = Icons.Default.Add
    )

    uiState.exams.forEach { exam ->
        ExamCard(exam, onEdit = { showEditor = exam }, onDelete = { onDelete(exam.id) })
    }

    showEditor?.let { exam ->
        ExamEditorDialog(
            exam = exam,
            courses = uiState.courses,
            onDismiss = { showEditor = null },
            onSave = { onSaveExam(it); showEditor = null }
        )
    }
}

@Composable
private fun ExamCard(exam: ExamEvent, onEdit: () -> Unit, onDelete: () -> Unit) {
    CubisCard {
        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            CubisPill(text = exam.examType.label)
            Text(text = exam.courseCode, style = MaterialTheme.typography.labelSmall)
        }
        Text(text = exam.courseName, style = MaterialTheme.typography.titleMedium)
        Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Icon(Icons.Default.Event, null, Modifier.size(14.dp), MaterialTheme.colorScheme.onSurfaceVariant)
                Text(text = exam.formattedDate, style = MaterialTheme.typography.bodySmall)
            }
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Icon(Icons.Default.Schedule, null, Modifier.size(14.dp), MaterialTheme.colorScheme.onSurfaceVariant)
                Text(text = exam.time, style = MaterialTheme.typography.bodySmall)
            }
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Icon(Icons.Default.Place, null, Modifier.size(14.dp), MaterialTheme.colorScheme.onSurfaceVariant)
                Text(text = exam.location, style = MaterialTheme.typography.bodySmall)
            }
        }
        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.End) {
            TextButton(onClick = onDelete) { Text("Sil", color = MaterialTheme.colorScheme.error) }
            TextButton(onClick = onEdit) { Text("Düzenle", color = MaterialTheme.colorScheme.primary) }
        }
    }
}

@Composable
private fun TranscriptSection(uiState: AuthUiState, onFetch: () -> Unit) {
    val accent = cubisReadableGreen()
    DashboardTitle(
        title = "Akademik Transkript",
        trailing = {
            IconButton(onClick = onFetch, enabled = !uiState.isTranscriptLoading) {
                if (uiState.isTranscriptLoading) {
                    CircularProgressIndicator(modifier = Modifier.size(20.dp), strokeWidth = 2.dp)
                } else {
                    Icon(Icons.Default.Refresh, contentDescription = "Yenile")
                }
            }
        }
    )

    if (uiState.isTranscriptFromCache) {
        Text("Önbellekten gösteriliyor", style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
    }

    uiState.transcript?.let { transcript ->
        CubisCard(contentPadding = PaddingValues(26.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(
                        text = "Genel Not Ortalaması",
                        style = MaterialTheme.typography.titleMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                    Text(
                        text = transcript.overallGpa,
                        style = MaterialTheme.typography.displaySmall,
                        color = accent,
                        fontWeight = FontWeight.ExtraBold
                    )
                }
                Surface(
                    modifier = Modifier.size(82.dp),
                    shape = CircleShape,
                    color = MaterialTheme.colorScheme.primary.copy(alpha = 0.12f)
                ) {
                    Box(contentAlignment = Alignment.Center) {
                        Icon(Icons.Default.School, contentDescription = null, tint = accent, modifier = Modifier.size(42.dp))
                    }
                }
            }
        }
        transcript.semesters.forEach { semester ->
            TranscriptSemesterItem(semester)
        }
    } ?: EmptyStateCard(
        icon = Icons.AutoMirrored.Filled.Article,
        title = "Transkript henüz yüklenmedi",
        message = "Güncel transkript verisini almak için yenileyin."
    )
}

@Composable
private fun TranscriptSemesterItem(semester: TranscriptSemester) {
    var expanded by remember { mutableStateOf(false) }
    val accent = cubisReadableGreen()
    CubisCard(contentPadding = PaddingValues(horizontal = 24.dp, vertical = 18.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.CenterVertically
        ) {
            Text(
                text = semester.name,
                modifier = Modifier.weight(1f),
                style = MaterialTheme.typography.headlineSmall,
                color = accent,
                fontWeight = FontWeight.ExtraBold
            )
            CubisPill(text = "Σ  Top AKTS: ${semester.totalEcts}", tint = accent)
            IconButton(onClick = { expanded = !expanded }) {
                Icon(
                    if (expanded) Icons.Default.ExpandLess else Icons.Default.ExpandMore,
                    contentDescription = null,
                    tint = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
        AnimatedVisibility(visible = expanded) {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                semester.courses.forEach { course ->
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                text = course.name,
                                style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurface
                            )
                            Text(
                                text = course.code,
                                style = MaterialTheme.typography.labelSmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                        Text(text = course.grade, style = MaterialTheme.typography.titleSmall, fontWeight = FontWeight.Bold, color = accent)
                    }
                }
            }
        }
    }
}

@Composable
private fun CafeteriaSection(uiState: AuthUiState, onFetch: () -> Unit) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column {
            Text(text = "Yemekhane", style = MaterialTheme.typography.titleLarge)
            if (uiState.isCafeteriaFromCache) Text("Önbellekten", style = MaterialTheme.typography.labelSmall)
        }
        CubisSecondaryButton("Yenile", onFetch, Modifier.width(100.dp), isLoading = uiState.isCafeteriaLoading, icon = Icons.Default.Refresh)
    }

    uiState.mealDays.forEach { day ->
        CubisCard {
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                Text(text = day.dayName, style = MaterialTheme.typography.titleSmall, color = MaterialTheme.colorScheme.primary)
                Text(text = day.totalCalories, style = MaterialTheme.typography.labelSmall)
            }
            day.meals.forEach { meal ->
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    Text(text = meal.name, style = MaterialTheme.typography.bodySmall, modifier = Modifier.weight(1f))
                    Text(text = meal.calories, style = MaterialTheme.typography.labelSmall)
                }
            }
        }
    }
}

@Composable
private fun MapSection(uiState: AuthUiState, onDirections: (CampusBuilding) -> Unit) {
    var query by remember { mutableStateOf("") }
    DashboardTitle(title = "Kampüs Haritası")
    CubisTextField(value = query, onValueChange = { query = it }, label = "Bina Ara...")
    
    val filtered = uiState.campusBuildings.filter { it.name.contains(query, ignoreCase = true) }.take(10)
    filtered.forEach { building ->
        CubisCard(contentPadding = PaddingValues(20.dp)) {
            Text(
                text = building.name,
                style = MaterialTheme.typography.titleLarge,
                color = MaterialTheme.colorScheme.onSurface
            )
            CubisPrimaryButton("Yol Tarifi", { onDirections(building) }, icon = Icons.Default.Directions)
        }
    }
}


@Composable
private fun EmptyStateCard(
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    title: String,
    message: String
) {
    CubisCard(contentPadding = PaddingValues(28.dp)) {
        Column(
            modifier = Modifier.fillMaxWidth(),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Surface(
                modifier = Modifier.size(74.dp),
                shape = CircleShape,
                color = MaterialTheme.colorScheme.primary.copy(alpha = 0.12f)
            ) {
                Box(contentAlignment = Alignment.Center) {
                    Icon(icon, contentDescription = null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(36.dp))
                }
            }
            Text(text = title, style = MaterialTheme.typography.titleLarge, textAlign = TextAlign.Center)
            Text(
                text = message,
                style = MaterialTheme.typography.bodyMedium,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
                textAlign = TextAlign.Center
            )
        }
    }
}

@Composable
private fun ExamImportDialog(
    onDismiss: () -> Unit,
    onImportFile: () -> Unit,
    onImportGallery: () -> Unit,
    onManualEntry: () -> Unit
) {
    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(usePlatformDefaultWidth = false)
    ) {
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 0.dp, vertical = 24.dp),
            contentAlignment = Alignment.Center
        ) {
            Surface(
                modifier = Modifier
                    .fillMaxWidth()
                    .fillMaxHeight(),
                shape = RoundedCornerShape(38.dp),
                color = MaterialTheme.colorScheme.surface,
                border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.45f))
            ) {
                Box(modifier = Modifier.fillMaxSize()) {
                    Surface(
                        onClick = onDismiss,
                        modifier = Modifier
                            .align(Alignment.TopEnd)
                            .padding(28.dp),
                        shape = RoundedCornerShape(24.dp),
                        color = Color.Transparent,
                        border = BorderStroke(1.dp, MaterialTheme.colorScheme.outlineVariant.copy(alpha = 0.55f))
                    ) {
                        Text(
                            text = "Kapat",
                            modifier = Modifier.padding(horizontal = 20.dp, vertical = 10.dp),
                            style = MaterialTheme.typography.titleMedium,
                            color = MaterialTheme.colorScheme.onSurface
                        )
                    }

                    Column(
                        modifier = Modifier
                            .align(Alignment.Center)
                            .fillMaxWidth()
                            .padding(horizontal = 26.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(24.dp)
                    ) {
                        Surface(
                            modifier = Modifier.size(116.dp),
                            shape = CircleShape,
                            color = MaterialTheme.colorScheme.primary.copy(alpha = 0.12f)
                        ) {
                            Box(contentAlignment = Alignment.Center) {
                                Icon(Icons.Default.Plagiarism, contentDescription = null, tint = MaterialTheme.colorScheme.primary, modifier = Modifier.size(64.dp))
                            }
                        }
                        Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(10.dp)) {
                            Text(
                                text = "Sınav Takviminizi Yükleyin",
                                style = MaterialTheme.typography.headlineMedium,
                                color = MaterialTheme.colorScheme.onSurface,
                                textAlign = TextAlign.Center,
                                fontWeight = FontWeight.ExtraBold
                            )
                            Text(
                                text = "Üniversite tarafından paylaşılan PDF takvimini veya takvim ekran görüntüsünü seçerek derslerinizin sınav tarihlerini otomatik olarak ayıklayabilirsiniz.",
                                style = MaterialTheme.typography.titleMedium,
                                color = MaterialTheme.colorScheme.onSurfaceVariant,
                                textAlign = TextAlign.Center
                            )
                        }
                        CubisPrimaryButton(
                            text = "Dosyalardan Seç",
                            onClick = onImportFile,
                            icon = Icons.Default.Folder
                        )
                        CubisSecondaryButton(
                            text = "Fotoğraflardan Seç",
                            onClick = onImportGallery,
                            icon = Icons.Default.PhotoLibrary
                        )
                        Surface(
                            onClick = onManualEntry,
                            modifier = Modifier.fillMaxWidth().height(56.dp),
                            shape = RoundedCornerShape(14.dp),
                            color = MaterialTheme.colorScheme.primary.copy(alpha = 0.12f)
                        ) {
                            Row(
                                modifier = Modifier.fillMaxSize(),
                                horizontalArrangement = Arrangement.Center,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Icon(Icons.Default.Edit, contentDescription = null, tint = MaterialTheme.colorScheme.primary)
                                Spacer(modifier = Modifier.width(10.dp))
                                Text("Manuel Giriş", style = MaterialTheme.typography.titleMedium, color = MaterialTheme.colorScheme.primary)
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun ExamEditorDialog(exam: ExamEvent, courses: List<Course>, onDismiss: () -> Unit, onSave: (ExamEvent) -> Unit) {
    var courseName by remember(exam.id) { mutableStateOf(exam.courseName) }
    var courseCode by remember(exam.id) { mutableStateOf(exam.courseCode) }
    var date by remember(exam.id) { mutableStateOf(exam.date) }
    var time by remember(exam.id) { mutableStateOf(exam.time) }
    var location by remember(exam.id) { mutableStateOf(exam.location) }
    var examType by remember(exam.id) { mutableStateOf(exam.examType) }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("Sınav Düzenle") },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.verticalScroll(rememberScrollState())) {
                CubisTextField(courseCode, { courseCode = it }, "Ders Kodu")
                CubisTextField(courseName, { courseName = it }, "Ders Adı")
                CubisTextField(date, { date = it }, "Tarih")
                CubisTextField(time, { time = it }, "Saat")
                CubisTextField(location, { location = it }, "Yer")
            }
        },
        confirmButton = {
            CubisPrimaryButton("Kaydet", { 
                onSave(exam.copy(courseName = courseName, courseCode = courseCode, date = date, time = time, location = location, examType = examType))
            }, modifier = Modifier.width(100.dp))
        },
        dismissButton = {
            TextButton(onDismiss) { Text("İptal") }
        }
    )
}

private data class ScoreItem(val label: String, val score: String, val contribution: String? = null)
private fun ScoreItem.weightedScoreText(): String? {
    val rawScore = score.toNumericValue() ?: return null
    val rawContribution = contribution?.toNumericValue() ?: return null
    if (rawScore < 0.0 || rawContribution <= 0.0) return null

    val contributionPercent = if (rawContribution <= 1.0) rawContribution * 100.0 else rawContribution
    return (rawScore * contributionPercent / 100.0).formatScore()
}

private fun String.toNumericValue(): Double? {
    val match = Regex("""-?\d+(?:[.,]\d+)?""").find(this) ?: return null
    return match.value.replace(',', '.').toDoubleOrNull()
}

private fun Double.formatScore(): String {
    return if (this % 1.0 == 0.0) {
        toInt().toString()
    } else {
        String.format(java.util.Locale.US, "%.2f", this)
            .trimEnd('0')
            .trimEnd('.')
    }
}

private fun Course.scoreItems(): List<ScoreItem> {
    val items = mutableListOf<ScoreItem>()
    items.add(ScoreItem("Vize", midterm, midtermContribution))
    items.add(ScoreItem("Final", final, finalContribution))
    extraGrades.forEach { items.add(ScoreItem(it.title, it.score, it.contribution)) }
    return items
}

@Preview(showBackground = true)
@Composable
private fun LoginPreview() { CubisTheme { LoginScreen(AuthUiState(), {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {_,_ ->}, {}, {}, {}, {}, {}, {}, {}) } }
