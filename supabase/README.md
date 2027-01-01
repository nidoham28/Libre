# Supabase Backend

This directory contains the local Supabase project configuration, ordered SQL migrations, and Edge Functions. Keep database changes in migrations; do not make untracked schema changes directly in a remote project.

## Current foundation

`20270101000002_content.sql` defines the final content metadata and view-tracking schema directly:

- After the content schema migrations are applied, only non-banned, published, general-audience, free content is available through reader policies; authors can read their own non-banned content.
- Authenticated readers record a view through the `record-content-view` Edge Function, which invokes the `record_content_view` database RPC.
- An `event_id` is an idempotency key per authenticated user. Reusing the same key does not increment the count again.
- The database trigger maintains `content.views_count`; clients have read-only access to eligible content counters and cannot write counter values or raw view events.
- Idempotency prevents accidental retry duplication; it is not abuse prevention. Add and test a product-defined rate limit and view-validity policy before using these counts for rewards, rankings, or other high-impact decisions.

## Content schema

Each schema or interaction feature has one initial SQL migration; its complete table, indexes, policies, and triggers are defined together:

- `20270101000000_user_profile.sql` defines the profile, author counters, signup trigger, search/sort indexes, and user search RPC.
- `20270101000001_user_settings.sql` defines settings, its signup trigger, policies, and defaults.
- `20270101000002_content.sql` defines the final `content` parent table and view-event tracking directly. It includes status (`draft`, `private`, `published`, `pending`), ban/audience/cost fields, metadata, `finished`, `total_parts`, and aggregate counters. `total_parts` counts part records, not Markdown pages.
- `20270101000003_content_parts.sql` defines ordered Markdown parts, metadata, per-part counters, author ownership, access policies, and parent aggregate triggers.
- `20270101000004_reactions.sql` defines canonical `reactions` rows with `id`, `content_id`, `reaction_type` (`like` or `dislike`), server-generated `create_at`, and `uid`. Each user has one current reaction per content and can change or remove it. Only authenticated users can react to another author's non-banned, published, general-audience, free content; users can read only their own reaction row.
- A database trigger updates `content.likes_count`/`dislikes_count` and the content author's profile totals transactionally when a reaction is added, changed, or removed. Clients cannot write the identity/timestamp fields or aggregate counters.
- `20270101000005_comments.sql` defines public comments on eligible content. Signed-in users can create, edit, or remove only their own comments; banned comments and comments on ineligible content are not served. Banning a commenter hides their existing comments and removes them from the totals. Trusted triggers maintain `content.comments_count` and the author's `user_profile.comments_count`. Part-specific comment threads are not included.
- `20270101000006_downloads.sql` defines private `downloads` events for a content item or one of its parts. Clients record through `record_content_download(p_content_id, p_part_id, p_event_id)`; a per-user event ID makes retries idempotent. Only non-banned users can record downloads of another author's published, general-audience, free content/parts. Triggers maintain content, part, and author download totals.
- `20270101000007_reports.sql` defines private `content_reports`, `content_part_reports`, and their aggregate counter tables. Reports are unique per reporter and target. Users can report eligible content/parts by another author and view only their own submissions; trusted moderation services manage review status. Authors can see only permitted aggregate totals.
- Each `content_parts` row has `id`, `content_id`, `author_uid`, `part_number`, part title, JSON `metadata`, `content_format = 'markdown'`, Markdown `content`, status/ban/cost fields, per-part counters, and server-generated timestamps. Markdown can include text, links, standard images, and links to external files such as PDFs; the database stores the Markdown/URL, not the linked file. Part counters are added to the parent aggregates transactionally. Authors may create/edit only their own content and parts.
- Aggregate `report_count` values remain in private `content_report_counters` and `content_part_report_counters` tables so reports are not exposed with public content metadata. Authors can see only totals for their own non-banned content/parts. Neither content table has a `subscriber_count`.

The reader-serving gate is intentionally fail-closed: only non-banned, published, general-audience, free content and its published, non-banned, free parts are available through current reader policies and view recording. Authors can see their own non-banned content regardless of status, audience rating, or price. Paid and `18_plus` items remain unavailable to readers until purchase-entitlement and age-access checks are implemented. Parent costs require `free` with no amount/currency, or `paid` with a positive finite amount and a three-letter uppercase currency code. A part may inherit its parent cost or define a validated override. This validates data shape, not whether a currency or payment method is supported.

`content.views_count`, content-level likes/dislikes, comments, and downloads are backed by their canonical event/record tables and trusted triggers. Part-level downloads and content/part report totals are also maintained from canonical rows. Part-level reaction counters and comment threads remain unimplemented. Do not manually update any counters.

Markdown part example:

```markdown
## Opening

Story text.

![A scene](https://example.com/image.jpg)

[Read the PDF](https://example.com/appendix.pdf)
```

`20270101000000_user_profile.sql` contains the `user_profile` schema, policies, signup trigger, and profile-specific helpers. `uid` is the primary key and references `auth.users`; existing Auth users are backfilled, and an `AFTER INSERT` trigger on `auth.users` creates the default profile row (`account_role = 'user'`, `account_type = 'consume'`) for every new signup.

The profile includes an optional unique, case-insensitive username (available after a user sets it), display name, avatar and cover URLs, biography, date of birth, gender, country, language, account role/type, and a server-managed `banned` flag. Private fields (including date of birth and gender) are only readable by the profile owner; the authenticated `search_users` RPC returns only `uid`, username, display name, and avatar URL for non-banned users. A user's self-reported date of birth is not age verification.

