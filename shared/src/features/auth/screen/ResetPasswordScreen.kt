package com.nidoham.libre.features.auth.screen

import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.autofill.ContentType
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.semantics.contentType
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import com.nidoham.libre.features.auth.component.AuthFieldShape
import com.nidoham.libre.features.auth.component.AuthHeader
import com.nidoham.libre.features.auth.component.AuthIllustration
import com.nidoham.libre.features.auth.component.AuthPrimaryButton
import com.nidoham.libre.features.auth.component.AuthScaffold
import com.nidoham.libre.features.auth.component.authFieldColors
import com.nidoham.libre.features.auth.component.showFeedback
import com.nidoham.libre.features.auth.component.stripWhitespace
import com.nidoham.libre.features.auth.component.validateEmail
import com.nidoham.libre.services.SupabaseAuthService
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

private enum class ResetStep { Request, Sent }

@Composable
fun ResetPasswordScreen(
    modifier: Modifier = Modifier,
    authService: SupabaseAuthService = remember { SupabaseAuthService() },
    redirectUrl: String? = null,
    onBack: () -> Unit,
) {
    var stepOrdinal by rememberSaveable { mutableIntStateOf(ResetStep.Request.ordinal) }
    val step = ResetStep.entries[stepOrdinal]
    var email by rememberSaveable { mutableStateOf("") }
    var emailError by remember { mutableStateOf<String?>(null) }
    var loading by remember { mutableStateOf(false) }
    var cooldown by remember { mutableIntStateOf(0) }

    val snackbarHostState = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()
    val focusManager = LocalFocusManager.current

    LaunchedEffect(cooldown) {
        if (cooldown > 0) {
            delay(1_000)
            cooldown--
        }
    }

    fun sendResetLink() {
        if (loading || (step == ResetStep.Sent && cooldown > 0)) return

        emailError = validateEmail(email)
        if (emailError != null) return

        focusManager.clearFocus()
        loading = true
        scope.launch {
            try {
                authService.forgotPassword(email, redirectUrl)
                    .onSuccess {
                        stepOrdinal = ResetStep.Sent.ordinal
                        cooldown = 60
                    }
                    .onFailure {
                        scope.showFeedback(
                            snackbarHostState,
                            authService.friendlyMessage(it),
                            isError = true,
                        )
                    }
            } finally {
                loading = false
            }
        }
    }

    AuthScaffold(
        snackbarHostState = snackbarHostState,
        modifier = modifier,
        onNavigate = {
            if (step == ResetStep.Sent) {
                stepOrdinal = ResetStep.Request.ordinal
            } else {
                onBack()
            }
        },
        navigationIcon = "×",
        navigationDescription = "Close",
        navigationEnabled = !loading,
    ) {
        AuthIllustration(height = 220.dp)

        when (step) {
            ResetStep.Request -> {
                AuthHeader(
                    title = "Forgot password?",
                    subtitle = "Enter your email and we'll send you a link to reset your password.",
                )

                OutlinedTextField(
                    value = email,
                    onValueChange = {
                        email = it.stripWhitespace()
                        if (emailError != null) emailError = null
                    },
                    enabled = !loading,
                    singleLine = true,
                    isError = emailError != null,
                    keyboardOptions = KeyboardOptions(
                        keyboardType = KeyboardType.Email,
                        imeAction = ImeAction.Done,
                    ),
                    keyboardActions = KeyboardActions(onDone = { sendResetLink() }),
                    placeholder = { Text("Email") },
                    supportingText = { emailError?.let { Text(it) } },
                    shape = AuthFieldShape,
                    colors = authFieldColors(),
                    modifier = Modifier
                        .fillMaxWidth()
                        .semantics { contentType = ContentType.EmailAddress },
                )
                Spacer(Modifier.height(16.dp))
                AuthPrimaryButton(
                    text = "Send reset link",
                    loading = loading,
                    onClick = { sendResetLink() },
                )
            }

            ResetStep.Sent -> {
                AuthHeader(
                    title = "Check your email",
                    subtitle = "We sent a reset link to\n$email\n\n" +
                        "Open the link to continue resetting your password.",
                )
                AuthPrimaryButton(
                    text = if (cooldown > 0) "Resend in ${cooldown}s" else "Resend link",
                    loading = loading,
                    enabled = cooldown == 0,
                    onClick = { sendResetLink() },
                )
                Spacer(Modifier.height(8.dp))
                TextButton(
                    onClick = {
                        stepOrdinal = ResetStep.Request.ordinal
                        emailError = null
                    },
                    enabled = !loading,
                ) {
                    Text("Use a different email", fontWeight = FontWeight.W700)
                }
            }
        }
    }
}
