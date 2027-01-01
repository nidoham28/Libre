package com.nidoham.libre.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable

@Composable
fun LibreTheme(
    themeMode: ThemeMode? = null,
    content: @Composable () -> Unit,
) {
    val selectedThemeMode = themeMode ?: ThemeManager.themeMode
    val darkTheme = when (selectedThemeMode) {
        ThemeMode.SYSTEM -> isSystemInDarkTheme()
        ThemeMode.LIGHT -> false
        ThemeMode.DARK -> true
    }

    MaterialTheme(
        colorScheme = if (darkTheme) LibreDarkColorScheme else LibreLightColorScheme,
        typography = LibreTypography,
        content = content,
    )
}
