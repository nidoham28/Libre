# Repository and Agent Guidelines

These are the complete instructions for agents and contributors working in Libre. Start with [`../AGENTS.md`](../AGENTS.md) for the short index and Markdown file map.

## Repository overview

- Libre is an online and offline story and article reading platform.
- Text and images are the currently supported content formats; audio, video, and PDF are future plans, not current support.
- Story genres include horror, romance, adventure, and others; do not treat this example list as exhaustive.
- The product supports general-audience and age-restricted 18+ content. Genre and audience rating are separate classifications.
- The client uses Kotlin Multiplatform, Compose Multiplatform, and the Kotlin Toolchain.
- Android, iOS, Web, and Desktop are target platforms, with support being added progressively.
- The current project configuration declares Android and JVM desktop; do not describe iOS or Web as implemented until project configuration and code confirm that status.
- The server-side technology stack includes Supabase, Cloudflare Workers, and imgbb. Check the actual integration and API contracts before attributing specific responsibilities to a service.
- `shared/` contains common Compose UI, business logic, and shared resources.
- `androidApp/` contains the Android application.
- `desktopApp/` contains the JVM desktop application.
- `supabase/` contains the Supabase CLI configuration, database migrations, Edge Functions, and backend documentation.
- `project.yaml`, module `module.yaml` files, and `libs.versions.toml` configure the Kotlin Toolchain project and dependencies.

## Communication and documentation language

- Always communicate with the user in Bangla in conversation responses.
- Keep repository Markdown (`.md`) documentation in English.
- Do not save conversational replies, chat transcripts, or Bangla-only responses in Markdown files.

## Content and recommendations

- The product roadmap includes structured stories and articles with titles, multiple headings, ordered sections, text, and images. Stories may be composed of ordered parts or pages.
- The roadmap includes personalized recommendations using the Supabase and Cloudflare backend stack. Do not assume the ranking algorithm or the exact responsibility of each service until the backend design or implementation establishes it.
- Reading-consumption activity may support reading progress and recommendations. Collect only data necessary for defined product features, document its use, protect user-specific records with appropriate authorization, and follow applicable privacy and retention requirements.
- Author-facing career metrics should report verified views, likes, and other supported interaction totals. Achievements must use explicitly defined milestones; do not invent thresholds or accept client-provided totals as authoritative.
- The product roadmap includes trending content and creator rankings derived from valid interaction and consumption records. Define the ranking signals, time window, eligibility rules, and abuse safeguards in product/backend requirements; do not assume a particular formula.
- Any user account may follow/subscribe to any author. Follow relationships and followed-author feeds must respect account permissions and content eligibility.
- Content and followed-author lists should support sorting by server-authoritative time, title, and other explicitly supported fields. Use stable tie-breaking so pagination and repeated requests do not arbitrarily reorder equal values.
- A non-banned content item may be served only when it passes normal publication, audience, and entitlement checks. A banned item must never be served through direct lookup, feeds, search, recommendations, followed-author lists, downloads, or offline synchronization; the ban overrides other visibility and access entitlements.
- Ban/unban state and enforcement must be controlled by trusted server-side authorization. Do not rely on client-side hiding or assume moderation permissions beyond the defined account-role policy.
- Keep recommendations and content access consistent with audience ratings; never bypass the access restrictions for 18+ material.
- These are product requirements, not proof of implemented functionality. Inspect the relevant client and server code before describing a capability as available.

## Pricing and content interactions

- Content requirements include free content and paid content with a configurable cost. Do not assume currency, payment provider, price limits, refunds, or purchase flows without an explicit product/backend specification.
- Interaction requirements include likes, dislikes, comments, downloads, views, reports, and future interaction types.
- Treat views and other consumption events as user activity: collect only what product features require, secure it with appropriate authorization, and follow the documented privacy and retention requirements.
- Keep reports private to the appropriate moderation workflow. Apply moderation and audience-rating rules to user-generated comments and other interactions.
- Enforce paid-content entitlements and 18+ access restrictions on trusted server-side paths. Downloads must not bypass those checks, and views/downloads must not be treated as proof of purchase.
- Verify the actual implementation before claiming pricing, payments, interactions, or moderation are available.

## Counters and background processing

- Keep canonical interaction and consumption records in Supabase tables. Treat displayed counters as values derived from or maintained against those records.
- Compute or update counters through trusted server-side/background logic, such as a suitable database-side operation or worker. Choose the concrete mechanism only after evaluating the actual backend design; do not assume a trigger, queue, or scheduled job is already configured.
- Clients may submit authorized interaction events and read resulting counts, but must never directly set or increment authoritative counters.
- Make background processing idempotent and safe to retry so duplicate delivery cannot inflate counts. Define event semantics (including repeated views and unique-reader counts) before implementing aggregation.
- Derive user-related totals from valid, authorized records rather than manually adjusted numbers. Apply database grants and Row Level Security to exposed Supabase tables.

## Account types, roles, and authorization

