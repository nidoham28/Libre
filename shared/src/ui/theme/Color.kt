package com.nidoham.libre.ui.theme

import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.ui.graphics.Color

private val PrimaryBlue = Color(0xFF1565C0)
private val OnPrimaryContainerBlue = Color(0xFF001B3D)
private val PrimaryContainerBlue = Color(0xFFD6E4FF)
private val PaleMint = Color(0xFFD8F5E8)
private val PureWhite = Color(0xFFFFFFFF)
private val Ink = Color(0xFF171D1A)
private val MutedGreen = Color(0xFF4D665C)
private val SoftGreen = Color(0xFFDCE7E0)
private val WarmAmber = Color(0xFF775A00)
private val PaleAmber = Color(0xFFFFE08A)
private val DarkBackground = Color(0xFF0B1220)
private val DarkSurface = Color(0xFF111C30)
private val DarkSurfaceVariant = Color(0xFF3F4943)
private val DarkText = Color(0xFFE0E5E0)
private val DarkMutedText = Color(0xFFBFC9C1)
private val LightOutline = Color(0xFF6D7A72)
private val DarkOutline = Color(0xFF89958D)
private val ErrorRed = Color(0xFFBA1A1A)
private val DarkErrorRed = Color(0xFFFFB4AB)

internal val LibreLightColorScheme = lightColorScheme(
    primary = PrimaryBlue,
    onPrimary = Color.White,
    primaryContainer = PrimaryContainerBlue,
    onPrimaryContainer = OnPrimaryContainerBlue,
    secondary = MutedGreen,
    onSecondary = Color.White,
    secondaryContainer = SoftGreen,
    onSecondaryContainer = Color(0xFF0A2118),
    tertiary = WarmAmber,
    onTertiary = Color.White,
    tertiaryContainer = PaleAmber,
    onTertiaryContainer = Color(0xFF241A00),
    error = ErrorRed,
    onError = Color.White,
    background = PureWhite,
    onBackground = Ink,
    surface = PureWhite,
    onSurface = Ink,
    surfaceVariant = PaleMint,
    onSurfaceVariant = Color(0xFF3D4A43),
    outline = LightOutline,
    outlineVariant = Color(0xFFBDC9C0),
)

internal val LibreDarkColorScheme = darkColorScheme(
    primary = Color(0xFF0D47A1),
    onPrimary = Color.White,
    primaryContainer = Color(0xFF173F73),
    onPrimaryContainer = Color(0xFFD6E4FF),
    secondary = Color(0xFFB3CCBD),
    onSecondary = Color(0xFF20352A),
    secondaryContainer = Color(0xFF354B3F),
    onSecondaryContainer = Color(0xFFD0E8D8),
    tertiary = Color(0xFFE8C45C),
    onTertiary = Color(0xFF3D2F00),
    tertiaryContainer = Color(0xFF594500),
    onTertiaryContainer = Color(0xFFFFE08A),
    error = DarkErrorRed,
    onError = Color(0xFF690005),
    background = DarkBackground,
    onBackground = DarkText,
    surface = DarkSurface,
    onSurface = DarkText,
    surfaceVariant = DarkSurfaceVariant,
    onSurfaceVariant = DarkMutedText,
    outline = DarkOutline,
    outlineVariant = Color(0xFF3F4943),
)
