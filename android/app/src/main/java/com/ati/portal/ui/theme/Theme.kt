package com.ati.portal.ui.theme

import android.app.Activity
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalView
import androidx.core.view.WindowCompat

private val CubisDarkColorScheme = darkColorScheme(
    primary = CULightGreen,
    onPrimary = Color.Black,
    primaryContainer = CUDarkGreen,
    onPrimaryContainer = CULightGreen,
    secondary = CULightGreen,
    onSecondary = Color.White,
    secondaryContainer = CUDarkGreen,
    onSecondaryContainer = CULightGreen,
    tertiary = WarningOrange,
    onTertiary = Color.White,
    background = DarkBackground,
    onBackground = DarkOnBackground,
    surface = DarkSurface,
    onSurface = DarkOnSurface,
    surfaceVariant = DarkSurfaceVariant,
    onSurfaceVariant = DarkOnSurfaceVariant,
    outline = DarkOutline,
    outlineVariant = DarkOutlineVariant,
    error = ErrorRed,
    onError = Color.White,
    inverseSurface = LightSurface,
    inverseOnSurface = LightOnSurface,
    inversePrimary = CUDarkGreen
)

private val CubisLightColorScheme = lightColorScheme(
    primary = CUGreen,
    onPrimary = Color.White,
    primaryContainer = Color(0xFFD4F5DD),
    onPrimaryContainer = CUDarkGreen,
    secondary = CUDarkGreen,
    onSecondary = Color.White,
    secondaryContainer = Color(0xFFD4F5DD),
    onSecondaryContainer = CUDarkGreen,
    tertiary = WarningOrange,
    onTertiary = Color.White,
    background = LightBackground,
    onBackground = LightOnBackground,
    surface = LightSurface,
    onSurface = LightOnSurface,
    surfaceVariant = LightSurfaceVariant,
    onSurfaceVariant = LightOnSurfaceVariant,
    outline = LightOutline,
    outlineVariant = LightOutlineVariant,
    error = ErrorRed,
    onError = Color.White,
    inverseSurface = DarkSurface,
    inverseOnSurface = DarkOnSurface,
    inversePrimary = CULightGreen
)

@Composable
fun CubisTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    content: @Composable () -> Unit
) {
    val colorScheme = if (darkTheme) CubisDarkColorScheme else CubisLightColorScheme

    val view = LocalView.current
    if (!view.isInEditMode) {
        SideEffect {
            val window = (view.context as Activity).window
            window.statusBarColor = colorScheme.background.toArgb()
            window.navigationBarColor = colorScheme.background.toArgb()
            val insetsController = WindowCompat.getInsetsController(window, view)
            insetsController.isAppearanceLightStatusBars = !darkTheme
            insetsController.isAppearanceLightNavigationBars = !darkTheme
        }
    }

    MaterialTheme(
        colorScheme = colorScheme,
        typography = Typography,
        content = content
    )
}

@Composable
fun cubisReadableGreen(): Color {
    return if (isSystemInDarkTheme()) CULightGreen else CUGreen
}
