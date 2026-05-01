# AGENTS.md

## Project Overview

Cubis is being ported from a SwiftUI iOS app to Android for Cukurova University portal workflows. The existing iOS app logs in to `derskayit.cu.edu.tr`, scrapes student data, caches portal data locally, and adds mobile-first helpers such as grade change alerts, exam notifications, attendance tracking, cafeteria data, schedule views, transcript views, and campus map support.

The Android project should preserve the product behavior and Turkish student-facing UX while using native Android architecture and platform APIs.

## Living Document Rule

- Treat this file as the shared project memory for agents and future sessions.
- Use `TASKS.md` as the visible execution checklist. Mark completed work there as the Android port progresses.
- When a new architecture decision, module boundary, dependency, build command, scraping caveat, security rule, or verified portal behavior is discovered, update this file in the same change.
- Prefer short durable notes over long chat transcripts. Summarize decisions here so future work does not need full conversation context.
- Keep outdated notes only if they explain migration history; otherwise replace them with the current truth.
- Add new entries under `Decision Log` when the reason for a choice matters.

## Token And Context Optimization

- Before starting a task, read this file first, then inspect only the files needed for the current change.
- Do not paste large source files into chat. Use file paths, line references, and concise summaries.
- Preserve durable findings in this file instead of relying on chat history.
- Keep implementation plans short and incremental. Finish one vertical slice before expanding scope.
- Prefer small isolated patches, especially for portal scraping, authentication, persistence, and notification behavior.
- When comparing iOS and Android behavior, reference specific source files instead of copying large code blocks.

## Current Repository Shape

- The current repository contains the iOS app and widget target.
- Android source is scaffolded under `android/`.
- Android application id and namespace are currently `com.ati.portal`.
- Android currently has a Compose login screen backed by `AuthViewModel` and `PortalAuthService`.

## Existing iOS Reference Paths

- `Cubis/CubisApp.swift`: app entry point; registers and schedules background grade refresh.
- `Cubis/App/SessionStore.swift`: app-wide login/session state and logout cleanup.
- `Cubis/App/AppRootView.swift`: root shell and in-app notification overlay.
- `Cubis/Networking/AuthService.swift`: portal login and session validation.
- `Cubis/Networking/SessionManager.swift`: shared Alamofire session/cookie handling.
- `Cubis/Networking/ScraperService.swift`: portal HTML scraping for student, grades, schedule, documents, transcript, and attendance-like data.
- `Cubis/Utils/OCRManager.swift`: PDF/image exam schedule OCR and course-code matching for the iOS exam workflow.
- `Cubis/Utils/LocalDatabaseManager.swift`: UserDefaults-backed local cache and logout clearing.
- `Cubis/Utils/KeychainHelper.swift`: saved credential storage.
- `Cubis/Managers/GradeChangeDetector.swift`: compares cached grades with fresh grades.
- `Cubis/Managers/GradeBackgroundRefreshManager.swift`: periodic grade check via `BGAppRefreshTask`.
- `Cubis/Managers/ExamNotificationManager.swift`: local exam notification scheduling.
- `Info.plist`: background task and notification-related app configuration.

## Android Direction

Use native Android with Kotlin unless this file is later updated with a different decision.

Recommended initial stack:

- UI: Jetpack Compose with Material 3.
- Architecture: MVVM or lightweight unidirectional state flow using ViewModels and Kotlin Flows.
- Networking: OkHttp. Direct OkHttp is currently used for ASP.NET form posts and scraping-heavy endpoints.
- HTML parsing: Jsoup.
- Persistence: Room for structured cached academic data; DataStore for small preferences; EncryptedSharedPreferences or Android Keystore-backed storage for credentials.
- Background work: WorkManager for opportunistic grade refresh.
- Notifications: Android notification channels plus runtime notification permission handling on Android 13+.
- Dependency injection: Hilt only if it reduces wiring complexity; avoid adding it before the module graph needs it.

## Android Initial Modules

When scaffolding Android, keep boundaries close to the product workflows:

