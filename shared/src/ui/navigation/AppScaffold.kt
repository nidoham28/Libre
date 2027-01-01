package com.nidoham.libre.ui.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.navigation3.runtime.entryProvider
import androidx.navigation3.ui.NavDisplay
import com.nidoham.libre.features.auth.screen.LoginScreen
import com.nidoham.libre.features.auth.screen.RegisterScreen
import com.nidoham.libre.features.auth.screen.ResetPasswordScreen
import com.nidoham.libre.features.main.screen.MainScreen
import com.nidoham.libre.features.splash.screen.SplashScreen

@Composable
fun AppScaffold(modifier: Modifier = Modifier) {
    val backStack = remember { mutableStateListOf<Routes>(Routes.Splash) }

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
                        backStack[backStack.lastIndex] = Routes.Login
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
