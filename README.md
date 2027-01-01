# Libre

Libre is an online and offline story and article reading platform. Its client is built with Kotlin Multiplatform, Compose Multiplatform, and the Kotlin Toolchain. The platform targets are Android, iOS, Web, and Desktop, with platform support being added progressively.

The current repository configures Android and JVM desktop clients. iOS and Web are product targets, but are not yet listed as configured targets in the current project modules.

## Product and technology

- **Reading experience:** Stories and articles, available online and offline.
- **Content supported today:** Text and images.
- **Future content formats:** Audio, video, and PDF are planned, but are not current supported formats.
- **Story genres:** Horror, romance, adventure, and other genres; the genre list can grow.
- **Audience ratings:** General-audience and age-restricted 18+ content. Genre and audience rating are separate classifications.
- **Account access:** Regular accounts use the `user` role and have an account type: `consume` can read stories but cannot publish; `author` can read and publish. The separate `admin` role is reserved exclusively for the project owner for project maintenance.
- **Client:** Kotlin Multiplatform and Compose Multiplatform, managed with the Kotlin Toolchain.
- **Target platforms:** Android, iOS, Web, and Desktop, introduced incrementally.
- **Server-side technologies:** Supabase, Cloudflare Workers, and imgbb.

The server-side services support the platform; consult their integration code and API contracts before assuming the responsibility of any individual service. Offline storage, synchronization, and conflict behavior should follow the product and implementation specifications rather than assumptions.

Age-restricted content must be clearly identified and access-controlled for eligible adults in accordance with applicable laws and platform policies. Do not treat general-audience as synonymous with child-directed content.

Account types and role assignment must be enforced by trusted server-side logic, not by client-supplied values. Regular users must not be able to grant themselves publishing access or assign the `admin` role. The `admin` role does not automatically imply author permissions.

## Planned content and recommendations

- **Structured stories and articles:** Content should support a title, multiple headings, ordered sections, text, and images. Stories should support multiple ordered parts or pages so readers can follow long-form content in sequence.
- **Personalized recommendations:** Build an intelligent recommendation capability using the Supabase and Cloudflare backend stack. Reading-consumption activity should inform relevant recommendations; the ranking algorithm and the specific responsibilities of each service should be defined by the backend design.
- **Consumption data:** Collect only the reading activity needed for product features such as reading progress and recommendations. Make collection transparent, protect user-specific activity with appropriate authorization, and follow applicable privacy and retention requirements.
- **Audience safety:** Recommendations and content access must respect audience ratings, including the 18+ access restrictions.
- **Author career metrics:** Give authors access to verified totals for views, likes, and other supported interactions on their content. Support career achievements based on explicitly defined milestones; do not invent achievement thresholds or treat client-provided totals as authoritative.
- **Trending and rankings:** Support trending content and creator rankings based on valid interaction and consumption data. Define ranking signals, time windows, eligibility, and abuse safeguards in the product/backend design rather than hard-coding assumptions.
- **Author following:** Allow any user account to follow or subscribe to any author and receive that author's eligible content in a followed-author feed.
- **Sorting:** Allow followed-author and content lists to be sorted by server-authoritative time, title, and other product-defined fields. Use stable ordering for ties.
- **Banned content:** A non-banned item follows normal publication and access rules. A banned item must never be served, including through direct requests, feeds, search, recommendations, followed-author lists, downloads, or offline synchronization. A ban overrides other access entitlements.
- **Content pricing:** Support free content and paid content with a configurable cost. Currency, payment processing, and purchase rules must follow the product and backend specifications.
- **Content interactions:** Support likes, dislikes, comments, downloads, views, reports, and additional interaction types as the product evolves. Keep reports available to the appropriate moderation workflow rather than exposing them publicly.
- **Access rules:** A download must respect the content's audience rating and, for paid content, the reader's access entitlement. Do not treat a recorded view or download as proof of purchase.
- **Hybrid counting:** Keep the canonical interaction and consumption records in Supabase tables. Calculate or maintain displayed totals through trusted server-side or background logic based on those records; clients may submit authorized events and read totals, but must never directly increment or set counters.
- **Count integrity:** Make processing safe for retries and duplicate delivery. Define what counts as a view, reaction, download, or unique reader, and derive user-related totals from valid records rather than manual adjustments.

