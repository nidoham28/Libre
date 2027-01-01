package com.nidoham.libre.ui.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.Modifier
import androidx.navigation3.runtime.entryProvider
import androidx.navigation3.ui.NavDisplay
import com.nidoham.libre.features.auth.screen.LoginScreen
import com.nidoham.libre.features.auth.screen.RegisterScreen
import com.nidoham.libre.features.auth.screen.ResetPasswordScreen
import com.nidoham.libre.features.main.screen.MainScreen
import com.nidoham.libre.features.splash.screen.SplashScreen
import com.nidoham.libre.services.SupabaseAuthService
import kotlinx.coroutines.launch

@Composable
fun AppScaffold(modifier: Modifier = Modifier) {
    val backStack = remember { mutableStateListOf<Routes>(Routes.Splash) }
    val authService = remember { SupabaseAuthService() }
    val scope = rememberCoroutineScope()

    fun navigate(route: Routes) {
        backStack.add(route)
    }

    fun goBack() {
        if (backStack.size > 1) {
            backStack.removeAt(backStack.lastIndex)
        }
    }

    fun navigateToMain() {
        backStack.clear()
        backStack.add(Routes.Main)
    }

    NavDisplay(
        backStack = backStack,
        onBack = { goBack() },
        modifier = modifier,
        entryProvider = entryProvider {
            entry<Routes.Splash> {
                SplashScreen(
                    onFinished = {
                        scope.launch {
                            backStack[backStack.lastIndex] =
                                if (authService.isLoggedIn()) Routes.Main else Routes.Login
                        }
                    },
                )
            }
            entry<Routes.Login> {
                LoginScreen(
                    onLoggedIn = { navigateToMain() },
                    onRegisterClick = { navigate(Routes.Register) },
                    onForgotPasswordClick = { navigate(Routes.ResetPassword) },
                )
            }
            entry<Routes.Register> {
                RegisterScreen(
                    onRegistered = { navigateToMain() },
                    onBack = { goBack() },
                    onLogin = { goBack() },
                )
            }
            entry<Routes.ResetPassword> {
                ResetPasswordScreen(
                    onBack = { goBack() },
                )
            }
            entry<Routes.Main> {
                MainScreen()
            }
        },
    )
}
