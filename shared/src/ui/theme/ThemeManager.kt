package com.nidoham.libre.ui.theme

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.russhwolf.settings.Settings

enum class ThemeMode {
    SYSTEM,
    LIGHT,
    DARK,
}

object ThemeManager {
    private const val THEME_MODE_KEY = "theme_mode"
    private val settings = Settings()
    private var selectedThemeMode by mutableStateOf(loadThemeMode())

    val themeMode: ThemeMode
        get() = selectedThemeMode

    fun setThemeMode(themeMode: ThemeMode) {
        if (selectedThemeMode == themeMode) return

        settings.putString(THEME_MODE_KEY, themeMode.name)
        selectedThemeMode = themeMode
    }

    private fun loadThemeMode(): ThemeMode {
        val savedMode = settings.getStringOrNull(THEME_MODE_KEY) ?: return ThemeMode.SYSTEM
        return ThemeMode.entries.firstOrNull { it.name == savedMode } ?: ThemeMode.SYSTEM
    }
}