- Every regular account uses the `user` authorization role. This role is separate from the account type that determines reading/publishing capabilities.
- The `consume` account type can read stories but cannot publish content.
- The `author` account type can read and publish content.
- The `admin` role is reserved exclusively for the project owner and is used only for project maintenance. Do not infer author permissions from the `admin` role.
- Treat role and account-type assignment as trusted server-side operations. Never trust permissions supplied or changed by a client, and never allow regular users to grant themselves `admin` or publishing access.
- Keep personal profile fields such as date of birth and gender private. A self-reported birth date is not age verification; do not use it to bypass the defined 18+ access-control requirements.
- Expose only explicitly approved profile fields through user-search or public author-directory endpoints; always exclude banned accounts from discovery and serving.
- Enforce access on the server and database, not only by hiding client UI. For Supabase tables exposed to clients, configure grants and Row Level Security policies for the intended roles and account types.
- Keep privileged service credentials on the server; never include them in the multiplatform client.
- The allowed account-type transitions, author onboarding, and any additional reader interactions are separate product policies; do not assume them without an explicit requirement.
- These rules describe the intended policy. Verify the actual authentication and authorization implementation before claiming it is enforced.

## Database identifiers and timestamps

- Use `uid` for references to authenticated users; do not introduce `user_id`. `user_profile.uid` is the intentional one-to-one profile primary-key exception.
- Use `id` as the primary key for an entity row.
- Name foreign keys for the referenced entity with the `<entity>_id` convention, such as `story_id` or `content_id`. In interaction records, use `uid` for the actor and the appropriate `<entity>_id` for the target.
- Use `create_at` and `update_at` for creation and last-update timestamps. Keep these names consistent; do not substitute `created_at` or `updated_at`.
- Generate authoritative persisted timestamps on the server/database in UTC. Client-provided clock values must not determine canonical creation, update, or consumption-event time.
- Use server-authoritative timestamps for time-based sorting, feed/serving order, recency windows, and trending calculations. Define metric-based ordering separately and derive its inputs from verified records.
- Apply these conventions consistently in database schemas, API payloads, and client models; map names explicitly at integration boundaries if an external system requires a different field name.

## Required workflow

1. Read the relevant repository files and instructions before planning.
2. Research the task online before drafting an execution plan or implementing a change.
3. Use current, authoritative sources first: official JetBrains, Kotlin, Android, library documentation, and standards or specifications. Use peer-reviewed papers and reputable technical publications when they provide relevant evidence or context.
4. Cite specific sources and summarize findings that affect the proposed change in the execution plan. Treat search snippets and unsourced claims as leads, not evidence. Verify version-specific advice against this repository's actual configuration.
5. Implement the smallest complete change, following existing patterns and JetBrains Kotlin conventions.
6. Run the narrowest relevant tests and build; use the full build when shared code or multiple modules are affected.
7. Review the final changes for correctness, generated files, and unrelated modifications.

Research and planning are required for every implementation task, including tasks that appear small. If internet access is unavailable or there are no meaningful external references, state that in the plan and use repository evidence rather than inventing sources.

Never send private source code, credentials, personal data, or confidential project information to external services as part of research.

## Architecture and module boundaries

- Put reusable UI and platform-independent logic in `shared/`.
- Put Android-specific integration in `androidApp/`.
- Put desktop-specific integration in `desktopApp/`.
- Platform modules may depend on `shared/`; `shared/` must not depend on platform modules.
- Treat `androidApp/` and `desktopApp/` as read-only unless the task explicitly targets that module. Do not modify either module for shared-only work.
- Use descriptive package names under `com.nidoham.libre`.
- Preserve the product's online/offline reading capability when changing reading flows. Do not invent offline caching, synchronization, or conflict-resolution behavior; follow the existing implementation and product requirements.
- Do not describe audio, video, or PDF as supported until the feature is implemented and verified.
- Clearly label age-restricted content and ensure access controls do not expose it to underage users; follow applicable laws and platform policies. Do not assume a particular age-verification mechanism without a product or technical requirement.
- Do not equate general-audience classification with child-directed content.

## Kotlin and Compose conventions

- Follow JetBrains Kotlin style and IDE formatting.
- Prefer immutable data and explicit types at public boundaries.
- Keep composables small and stateless when practical; hoist state and side effects when ownership is clear.
- Use `remember`, `derivedStateOf`, and state holders only when they address a concrete lifecycle or recomposition need.
- Use `MaterialTheme`, consistent spacing, and generated resource accessors.
- Avoid blocking I/O and other long-running work on the UI thread.
- Keep one primary responsibility per file or section. Do not place generated code under handwritten source directories.

## Dependencies and project configuration

- Declare shared dependency versions in `libs.versions.toml`.
- Configure module dependencies through `module.yaml`.
- Prefer existing libraries over new dependencies and abstractions when they satisfy the requirement.
- Do not introduce Gradle configuration unless the task explicitly requires changing the Kotlin Toolchain project.
- Do not edit files under `build/` or other generated output.
- Keep Supabase schema changes in ordered SQL migrations under `supabase/migrations/`, and keep Edge Functions under `supabase/functions/`.
- Verify Supabase migration and Edge Function changes with the Supabase CLI/local stack when available. Never run destructive local reset commands against a remote or production project.

## Validation

Use the project wrapper from the repository root.

### Windows

```powershell
.\kotlin.bat build
.\kotlin.bat test
.\kotlin.bat test -m shared
```

### macOS and Linux

```shell
./kotlin build
./kotlin test
./kotlin test -m shared
```

Run the narrowest relevant test first. Run the full build for shared or cross-module changes. Add focused tests for new behavior and regressions, and check that no generated build output is included in the changes.

## Change quality

- Make focused changes that satisfy the request and preserve unrelated behavior.
- Preserve public APIs unless a breaking change is required.
- Surface errors explicitly; avoid silent failures and success-shaped fallbacks.
- Do not commit secrets, environment-specific values, generated output, or unrelated local IDE state.
- Keep documentation accurate, structured, and consistent with actual project configuration.
