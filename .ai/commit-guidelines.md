# Commit Guidelines

## Commit message format

Use a concise Conventional Commit subject:

```text
<type>(<scope>): <imperative summary>
```

Examples:

```text
feat(shared): add home screen state
fix(android): preserve activity state after rotation
docs(readme): document desktop setup
test(shared): cover empty search results
refactor(desktop): extract window configuration
chore(build): update Kotlin toolchain settings
```

## Types

- `feat`: A new user-facing or developer-facing feature.
- `fix`: A bug correction.
- `docs`: Documentation only.
- `style`: Formatting or source-style changes without behavior changes.
- `refactor`: Behavior-preserving code restructuring.
- `test`: Test-only additions or corrections.
- `chore`: Build, tooling, dependency, or maintenance changes.
- `ci`: Automation and pipeline changes.
- `perf`: Measurable performance improvement.
- `revert`: Reversion of an earlier commit.

## Scope

Use a module or area such as `shared`, `android`, `desktop`, `build`, `docs`, or `tests`. Omit scope when no meaningful scope exists.

## Subject rules

- Use the imperative mood.
- Use lowercase after the required type/scope prefix.
- Keep it under 72 characters when practical.
- Do not end with a period.

## Body

Add a body for non-trivial changes:

- Explain why the change is needed.
- Summarize behavior rather than restating the diff.
- Link issue or review identifiers when available.
- Describe breaking changes clearly.

## Co-author trailer

Include a co-author trailer when generated through Copilot, followed by a blank line and:

```text
Co-authored-by: Copilot <223556219+Copilot@users.noreply.github.com>
```
