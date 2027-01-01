# Agent Index

## Start here

Read [`.ai/guidelines.md`](./.ai/guidelines.md) before planning or changing project files. It contains the complete repository instructions.

Libre is an online/offline story and article reading platform. It supports text and images, genres such as horror, romance, and adventure, and general-audience plus age-restricted 18+ content. Account types: `consume` reads but cannot publish; `author` reads and publishes. Regular accounts use role `user`; `admin` is owner-only for maintenance. Product requirements include author follows, sorted content lists, banned-content exclusion from all serving paths, free/paid content, interaction counts, author achievements, and trending rankings; clients must not directly change counters. Future plans include audio, video, PDF, structured multi-part content, and personalized recommendations using Supabase and Cloudflare. The client uses Kotlin Multiplatform, Compose Multiplatform, and Kotlin Toolchain; Android, iOS, Web, and Desktop are progressive platform targets. The server-side stack also includes imgbb.

## Important instructions

- Always communicate with the user in Bangla in conversation responses. Keep repository `.md` files in English; do not put conversational replies in Markdown files.
- Research relevant topics online before planning or implementing; use trustworthy, cited sources.
- Record research findings and source links in the execution plan before implementation.
- Keep changes focused, and validate them with the project Kotlin Toolchain wrapper.
- Treat `androidApp/` and `desktopApp/` as read-only unless the task explicitly requests changes to one of them.
- All regular accounts use `user`; `admin` is exclusive to the project owner for maintenance.
- Use `uid` for user references, `id` for entity primary keys (`user_profile.uid` is the one-to-one profile exception), `<entity>_id` for foreign keys, `create_at`/`update_at` for server-generated UTC timestamps, and server time for time-based ordering.
- Never send private code, credentials, personal data, or confidential project information to external services.

## Markdown file index

### Project root

- [`AGENTS.md`](./AGENTS.md) — this index and the essential agent rules.
- [`CODE_OF_CONDUCT.md`](./CODE_OF_CONDUCT.md) — community participation and enforcement.
- [`ChangeLog.md`](./ChangeLog.md) — release and unreleased change history.
- [`README.md`](./README.md) — project overview, setup, run, and test commands.
- [`SECURITY.md`](./SECURITY.md) — vulnerability reporting and safe handling.
- [`code-rules.md`](./code-rules.md) — format for file-scoped code rules.

### `.ai/`

- [`.ai/commit-guidelines.md`](./.ai/commit-guidelines.md) — commit subjects, types, and trailers.
- [`.ai/guidelines.md`](./.ai/guidelines.md) — complete agent and development instructions.
- [`.ai/plans.md`](./.ai/plans.md) — execution plan format and research requirements.
- [`.ai/testing.md`](./.ai/testing.md) — test ownership, commands, and validation expectations.

### `supabase/`

- [`supabase/README.md`](./supabase/README.md) — backend setup, migration, Edge Function, and deployment guidance.
