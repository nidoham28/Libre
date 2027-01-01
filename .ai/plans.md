# Implementation Plans

Use this format for substantial features or cross-module changes. Keep plans short and executable.

## Template

```markdown
# Plan: <change>

## Research
- Question:
- Sources (prefer official documentation, specifications, peer-reviewed papers, or reputable technical publications):
- Findings relevant to this repository:

## Goal
<1-3 sentences describing the outcome>

## Scope
- In scope:
- Out of scope:

## Files likely affected
- `path`

## Implementation steps
1. <step>
2. <step>

## Validation
- [ ] <targeted test or build>
- [ ] <cross-module check>

## Risks
- <risk and mitigation>
```

# Plan: Repair Auth Screens and Add Navigation 3

## Research
- Question: How should a shared Compose Multiplatform project implement navigation and the Supabase email/password recovery flows?
- Sources:
  - [JetBrains: Navigation 3 in Compose Multiplatform](https://kotlinlang.org/docs/multiplatform/compose-navigation-3.html)
  - [Supabase Kotlin: Sign in with password](https://supabase.com/docs/reference/kotlin/auth-signinwithpassword)
  - [Supabase Kotlin: Sign up](https://supabase.com/docs/reference/kotlin/auth-signup)
  - [Supabase Kotlin: Reset password](https://supabase.com/docs/reference/kotlin/auth-resetpasswordforemail)
  - [Supabase Kotlin: Update user](https://supabase.com/docs/reference/kotlin/auth-updateuser)
  - [Supabase Kotlin: Initialization and deep links](https://supabase.com/docs/reference/kotlin/initializing)
- Findings relevant to this repository:
  - JetBrains documents Navigation 3 support for Compose Multiplatform 1.10+ and recommends `org.jetbrains.androidx.navigation3:navigation3-ui:1.1.1`; its back stack is UI-owned state.
  - Supabase email/password sign-in and sign-up use the Auth plugin's `signInWith(Email)` and `signUpWith(Email)` APIs.
  - Supabase sign-up may require email confirmation; only a session after sign-up means the account is immediately signed in.
  - Sending a reset email does not change the password; updating requires an authenticated recovery session and correct deep-link handling. This shared-only change will repair the reset-request flow without falsely claiming that the password was changed.
  - Supabase requires per-platform deep-link configuration and callback handling for mobile OTP recovery; those platform modules remain out of scope.
  - Libre already has the Supabase Auth dependency and a client initializer, but no Libre auth service; the screens currently import symbols from a different application.

## Goal
Repair the auth UI so all screens compile in `shared`, connect email/password actions to Libre's existing Supabase client, and use JetBrains Navigation 3 for Splash/Login/Register/Reset navigation.

## Scope
- In scope: auth component resource imports, shared Supabase auth service, Navigation 3 dependency and route host, and the auth screens' current compile/runtime wiring.
- Out of scope: platform-specific deep-link configuration, OAuth provider setup, main/reader screen, and Supabase project credentials/configuration.

## Files likely affected
- `libs.versions.toml`
- `shared/module.yaml`
- `shared/src/App.kt`
- `shared/src/features/auth/component/AuthComponents.kt`
- `shared/src/features/auth/screen/LoginScreen.kt`
- `shared/src/features/auth/screen/RegisterScreen.kt`
- `shared/src/features/auth/screen/ResetPasswordScreen.kt`
- `shared/src/services/SupabaseAuthService.kt`

## Implementation steps
1. Add the documented multiplatform Navigation 3 dependency and a typed, UI-owned route stack.
2. Replace foreign app imports with Libre components/resources and implement the existing email/password operations using `SupabaseService`.
3. Keep reset-email messaging accurate until a recovery deep-link flow is configured.

## Validation
- [x] Run `.\kotlin.bat build -m shared` (JVM and Android targets compile).
- [x] Run `.\kotlin.bat build -m desktopApp`.
- [x] Confirm auth navigation and dependency symbols compile against the project toolchain.
- [ ] Run `.\kotlin.bat test -m shared` (blocked by the local Android SDK reporting Build Tools 37.0.0 as corrupted).

## Risks
- The Supabase client still requires runtime URL and publishable-key initialization; auth requests must report the missing initialization explicitly rather than imply success.
- Password reset email links cannot complete an in-app password change until platform deep links and Supabase redirect URLs are configured.

# Plan: Configure the Supabase Publishable Client

## Research
- Question: Is it appropriate to embed the supplied Supabase key in the shared Android/Desktop client, and how should the client be initialized?
- Sources:
  - [Supabase Kotlin: Initialization](https://supabase.com/docs/reference/kotlin/initializing)
  - [Supabase: API keys](https://supabase.com/docs/guides/getting-started/api-keys)
- Findings relevant to this repository:
  - Supabase's Kotlin client takes the project URL and API key when creating the client.
  - Supabase documents `sb_publishable_...` keys as safe for shipped browser/mobile/desktop clients; secret keys bypass RLS and must remain server-side.
  - `App()` is the common entry point, while `SupabaseService` currently requires explicit initialization and has no call site.

## Goal
Initialize the shared Supabase client at app startup with the user-provided project URL and publishable key.

## Scope
- In scope: default project URL/key configuration, safe repeated initialization, and startup wiring.
- Out of scope: adding any secret/service-role key, changing Supabase policies, or configuring reset-password deep links.

## Files likely affected
- `shared/src/services/SupabaseService.kt`
- `shared/src/App.kt`

## Implementation steps
1. Add the provided URL and publishable key as the default client configuration.
2. Initialize the client from a one-time Compose startup effect and make same-config re-entry safe.

## Validation
- [x] Run `.\kotlin.bat build -m shared`.
- [x] Run `.\kotlin.bat build -m desktopApp`.
- [x] Confirm the app startup path initializes once and custom mismatched reinitialization remains an explicit error.

## Risks
- The publishable key is intentionally client-visible; database safety still depends on Supabase Auth and RLS policies.

# Plan: Extract UI Navigation

## Research
- Question: How should the shared route keys and Navigation 3 host be organized?
- Sources:
  - [JetBrains: Navigation 3 in Compose Multiplatform](https://kotlinlang.org/docs/multiplatform/compose-navigation-3.html)
- Findings relevant to this repository:
  - Navigation 3 uses a UI-owned observable `SnapshotStateList` back stack, and destination keys implement `NavKey`.
  - Existing `App.kt` currently owns all route definitions, stack state, and destination rendering; it can delegate those responsibilities to `ui/navigation`.

## Goal
Create a reusable `ui/navigation` package containing the app route keys and `AppScaffold` Navigation 3 host.

## Scope
- In scope: move existing Splash/Login/Register/Reset routes and stack behavior out of `App.kt`.
- Out of scope: adding new destinations or changing the current auth flow.

## Files likely affected
- `shared/src/App.kt`
- `shared/src/ui/navigation/Routes.kt`
- `shared/src/ui/navigation/AppScaffold.kt`

## Implementation steps
1. Define the existing destinations as shared typed `Routes` keys.
2. Move the Navigation 3 back stack and route content into `AppScaffold`.
3. Keep `App()` responsible for Supabase startup initialization and theme composition.

## Validation
- [x] Run `.\kotlin.bat build -m shared`.
- [x] Run `.\kotlin.bat build -m desktopApp`.
- [x] Confirm route transitions and back-stack behavior compile unchanged.

## Risks
- Route keys remain in-memory, matching the current implementation; process-restored navigation is not introduced.

# Plan: Align Supabase Runtime Dependencies

## Research
- Question: What causes the desktop auth runtime failure for `kotlinx/datetime/serializers/InstantIso8601Serializer`?
- Sources:
  - [Supabase Kotlin 3.2.0 runtime metadata](https://repo1.maven.org/maven2/io/github/jan-tennert/supabase/supabase-kt-jvm/3.2.0/supabase-kt-jvm-3.2.0.pom)
  - [Supabase Kotlin 3.3.0 runtime metadata](https://repo1.maven.org/maven2/io/github/jan-tennert/supabase/supabase-kt-jvm/3.3.0/supabase-kt-jvm-3.3.0.pom)
  - [kotlinx-datetime changelog](https://github.com/Kotlin/kotlinx-datetime/blob/master/CHANGELOG.md)
- Findings relevant to this repository:
  - The resolved desktop runtime classpath contains `kotlinx-datetime-jvm:0.7.1`, but Supabase Kotlin 3.2.0 declares 0.6.2.
  - Supabase Kotlin 3.3.0 declares kotlinx-datetime 0.7.1 and Ktor 3.3.3, matching this runtime line.
  - kotlinx-datetime 0.7.0 removed `kotlinx.datetime.Instant`; 0.7.1 provides a migration alias to `kotlin.time.Instant`. Keeping Supabase 3.2.0 on the newer runtime can produce missing serializer classes.

## Goal
Remove the Supabase/datetime binary mismatch that surfaces during auth requests.

## Scope
- In scope: align Supabase Kotlin and Ktor dependency versions with the resolved datetime 0.7.1 runtime.
- Out of scope: changing authentication UI or Supabase backend configuration.

## Files likely affected
- `libs.versions.toml`

## Implementation steps
1. Upgrade Supabase Kotlin to 3.3.0 and Ktor to its matching 3.3.3 release.
2. Verify shared Android/JVM and desktop compilation against the new dependency line.

## Validation
- [x] Run `.\kotlin.bat build -m shared`.
- [x] Run `.\kotlin.bat build -m desktopApp`.
- [x] Confirm the resolved JVM classpath uses Supabase 3.3.0, kotlinx-datetime 0.7.1, and Ktor 3.3.3.

## Risks
- The dependency upgrade may expose API incompatibilities; both shared platform targets and desktop compilation will verify existing call sites.

# Plan: Theme the Splash Background

## Research
- Question: Which color should the splash screen use so it follows Libre's current light/dark theme?
- Sources:
  - [Android Developers: Material 3 in Compose](https://developer.android.com/develop/ui/compose/designsystems/material3)
- Findings relevant to this repository:
  - Material 3 exposes the active theme's roles through `MaterialTheme.colorScheme`; Libre defines distinct `background` values for light and dark modes.
  - `SplashScreen` currently paints a transparent `Surface`, so its background depends on whatever is behind it.

## Goal
Make the splash screen fill with the active Material theme background.

## Scope
- In scope: change the splash `Surface` background.
- Out of scope: splash layout, artwork, timing, or theme palette.

## Files likely affected
- `shared/src/features/splash/screen/SplashScreen.kt`

## Implementation steps
1. Replace the transparent surface color with `MaterialTheme.colorScheme.background`.
2. Build the shared module.

## Validation
- [x] Run `.\kotlin.bat build -m shared`.

## Risks
- None beyond standard shared Compose compilation.

# Plan: Navigate Authenticated Users to Main

## Research
- Question: How should login and registration success navigate into the app while respecting Supabase email-confirmation behavior?
- Sources:
  - [JetBrains: Navigation 3 in Compose Multiplatform](https://kotlinlang.org/docs/multiplatform/compose-navigation-3.html)
  - [Supabase Kotlin: Sign in with password](https://supabase.com/docs/reference/kotlin/auth-signinwithpassword)
  - [Supabase Kotlin: Sign up](https://supabase.com/docs/reference/kotlin/auth-signup)
- Findings relevant to this repository:
  - Navigation 3 back-stack state is user-owned, so an authenticated transition can replace the auth stack to prevent returning to login with Back.
  - Supabase sign-in creates a user session on success; sign-up may require email confirmation and not create a session.
  - Existing RegisterScreen already distinguishes `SignedIn` from `ConfirmationRequired`; only the former should enter an authenticated MainScreen.

## Goal
Add a minimal MainScreen and navigate to it after successful sign-in or immediately authenticated registration.

## Scope
- In scope: Main route/screen and success callbacks in the current Navigation 3 host.
- Out of scope: reader feed features, logout, and changing email-confirmation settings.

## Files likely affected
- `shared/src/ui/navigation/Routes.kt`
- `shared/src/ui/navigation/AppScaffold.kt`
- `shared/src/features/main/screen/MainScreen.kt`

## Implementation steps
1. Add the Main route and a minimal themed MainScreen.
2. Replace the auth back stack with Main after login or a signed-in registration.
3. Keep confirmation-required registration on the auth flow and show its existing notice.

## Validation
- [x] Run `.\kotlin.bat build -m shared`.
- [x] Run `.\kotlin.bat build -m desktopApp`.

## Risks
- Confirmation-required signup does not have an authenticated session; navigating to Main would falsely imply the user is signed in.

# Plan: Responsive Main Navigation

## Research
- Question: How should MainScreen expose Home, Subscriber, Dashboard, and Library on mobile and desktop?
- Sources:
  - [Android Developers: Material 3 in Compose](https://developer.android.com/develop/ui/compose/designsystems/material3)
  - [Compose Multiplatform Material Icons Extended 1.7.3 metadata](https://repo1.maven.org/maven2/org/jetbrains/compose/material/material-icons-extended/1.7.3/material-icons-extended-1.7.3.pom)
- Findings relevant to this repository:
  - Material 3 provides `NavigationBar` and `NavigationBarItem` for a mobile bottom bar.
  - Compose Multiplatform's `material-icons-extended` dependency is available at 1.7.3; the project uses Compose 1.13.0, so direct icon dependency resolution should remain compatible.
  - `BoxWithConstraints` can switch the layout at a width breakpoint without platform-specific code.

## Goal
Add responsive MainScreen navigation with a mobile bottom bar and desktop left/top navigation.

## Scope
- In scope: four destination labels/icons, responsive layout, and selected destination content.
- Out of scope: real subscriber/dashboard/library data and backend features.

## Files likely affected
- `libs.versions.toml`
- `shared/module.yaml`
- `shared/src/features/main/screen/MainScreen.kt`

## Implementation steps
1. Add Compose Material Icons Extended dependency.
2. Add mobile bottom navigation and desktop left/top navigation.
3. Keep selected destination state and render themed placeholder content.

## Validation
- [x] Run `.\kotlin.bat build -m shared`.
- [x] Run `.\kotlin.bat build -m desktopApp`.

## Risks
- Real feature content is not implemented; placeholders clearly represent destination selection only.

# Plan: Restore Authenticated Startup Route

## Research
- Question: How should splash decide between Main and Login without a transient unauthenticated result?
- Sources:
  - [Supabase Kotlin: Listen to auth events](https://supabase.com/docs/reference/kotlin/auth-onauthstatechange)
  - [Supabase Kotlin: Initialization](https://supabase.com/docs/reference/kotlin/initializing)
- Findings relevant to this repository:
  - Supabase Auth exposes `sessionStatus`, which starts with `Initializing` while stored session state is loaded.
  - `isLoggedIn` should wait for the first status other than `Initializing`, then accept only `SessionStatus.Authenticated`.
  - Splash currently calls `onFinished` after a fixed delay; the navigation callback can await the session check before replacing Splash.

## Goal
Open Main for a restored authenticated session and Login otherwise after splash completes.

## Scope
- In scope: shared auth-session helper and splash completion routing.
- Out of scope: server-side session validation or platform deep-link recovery.

## Files likely affected
- `shared/src/services/SupabaseAuthService.kt`
- `shared/src/ui/navigation/AppScaffold.kt`

## Implementation steps
1. Add `isLoggedIn()` that waits through `SessionStatus.Initializing`.
2. After splash finishes, await `isLoggedIn()` and replace Splash with Main or Login.

## Validation
- [x] Run `.\kotlin.bat build -m shared`.
- [x] Run `.\kotlin.bat build -m desktopApp`.

## Risks
- Stored session refresh failure is treated as not logged in and routes to Login.

## Planning rules

- Complete online research before drafting the execution plan or changing implementation files.
- Start with current official documentation or specifications; use peer-reviewed research and reputable technical publications for broader evidence or context.
- Cite the specific pages or papers used and summarize the relevant finding; do not treat search-result snippets as evidence.
- Cross-check important, version-sensitive claims against the project's actual toolchain and dependency configuration.
- Keep research focused on the task. Do not upload private code, credentials, personal data, or confidential project information to external services.
- If access to external sources is unavailable or no relevant sources exist, document that limitation and ground the plan in repository evidence.
- Identify unknowns before implementation when they affect the approach.
- Separate shared behavior from platform-specific behavior.
- Name the exact files or modules likely to change.
- Include the smallest validation command that proves the behavior.
- Avoid speculative abstractions or dependency changes.
- Update this plan when requirements or discovered constraints change.