- `app`: Compose UI, navigation, app shell, notification entry points.
- `core/network`: cookie/session client, portal form helpers, common request handling.
- `core/storage`: Room database, DataStore, secure credential storage, logout cleanup.
- `core/model`: student, grade, exam, schedule, transcript, attendance, cafeteria, and campus models.
- `feature/auth`: login, remember-me behavior, session restoration.
- `feature/dashboard`: post-login overview.
- `feature/grades`: grade list, grade change comparison, foreground refresh banner.
- `feature/exams`: cached exam list and local notification scheduling.
- `feature/schedule`: weekly schedule views.
- `feature/transcript`: transcript views.
- `feature/attendance`: attendance tracking views.
- `feature/cafeteria`: cafeteria data views.
- `feature/map`: campus map support.

Adjust module names if the chosen Android template or Gradle setup suggests a simpler structure.

## Android Build And Verification

Run Android commands from `android/`.

```sh
./gradlew assembleDebug
./gradlew testDebugUnitTest
./gradlew lintDebug
```

Gradle configuration cache and build cache are enabled in `android/gradle.properties`:

```properties
org.gradle.configuration-cache=true
org.gradle.caching=true
```

Verified:

- 2026-04-30: `./gradlew assembleDebug` succeeds.
- 2026-04-30: `./gradlew testDebugUnitTest` succeeds.
- 2026-04-30: `./gradlew lintDebug` succeeds.
- 2026-04-30: `./gradlew --no-daemon assembleDebug`, `testDebugUnitTest`, and `lintDebug` reuse configuration cache after the first run and complete in roughly 2 seconds when up to date.

Troubleshooting:

- If Android Studio reports `Failed file name validation` for files under `android/app/build/intermediates/...` such as `ic_launcher_background 2.xml`, run `./gradlew --no-daemon clean` from `android/` and rebuild. The source resources can still be valid; the failure may come from stale duplicated intermediate outputs.

If Android is added under `android/`, run the commands from that directory unless the Gradle wrapper is moved to the repository root.

## Existing iOS Build And Verification

Use the project scheme directly:

```sh
xcodebuild -project Cubis.xcodeproj -scheme Cubis -configuration Debug -destination 'generic/platform=iOS' build
```

When checking warnings, prefer:

```sh
xcodebuild -project Cubis.xcodeproj -scheme Cubis -configuration Debug -destination 'generic/platform=iOS' build 2>&1 | rg 'warning:|notice:'
```

The iOS project uses Swift Package Manager dependencies:

- Alamofire
- SwiftSoup

## Security Notes

- Never commit portal session dumps, cookies, raw HTML responses, credentials, student IDs, grades, transcripts, or screenshots containing personal academic data.
- Keep `cookies.txt`, `*_dump.html`, `get1.html`, and `post1.html` ignored.
- Do not add hard-coded local paths such as `/Users/.../Desktop/...` for debug output.
- Passwords must stay in platform secure storage. On iOS this is Keychain; on Android use Android Keystore-backed storage.
- Do not move saved credentials to UserDefaults, DataStore, plain SharedPreferences, Room, logs, or analytics.
- Keychain items should use the existing service and `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`.
- Android credential storage should be device-bound where possible and cleared on logout.
- Android credential storage uses `SecureCredentialStore`, backed by Android Keystore AES-GCM plus private `SharedPreferences` ciphertext. It does not add an external crypto dependency.
- Logout should clear cookies, cached student data, cached grades, cached exams, cached schedule data, local exam notifications, and background refresh requests.
- Treat all local academic cache as sensitive data.
- Android app backup is disabled because future local data will include sensitive academic cache and possibly saved credential metadata.

## Portal Scraping Notes

