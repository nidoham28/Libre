package com.nidoham.libre

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import com.nidoham.libre.services.SupabaseService
import com.nidoham.libre.ui.navigation.AppScaffold
import com.nidoham.libre.ui.theme.LibreTheme
import org.jetbrains.compose.reload.DevelopmentEntryPoint

@Composable
@DevelopmentEntryPoint
fun App() {
    LaunchedEffect(Unit) {
        SupabaseService.initialize()
    }

    LibreTheme {
        AppScaffold()
    }
}
