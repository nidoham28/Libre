# Testing Guidelines

## Test ownership

- Put shared behavior tests in the `shared` module when possible.
- Put Android lifecycle, activity, and resource tests in `androidApp`.
- Put desktop windowing and JVM integration tests in `desktopApp`.
- Use Compose previews for visual sanity checks, not as substitutes for assertions.

## Test commands

Run the full suite:

```shell
./kotlin test
```

Run one module:

```shell
./kotlin test -m shared
./kotlin test -m androidApp
./kotlin test -m desktopApp
```

On Windows:

```powershell
.\kotlin.bat test
.\kotlin.bat test -m shared
```

## Change coverage

Add or update tests for:

- New public behavior.
- Regressions and previously failing edge cases.
- State transitions and lifecycle-sensitive behavior.
- Platform-specific branches touched by the change.
- Resource or navigation behavior that can fail silently.

Prefer a few focused assertions over broad snapshots.

## Before completion

1. Run the narrowest test covering the change.
2. Run `./kotlin build` for shared or cross-module changes.
3. Check test and build output for warnings introduced by the change.
4. Confirm no generated build files are part of the diff.