- The portal is ASP.NET-based and uses fields such as `__VIEWSTATE`, `__VIEWSTATEGENERATOR`, and `__EVENTVALIDATION` for postbacks.
- Prefer SwiftSoup/Jsoup selectors over raw string splitting when parsing HTML.
- Some selectors intentionally use suffix matching, for example `span[id$=lblAdSoyad]`, because ASP.NET prefixes control IDs.
- Preserve cookies across the login flow and all portal requests.
- Android `PortalAuthService` mirrors the iOS login flow: GET `https://login.cu.edu.tr/Login.aspx`, parse ASP.NET hidden fields, POST credentials with `ctl06$LbLogin`, then validate against `https://derskayit.cu.edu.tr` using `span[id$=lblAdSoyad]` and `span[id$=lblOgrenciNo]`.
- Android dashboard student summary reads GPA from `span[id$=lblOrtalama]`, matching iOS `ScraperService.fetchStudentInfo`.
- Android first grades slice fetches `https://derskayit.cu.edu.tr/Ogrenci/SecilenDersler` with the authenticated OkHttp session and parses `div.item` course cards, mirroring the iOS `parseGradesHtml` selectors.
- Android grade cards must not assume every course has exactly one midterm and one final. Display midterm when present, then dynamic `extraGrades` such as performance, application, homework, and make-up, then final when present, with letter grade pinned separately.
- Android grades semester selection parses `select[id$=ddlYilDonem] option`; when a semester is selected, POST back to `https://derskayit.cu.edu.tr/Ogrenci/SecilenDersler` with hidden ASP.NET fields and event target `ctl00$ctl00$ContentPlaceHolderOrtaAlan$ContentPlaceHolderIcerik$dersBilgileri$ddlYilDonem`.
- Android grade cache uses `GradeCacheStore` with private SharedPreferences JSON, scoped by student id and semester value. It is not encrypted yet; treat as sensitive academic data and clear it on logout.
- Android foreground grade change detection uses `GradeChangeDetector`, mirroring iOS. Compare cached old courses with freshly fetched courses before writing the new cache; ignore empty, `-`, and survey/anket values.
- Android schedule fetch uses `https://derskayit.cu.edu.tr/Ogrenci/DersProgrami` and parses the JavaScript `var etkinlikler=[...]` array with `ScheduleParser`, matching iOS `ScraperService.fetchSchedule`. Titles are split on `<br>`; first line gives `courseCode - courseName`, third line gives room after the building icon, and start/end ISO datetimes produce Turkish day names plus `HH:mm - HH:mm` time blocks.
- Android transcript fetch uses `https://derskayit.cu.edu.tr/Ogrenci/Transkript` and parses `table.table-striped` with `TranscriptParser`, matching iOS `ScraperService.fetchTranscript`. The GPA row contains `Genel Not Ortalaması:`; semester tables contain `Yarıyıl`; course rows use first cell code, second cell name, penultimate cell grade/survey link, and last cell AKTS.
- Android cafeteria fetch uses public `https://yemekhane.cu.edu.tr`, independent of portal auth. Decode response bytes as Windows-1254 first, then UTF-8 fallback. `CafeteriaParser` matches iOS `CafeteriaService`: day headers are `font[size=6] > a`, the following `ul li > a` items contain meal/calorie lines, total calories come from a following sibling containing `Toplam`, and prices come from `table.table-bordered` rows whose second cell contains `₺`.
- Attendance is manual in both iOS and Android. It is not scraped from the portal. Android uses the currently loaded grade courses as the course list and stores absent hours by course code through `AttendanceStore`.
- Android campus map currently has an API-key-free foundation: `buildings.json` is bundled under `android/app/src/main/assets/`, parsed by `CampusMapParser`, and exposed in the dashboard as searchable building cards with Android `geo:` direction intents. GeoJSON coordinates are converted from `[lng, lat]` to `[lat, lng]`. Full Google Maps SDK polygon rendering remains a follow-up that needs an API key/config decision.
- iOS exams are not scraped from the portal. The exam workflow imports a university PDF/image schedule, uses `OCRManager` to match course codes, creates not-found placeholders for unmatched courses, and lets the user manually complete/edit exam details.
- Android exam import has separate user entry points: Android document picker for PDF files and Android Photo Picker for gallery screenshots/images. Both paths pass the selected URI to `ExamTextExtractor`, which renders PDF pages with `PdfRenderer`, reads images with `BitmapFactory`, runs on-device ML Kit Text Recognition, then feeds extracted text into dependency-light `ExamImportParser`. The parser matches against loaded course codes, supports the iOS `OMY`/`OMZ` alternate prefix caveat, and creates `isNotFound` placeholder exams for unmatched courses.
- Android cookie storage must support domain matching because login and dashboard may use different `cu.edu.tr` subdomains.
- Be conservative when changing survey WebView or schedule parser behavior; these areas may depend on fragile portal navigation and embedded script formats.
- If portal HTML changes, update parsers in small isolated patches and preserve cached/offline behavior where possible.
- Android portal HTML parsing is centralized in `PortalHtmlParser` for hidden ASP.NET fields, student/session summary, grades, and semester options. Keep network flow in `PortalAuthService` and parser behavior in `PortalHtmlParser` so selectors stay unit-testable.

