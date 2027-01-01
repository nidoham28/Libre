package com.nidoham.libre.services

import io.github.jan.supabase.auth.auth
import io.github.jan.supabase.auth.providers.builtin.Email
import io.github.jan.supabase.auth.status.SessionStatus
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.first

sealed interface RegisterResult {
    data object SignedIn : RegisterResult
    data object ConfirmationRequired : RegisterResult
}

class SupabaseAuthService {
    suspend fun isLoggedIn(): Boolean =
        SupabaseService.client.auth.sessionStatus
            .first { it != SessionStatus.Initializing } is SessionStatus.Authenticated

    suspend fun login(email: String, password: String): Result<Unit> =
        execute {
            SupabaseService.client.auth.signInWith(Email) {
                this.email = email.trim()
                this.password = password
            }
        }

    suspend fun register(email: String, password: String): Result<RegisterResult> =
        execute {
            val client = SupabaseService.client
            client.auth.signUpWith(Email) {
                this.email = email.trim()
                this.password = password
            }
            if (client.auth.currentSessionOrNull() != null) {
                RegisterResult.SignedIn
            } else {
                RegisterResult.ConfirmationRequired
            }
        }

    suspend fun forgotPassword(
        email: String,
        redirectUrl: String?,
    ): Result<Unit> = execute {
        SupabaseService.client.auth.resetPasswordForEmail(
            email = email.trim(),
            redirectUrl = redirectUrl,
        )
    }

    fun passwordError(password: String): String? = when {
        password.length < 8 -> "Password must be at least 8 characters"
        password.none(Char::isLetter) || password.none(Char::isDigit) ->
            "Password must include a letter and a number"
        else -> null
    }

    fun friendlyMessage(error: Throwable): String =
        error.message?.takeIf(String::isNotBlank) ?: "Authentication failed. Please try again."

    private suspend fun <T> execute(block: suspend () -> T): Result<T> =
        try {
            Result.success(block())
        } catch (exception: CancellationException) {
            throw exception
        } catch (exception: Exception) {
            Result.failure(exception)
        }
}