These are product requirements, not a claim that the features are already implemented. Verify the current application and server code before treating them as available.

## Project layout

| Path | Purpose |
| --- | --- |
| [`androidApp/`](./androidApp) | Android application, manifest, resources, and launcher. |
| [`desktopApp/`](./desktopApp) | JVM desktop application and desktop resources. |
| [`shared/`](./shared) | Shared Compose UI, business logic, and KMP resources. |
| [`supabase/`](./supabase) | Supabase project configuration, SQL migrations, Edge Functions, and backend setup. |
| [`project.yaml`](./project.yaml) | Kotlin Toolchain project module list. |
| [`libs.versions.toml`](./libs.versions.toml) | Shared dependency versions and aliases. |
| [`.ai/`](./.ai) | Repository-specific coding, testing, planning, and commit guidance. |

## Data and time conventions

- Refer to an authenticated user with `uid`; do not name user references `user_id`.
- Use `id` as an entity's primary key and `<entity>_id` for foreign keys, such as `story_id` or `content_id`. `user_profile.uid` is the one-to-one profile primary-key exception. In an interaction record, use `uid` for the user and `content_id` for the content.
- Use `create_at` and `update_at` for creation and last-update timestamps.
- Generate authoritative timestamps on the server/database in UTC. Do not trust client clocks for stored creation/update or event times.
- Use server-authoritative timestamps for time-based sorting, feeds, serving order, and trending windows. Define non-time ranking signals separately.

## Prerequisites

- A current JetBrains IDE, preferably IntelliJ IDEA or Android Studio.
- A JDK compatible with the Kotlin Toolchain wrapper.
- Android SDK and emulator tooling when developing or testing `androidApp`.

No standalone Gradle or Kotlin installation is required. The checked-in wrappers bootstrap the pinned Kotlin Toolchain.

## Getting started

### Windows

```powershell
.\kotlin.bat build
.\kotlin.bat run -m desktopApp
.\kotlin.bat run -m androidApp
```

### macOS and Linux

```shell
./kotlin build
./kotlin run -m desktopApp
./kotlin run -m androidApp
```

You can also use the run configurations in the IDE run widget.

## Testing

Run the complete test suite:

```shell
./kotlin test
```

Run tests for one module:

```shell
./kotlin test -m androidApp
./kotlin test -m desktopApp
./kotlin test -m shared
```

On Windows, replace `./kotlin` with `.\kotlin.bat`.

## Development conventions

- Keep reusable UI and platform-independent logic in `shared/`.
- Add Android-only implementation under `androidApp/` or platform-specific source sets.
- Add desktop-only implementation under `desktopApp/`.
- Use Compose Material 3 components and resource accessors such as `Res.drawable`.
- Add dependencies to `libs.versions.toml` and reference aliases from module files.
- Use JetBrains/Android Studio Kotlin style and format code with the IDE formatter.
- Keep generated build output out of source changes.

Before opening a merge request or push, run the relevant tests and `./kotlin build` from the repository root.

## References

- [Kotlin Multiplatform](https://www.jetbrains.com/help/kotlin-multiplatform-dev/get-started.html)
- [Compose Multiplatform](https://kotlinlang.org/compose-multiplatform/)
- [Kotlin Toolchain](https://kotlin-toolchain.org/dev/)
- [Supabase Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security)
- [Supabase Postgres Triggers](https://supabase.com/docs/guides/database/postgres/triggers)
- [Cloudflare Workers](https://developers.cloudflare.com/workers/)
- [Cloudflare Queues](https://developers.cloudflare.com/queues/)
- [PostgreSQL Date/Time Functions](https://www.postgresql.org/docs/current/functions-datetime.html)