## Notification Behavior

- Exam notifications are local notifications derived from cached `ExamEvent` values.
- Android exam reminders use WorkManager one-time work through `ExamReminderScheduler` and `ExamReminderWorker`. Current reminders mirror iOS timing: one day before and one hour before the parsed exam date/time. Delivery is opportunistic, not exact-alarm based.
- Android `ExamNotificationManager` owns the `exam_reminders` channel and checks Android 13+ notification permission before posting.
- Grade change notifications have two paths:
  - in-app banner after a foreground grade fetch and cache comparison;
  - local notification from background refresh when "beni hatirla" is enabled and saved credentials exist.
- Notification permission should be requested near the first feature that needs notifications, not silently at app launch unless product behavior intentionally changes.
- iOS background refresh and Android WorkManager are opportunistic; do not assume exact hourly execution.
- Android 13+ requires runtime notification permission.
- Android background grade refresh is user-enabled from the dashboard. `GradeBackgroundRefreshScheduler` registers unique periodic work named `grade_background_refresh` with a 15 minute interval and connected-network constraint; execution remains opportunistic.
- Android background worker logs in with `SecureCredentialStore` credentials, fetches the last cached semester, compares against `GradeCacheStore`, updates cache, and sends a notification through `GradeNotificationManager` only when changes exist and notification permission is granted.

## Data Storage Notes

- The iOS `LocalDatabaseManager` currently uses UserDefaults for structured cache. Treat this as sensitive academic data.
- Android should prefer Room for structured cache and DataStore only for small non-sensitive preferences.
- Cache keys are user-scoped after a student record exists.
- Android exam cache currently uses `ExamCacheStore`, storing `ExamEvent` JSON in private SharedPreferences scoped by student id. It expires after 14 days to mirror the iOS exam cache behavior and is cleared on logout.
- Android schedule cache currently uses `ScheduleCacheStore`, storing `ScheduleItem` JSON in private SharedPreferences scoped by student id. It is restored after login/session restore and cleared on logout.
- Android transcript cache currently uses `TranscriptCacheStore`, storing `Transcript` JSON in private SharedPreferences scoped by student id. It is restored after login/session restore and cleared on logout.
- Android cafeteria cache currently uses `CafeteriaCacheStore`, storing public `CafeteriaMenu` JSON in private SharedPreferences. It is not student-scoped because the menu is public campus data.
- Android attendance cache currently uses `AttendanceStore`, storing course-code-to-hours JSON in private SharedPreferences scoped by student id. It is restored after login/session restore and cleared on logout.
- If adding multi-user support, audit all cache keys before shipping.
- If adding encrypted local storage later, migrate existing local data carefully and keep logout cleanup complete.

## UI Conventions

- The existing app is SwiftUI-first; Android should be Compose-first.
- Keep existing design system intent under `Cubis/DesignSystem` in mind when recreating components for Android.
- Prefer clear, dense student-portal workflows over marketing-style screens.
- Keep Turkish copy natural and concise; app strings may be routed through a language/string manager if localization expands.
- Android screens should feel native to Android while preserving Cubis feature behavior.
- Android dashboard currently uses a Material 3 bottom navigation inside `LoginRoute`, aligned with the iOS tab shape: Portal, Devamsızlık, Program, Transkript, and Harita. Portal contains grades/student summary; Program contains the weekly schedule plus exam schedule. Full Navigation Compose extraction is still a future productization step.
- Android theme must follow the device light/dark setting. The iOS screenshots may be dark, but Android should not force dark mode; shared Cubis surfaces/backgrounds need readable colors in both modes.

