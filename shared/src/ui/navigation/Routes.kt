package com.nidoham.libre.ui.navigation

import androidx.navigation3.runtime.NavKey

sealed interface Routes : NavKey {
    data object Splash : Routes
    data object Login : Routes
    data object Register : Routes
    data object ResetPassword : Routes
    data object Main : Routes
}