`20270101000001_user_settings.sql` contains the `user_settings` schema, policies, and settings-specific helpers. It backfills existing Auth users and installs a separate settings-only Auth trigger, creating a row with default empty `{}` settings for each new signup. The profile and settings triggers are idempotent and do not trust caller-supplied auth metadata for roles, account types, or settings.

- Users can read their own profile and settings. They may update username, display name, biography, image URLs, date of birth, gender, country, and language in `user_profile`, and the `settings` JSON object in `user_settings`.
- `account_role` (`user` by default), `account_type` (`consume` by default), and `banned` are not client-writable. Assigning `admin` or `author`, or changing ban status, requires a trusted administrative process; the migrations do not designate a project-owner account.
- Banned profiles are excluded from username search and cannot read content, read content counters, record views, or create reactions, comments, downloads, or reports.
- `20270101000000_user_profile.sql` defines author dashboard totals. Related content, reaction, comment, and download migrations maintain those totals from canonical records. Subscriber counts remain zero until a follow relationship source is implemented; do not write totals manually.
- Profile search is case-insensitive and matches username or display-name prefixes; optional exact filters are country, language, and account type (`consume` or `author`). Results are limited to 1-50 rows per request, with offset capped at 10,000.
- Supported `p_sort_by` values are `username`, `display_name`, `country`, `language`, `subscriber_count`, `likes_count`, `views_count`, `download_count`, `comments_count`, `dislikes_count`, and `create_at`. `p_sort_direction` accepts `asc` or `desc`; a stable `uid` tie-breaker keeps ordering deterministic. Country, language, account type, creation time, and counters can affect filtering or ordering but are not returned by the discovery RPC. The RPC continues to expose only `uid`, username, display name, and avatar URL; it never exposes biography, cover URL, date of birth, gender, account role, ban status, update time, or counters.
- The search RPC requires an authenticated, non-banned caller, excludes banned results, escapes wildcard characters in user input, and uses an allowlist for dynamic sort expressions. Add appropriate request rate limits before exposing search at scale.
- Profile and settings records are private to the account for now. A public author directory should expose only explicitly approved profile fields through a separately designed read model.
- `tests/database/user_profile_settings.test.sql` checks the RLS and field-level privilege boundaries for these tables.
- The same database test verifies both signup triggers, their hardened/idempotent functions, default values, and profile/settings backfill coverage.
- `tests/database/reactions.test.sql` checks reaction uniqueness, allowed types, RLS/grants, eligibility gates, and server-maintained content/author totals.
- `tests/database/comments.test.sql`, `tests/database/downloads.test.sql`, and `tests/database/reports.test.sql` check interaction ownership, serving gates, idempotency, privacy, and trigger-maintained counters.

This is a backend foundation, not a complete implementation of product requirements. Purchase entitlements, adult verification, full moderation tooling, part-level reaction/comment features, follows, and trending/recommendation jobs still require explicit schema and authorization design before they can safely serve production data.

## Local development

Install the [Supabase CLI](https://supabase.com/docs/guides/local-development/cli/getting-started), then from the repository root:

```shell
supabase start
supabase db reset
supabase test db
supabase functions serve record-content-view
```

`db reset` recreates the local database and applies all migrations. It is destructive to local database data; do not point it at a remote or production database.

## Edge Function request

Invoke `record-content-view` with a signed-in user's access token:

```http
POST /functions/v1/record-content-view
Authorization: Bearer <user-access-token>
Content-Type: application/json

{
  "content_id": "<content-uuid>",
  "event_id": "<unique-event-uuid>"
}
```

The function accepts no user ID or counter value from the request body. The database derives the user from the validated JWT and updates the count from the inserted event.

## Profile search

Call the `search_users` database RPC with a signed-in user's access token. All arguments are optional and have safe defaults:

```sql
select *
from public.search_users(
    p_query => 'river',
    p_country => 'Canada',
    p_language => 'en',
    p_account_type => 'author',
    p_sort_by => 'display_name',
    p_sort_direction => 'asc',
    p_limit => 20,
    p_offset => 0
);
```

`p_query` must contain 2-80 characters when provided and is matched as an escaped prefix against username and display name. Filters use case-insensitive exact matching. Sort fields and direction are validated; unsupported values and out-of-range pagination fail explicitly. Use bounded pagination and apply application-level request rate limits.

## Deployment

Review migrations before applying them to a linked project. Deploy the database and function through the Supabase CLI:

```shell
supabase link --project-ref <project-ref>
supabase db push
supabase functions deploy record-content-view
```

Do not commit project secrets or service-role credentials. The function uses the caller's access token and public project key; privileged credentials must remain server-side.

## References

- [Supabase User Management](https://supabase.com/docs/guides/auth/managing-user-data)
- [Supabase Row Level Security](https://supabase.com/docs/guides/database/postgres/row-level-security)
- [Supabase CLI database testing](https://supabase.com/docs/guides/local-development/cli/testing-and-linting)
- [PostgreSQL Operator Classes and Operator Families](https://www.postgresql.org/docs/current/indexes-opclass.html)
- [PostgreSQL Pattern Matching](https://www.postgresql.org/docs/current/functions-matching.html)