## Change Guidelines

- Keep edits scoped; avoid broad rewrites of scraper logic unless the portal contract is verified.
- Before changing login/session behavior, test both successful login and failed-login paths.
- Before changing notification logic, test first-run permission, denied permission, and already-authorized states.
- Avoid destructive cleanup of user data except during explicit logout or explicit migration.
- After iOS feature changes, run an iOS generic build and check warnings.
- After Android feature changes, run the relevant Gradle build/test/lint commands once they exist.

## Suggested Android Roadmap

1. Scaffold Android project and confirm package name, min SDK, target SDK, theme, Gradle wrapper, and Compose setup.
2. Add core domain models that mirror iOS app behavior without copying Swift-specific structure.
3. Implement portal session client with cookie handling and ASP.NET hidden field extraction.
4. Build login screen and session validation.
5. Add secure credential storage and remember-me session restoration.
6. Port student profile and dashboard data scraping.
7. Port grades, local cache, and foreground grade-change detection.
8. Add WorkManager background grade refresh and local notifications.
9. Port exams, schedule, transcript, attendance, cafeteria, and map features one vertical slice at a time.
10. Add focused unit tests for parsers and state reducers; add UI tests only around high-value flows.

## Decision Log

- 2026-04-30: Android port will start from the existing iOS behavior and use this file as persistent agent memory to reduce chat context usage.
- 2026-04-30: Preferred Android implementation is Kotlin plus Jetpack Compose, with Jsoup for HTML parsing, WorkManager for background refresh, and platform secure storage for credentials.
- 2026-04-30: Android project was scaffolded under `android/` with application id `com.ati.portal`, Kotlin DSL Gradle files, min SDK 26, target SDK 36, compile SDK 36.1, and a Compose `MainActivity`.
- 2026-04-30: Added first Android auth slice: `PortalAuthService`, `AuthViewModel`, `AuthUiState`, Compose `LoginRoute`, internet permission, OkHttp, Jsoup, disabled app backup, and domain-aware in-memory cookies.
- 2026-04-30: Added `TASKS.md` as the visible execution checklist. Dashboard/logout code was added after live login validation; Kotlin compile succeeded, but CLI `assembleDebug` hung in `processDebugResources`, so simulator verification from Android Studio is pending.
- 2026-04-30: Fixed Android Studio duplicate `androidx.activity.ktx.R` build error by removing the direct `lifecycle-runtime-ktx` dependency, which was pulling `activity-ktx`; `lifecycle-viewmodel-compose` remains for Compose lifecycle state collection. After `./gradlew --no-daemon clean`, `./gradlew --no-daemon assembleDebug` succeeds. Do not run Android Gradle commands in parallel against the same build directory.
- 2026-04-30: Fixed Android dashboard GPA by mapping `Student.gpa` from `span[id$=lblOrtalama]`.
- 2026-04-30: Added Android `SecureCredentialStore` using Android Keystore AES-GCM. `AuthViewModel` now saves credentials only when `rememberMe` is enabled, clears credentials when disabled or on logout, and attempts saved-credential session restore on app startup.
- 2026-04-30: Added first Android grades slice: `Course`, `ExtraGrade`, `GradesResult`, `PortalAuthService.fetchGrades()`, and dashboard grade cards. Semester selection and local grade cache are still pending.
- 2026-04-30: Updated Android grade UI to match the iOS flexible scoring approach: horizontal score row, dynamic extra grade items, optional contribution percentages, and separate letter grade display.
- 2026-04-30: Added Android semester selection for grades: `SemesterOption`, semester parsing, selected-semester state, dropdown UI, and ASP.NET postback loading.
- 2026-04-30: Documented Android resource filename validation failure caused by stale duplicated build intermediates (`* 2.xml`, `* 2.webp`) and verified that Gradle clean plus rebuild resolves it.
- 2026-04-30: Added Android grade cache via `GradeCacheStore`, storing courses and semester options as student-scoped JSON in private SharedPreferences. `AuthViewModel` restores the last cached semester after login/session restore, updates cache on successful fetch, and clears it on logout.
- 2026-04-30: Added Android foreground grade change detection: `GradeChangeDetector`, `GradeChange`, UI state for changes, and a dashboard summary card for new grade changes.
- 2026-04-30: Paused after completing login, secure remember-me, dashboard, grades, semester selection, local grade cache, and foreground grade change detection. Next recommended area is WorkManager-based background grade refresh plus notification permission/channel flow.
- 2026-04-30: Added Android WorkManager background grade refresh: `GradeBackgroundRefreshWorker`, `GradeBackgroundRefreshScheduler`, `BackgroundRefreshPreferences`, `GradeNotificationManager`, `POST_NOTIFICATIONS` permission, notification channel, dashboard enable/disable controls, and WorkManager dependency.
- 2026-04-30: Enabled Gradle `org.gradle.configuration-cache=true` and `org.gradle.caching=true`; verified assemble, unit test, and lint cache reuse.
- 2026-04-30: Started Android exams with an iOS-aligned foundation: `ExamEvent`, `ExamCacheStore`, dashboard exam cards, and manual add/edit/delete/clear flow. PDF/image OCR import and exam notification scheduling remain separate follow-up slices.
- 2026-04-30: Added Android exam reminder scheduling: `ExamReminderScheduler`, `ExamReminderWorker`, and `ExamNotificationManager`. Saving/restoring exams reschedules reminders, deleting an exam cancels its reminders, and clearing exams cancels all exam reminder work.
- 2026-05-01: Added Android PDF/image exam import: dashboard opens the Android document picker, `ExamTextExtractor` uses `PdfRenderer` plus ML Kit Text Recognition to extract text, `ExamImportParser` matches OCR text against loaded courses, and unmatched courses become manual-completion placeholders. Added `com.google.mlkit:text-recognition` dependency.
- 2026-05-01: Split Android exam import UI into PDF document picker and gallery Photo Picker buttons; both feed the same OCR/parser pipeline and require no broad gallery storage permission.
- 2026-05-01: Aligned Android design with iOS: implemented a custom design system with CU Yeşili (#218B47) palette, Nunito font integration, and a "liquid glass" inspired minimal Material 3 theme. Added `CubisComponents.kt` with reusable `CubisCard`, `CubisPrimaryButton`, and `CubisPill` components. Overhauled `LoginRoute.kt` for a premium, unified UX.
- 2026-05-01: Aligned Android usage flow with iOS: moved Cafeteria access to the Login screen, merged Course Schedule and Exam Schedule into a unified "Program" section, and implemented Material 3 `NavigationBar` (Bottom Navigation) to match iOS tab-based navigation.
- 2026-05-01: Added Android schedule slice: `ScheduleItem`, `ScheduleParser`, `ScheduleCacheStore`, `PortalAuthService.fetchSchedule()`, dashboard schedule cards grouped by Turkish day, and cache restore/clear behavior. Added `org.json:json` as a JVM test dependency because Android's bundled `org.json` methods are mocked in local unit tests.
- 2026-05-01: Added Android transcript slice: `Transcript`, `TranscriptParser`, `TranscriptCacheStore`, `PortalAuthService.fetchTranscript()`, dashboard GPA card, semester accordions, cache restore/clear behavior, and parser unit tests. Survey-linked transcript grades are displayed as `Anketi Doldur` for now; opening the survey WebView is a future polish item if needed.
- 2026-05-01: Added Android cafeteria slice: `Meal`, `MealDay`, `PriceRow`, `CafeteriaParser`, `CafeteriaService`, `CafeteriaCacheStore`, dashboard meal cards and price summary, plus parser unit tests. The service is unauthenticated and handles the university site's Windows-1254 encoding.
- 2026-05-01: Added Android manual attendance tracking: `AttendanceStore` stores absent hours per course code and student id, dashboard shows plus/minus controls after courses are loaded, and logout clears attendance data with the rest of the sensitive local cache.
- 2026-05-01: Added Android campus map foundation: bundled `buildings.json` as an asset, added `CampusBuilding`, `CampusMapParser`, `CampusMapStore`, searchable dashboard building cards, and `geo:` direction intents. This deliberately avoids adding Google Maps SDK until an API key and map-screen structure are chosen.
- 2026-05-01: Split the Android dashboard into a horizontal section selector while keeping the existing single-ViewModel architecture. Only the selected feature section renders, which makes the current port usable before introducing a full Navigation Compose/bottom bar structure.
- 2026-05-01: Extracted Android portal HTML parsing from `PortalAuthService` into `PortalHtmlParser` and added unit tests for hidden fields, student/session suffix selectors, and semester parsing. This preserves behavior while making fragile portal selectors easier to test.
- 2026-05-01: Reviewed Antigravity UI alignment pass. Android bottom navigation labels now match iOS (`Portal` instead of `Notlar`), login-screen Cafeteria access auto-fetches public menu data when empty, and Compose deprecation warnings in `LoginRoute` were cleaned up. `./gradlew --no-daemon assembleDebug` succeeds.
- 2026-05-01: Reworked Android dashboard composition to better match the provided iOS screenshots while keeping Android-native Compose controls. The app now defaults to the dark Cubis look, uses a full-screen dark green/black/blue gradient background, a floating rounded bottom navigation capsule, Portal-only student summary/header, large per-tab titles, iOS-like attendance/schedule/transcript cards, and a full-screen exam import dialog. `./gradlew --no-daemon assembleDebug` and `lintDebug` succeed.
- 2026-05-01: Fixed follow-up UI/data issues from screenshot alignment. Android now follows system light/dark mode again, `CubisGradientBackground` has separate readable light and dark gradients, login/session restore automatically loads cached data and then refreshes grades, schedule, and transcript, and grade cards show static Vize/Final with optional extras while tapping the letter grade toggles to success score. `./gradlew --no-daemon assembleDebug` and `lintDebug` succeed.
- 2026-05-01: Adjusted Android grade item tap behavior to match iOS intent. Tapping Vize, Final, or any extra grade item with a contribution percentage now toggles from the raw score to the weighted contribution score (`score * contributionPercent / 100`), labeled `katkı`; tapping the letter grade still toggles to total success score when available. `./gradlew --no-daemon assembleDebug` and `lintDebug` succeed.
- 2026-05-01: Fixed remaining dark-mode readability issues in Transcript and Map. Shared `CubisTextField` now explicitly uses theme text/placeholder colors, Transcript uses a light green accent in dark mode for GPA/semester/grade text, expanded transcript rows use `onSurface`/`onSurfaceVariant`, and Map has an explicit readable title plus themed building names. `./gradlew --no-daemon assembleDebug` and `lintDebug` succeed.
- 2026-05-01: Adjusted Android dashboard sizing closer to iOS reference by reducing card radius, card padding, nav height, avatar size, and grade card typography. Portal no longer shows notification/refresh buttons; semester selection sits inline with the semester title, and Material 3 pull-to-refresh now refreshes the active data tab (Portal grades, Program schedule, Transcript transcript). `./gradlew --no-daemon assembleDebug` and `lintDebug` succeed.
- 2026-05-01: Refined Android typography/placement to better match the iOS feel. Nunito typography now uses lighter weights for display/headline/title styles, Portal title/logout/student/grade text weights are softer, course title overflow is controlled, the semester picker is a custom non-wrapping pill, and card strokes are slightly thinner. `./gradlew --no-daemon assembleDebug` and `lintDebug` succeed.
- 2026-05-01: Applied the dark Liquid Glass cross-platform brief to Android in a platform-appropriate way. Dark mode background is pure black with faint diffused green/purple radial accents, glass cards are more transparent with lighter borders, Portal header is left-aligned with lighter Android typography, contextual buttons are smaller, and bottom navigation active state is now a precise green circular outline instead of a wide iOS-style pill. `./gradlew --no-daemon assembleDebug` and `lintDebug` succeed.
- 2026-05-01: Fixed Android floating bottom navigation label clipping by giving the dock a stable 82dp height, compacting the active icon circle, and locking label font/line-height metrics so long Turkish tab names fit reliably. `./gradlew --no-daemon assembleDebug` and `lintDebug` succeed.
