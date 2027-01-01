begin;

select plan(53);

select ok(
    (select relrowsecurity from pg_class where oid = 'public.content'::regclass),
    'content has row level security enabled'
);

select ok(
    (select relrowsecurity from pg_class where oid = 'public.content_parts'::regclass),
    'content_parts has row level security enabled'
);

select ok(
    (
        select relrowsecurity
        from pg_class
        where oid = 'public.content_report_counters'::regclass
    ),
    'content_report_counters has row level security enabled'
);

select ok(
    (
        select relrowsecurity
        from pg_class
        where oid = 'public.content_part_report_counters'::regclass
    ),
    'content_part_report_counters has row level security enabled'
);

select ok(
    has_column_privilege('authenticated', 'public.content', 'status', 'UPDATE'),
    'authors can update their content status'
);

select ok(
    has_column_privilege('authenticated', 'public.content', 'title', 'INSERT'),
    'authors can create content titles'
);

select ok(
    not has_column_privilege('authenticated', 'public.content', 'author_uid', 'UPDATE'),
    'authors cannot reassign content ownership'
);

select ok(
    not has_column_privilege('anon', 'public.content', 'title', 'INSERT'),
    'anonymous users cannot create content'
);

select ok(
    not has_column_privilege('authenticated', 'public.content', 'banned', 'UPDATE'),
    'authors cannot change the content ban status'
);

select ok(
    not has_column_privilege('authenticated', 'public.content', 'total_parts', 'UPDATE'),
    'authors cannot change the server-maintained total_parts'
);

select ok(
    not has_column_privilege('authenticated', 'public.content', 'create_at', 'UPDATE'),
    'authors cannot change the content creation timestamp'
);

select ok(
    not has_column_privilege('authenticated', 'public.content', 'update_at', 'UPDATE'),
    'authors cannot change the content update timestamp'
);

select ok(
    has_column_privilege('authenticated', 'public.content', 'metadata', 'INSERT'),
    'authors can add content metadata'
);

select ok(
    has_column_privilege('authenticated', 'public.content', 'metadata', 'UPDATE'),
    'authors can update content metadata'
);

select ok(
    has_column_privilege('authenticated', 'public.content_parts', 'content', 'INSERT'),
    'authors can create Markdown part bodies'
);

select ok(
    has_column_privilege('authenticated', 'public.content_parts', 'author_uid', 'INSERT'),
    'authors can identify themselves as a part author'
);

select ok(
    not has_column_privilege('authenticated', 'public.content_parts', 'author_uid', 'UPDATE'),
    'authors cannot reassign part ownership'
);

select ok(
    not has_column_privilege('authenticated', 'public.content_parts', 'content_id', 'UPDATE'),
    'authors cannot move a part to a different content item'
);

select ok(
    not has_column_privilege('authenticated', 'public.content_parts', 'update_at', 'UPDATE'),
    'authors cannot change the part update timestamp'
);

select ok(
    not has_column_privilege('authenticated', 'public.content', 'likes_count', 'UPDATE'),
    'clients cannot update aggregate like counts'
);

select ok(
    not has_column_privilege('authenticated', 'public.content', 'views_count', 'UPDATE'),
    'clients cannot update aggregate view counts'
);

select ok(
    not has_column_privilege('authenticated', 'public.content_parts', 'likes_count', 'UPDATE'),
    'clients cannot update part like counts'
);

select ok(
    not has_column_privilege('authenticated', 'public.content_parts', 'views_count', 'UPDATE'),
    'clients cannot update part view counts'
);

select ok(
    has_table_privilege('authenticated', 'public.content_report_counters', 'SELECT'),
    'authors can request their content report totals subject to row policies'
);

select ok(
    not has_table_privilege('anon', 'public.content_report_counters', 'SELECT'),
    'anonymous users cannot read content report totals'
);

select ok(
    exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'content_report_counters'
          and policyname = 'Authors can view their content report totals'
          and qual ilike '%author_uid%'
          and qual ilike '%auth.uid%'
          and qual ilike '%banned%'
    ),
    'content report totals are scoped to active authors'
);

select ok(
    has_table_privilege('authenticated', 'public.content_part_report_counters', 'SELECT'),
    'authors can request their part report totals subject to row policies'
);

select ok(
    not has_table_privilege('anon', 'public.content_part_report_counters', 'SELECT'),
    'anonymous users cannot read part report totals'
);

select ok(
    exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'content_part_report_counters'
          and policyname = 'Authors can view their part report totals'
          and qual ilike '%author_uid%'
          and qual ilike '%auth.uid%'
          and qual ilike '%banned%'
    ),
    'part report totals are scoped to active authors'
);

select ok(
    not has_column_privilege(
        'authenticated',
        'public.content_report_counters',
        'report_count',
        'UPDATE'
    ),
    'clients cannot update content report totals'
);

select ok(
    not has_column_privilege(
        'authenticated',
        'public.content_part_report_counters',
        'report_count',
        'UPDATE'
    ),
    'clients cannot update part report totals'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content'::regclass
          and conname = 'content_status_check'
    ),
    'content status values are constrained'
);

select ok(
    (
        select atttypid = 'bigint'::regtype
        from pg_attribute
        where attrelid = 'public.content'::regclass
          and attname = 'total_parts'
          and not attisdropped
    ),
    'total_parts uses a wide integer count'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content_parts'::regclass
          and conname = 'content_parts_content_number_unique'
    ),
    'part numbers are unique within each content item'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content_parts'::regclass
          and conname = 'content_parts_content_author_fkey'
    ),
    'part author must match its parent content author'
);

select ok(
    exists (
        select 1
        from pg_trigger
        where tgrelid = 'public.content_parts'::regclass
          and tgname = 'content_parts_maintain_parent'
          and not tgisinternal
    ),
    'part changes maintain total_parts'
);

select ok(
    exists (
        select 1
        from pg_trigger
        where tgrelid = 'public.content_parts'::regclass
          and tgname = 'content_parts_aggregate_counters'
          and not tgisinternal
    ),
    'part counters are aggregated on parent content'
);

select ok(
    (
        select atttypid = 'text'::regtype
        from pg_attribute
        where attrelid = 'public.content_parts'::regclass
          and attname = 'content'
          and not attisdropped
    ),
    'part body is stored as Markdown text'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content_parts'::regclass
          and conname = 'content_parts_format_check'
    ),
    'part body format is constrained to Markdown'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content'::regclass
          and conname = 'content_metadata_object_check'
    ),
    'content metadata must be a JSON object'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content_parts'::regclass
          and conname = 'content_parts_metadata_object_check'
    ),
    'part metadata must be a JSON object'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content'::regclass
          and conname = 'content_cost_check'
    ),
    'paid content requires a positive amount and currency code'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content_parts'::regclass
          and conname = 'content_parts_cost_check'
    ),
    'part costs support inheritance or a validated override'
);

select ok(
    not has_column_privilege('authenticated', 'public.content_parts', 'banned', 'UPDATE'),
    'authors cannot change the part ban status'
);

select ok(
    exists (
        select 1
        from pg_trigger
        where tgrelid = 'public.content'::regclass
          and tgname = 'content_initialize_counters'
          and not tgisinternal
    ),
    'new content receives its private report counter row'
);

select ok(
    exists (
        select 1
        from pg_trigger
        where tgrelid = 'public.content_views'::regclass
          and tgname = 'content_views_increment_content_count'
          and not tgisinternal
    ),
    'view events increment the content table aggregate'
);

select ok(
    exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'content'
          and policyname = 'Readers can view eligible content metadata'
          and qual ilike '%banned%'
          and qual ilike '%status%'
          and qual ilike '%audience_rating%'
          and qual ilike '%cost_type%'
    ),
    'content serving excludes banned, unpublished, adult, and paid items'
);

select ok(
    exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'content_parts'
          and policyname = 'Readers can view eligible content parts'
          and qual ilike '%banned%'
          and qual ilike '%status%'
          and qual ilike '%audience_rating%'
          and qual ilike '%cost_type%'
    ),
    'part serving uses parent and part eligibility'
);

select ok(
    position(
        'item.status = ''published'''
        in pg_get_functiondef('public.record_content_view(uuid,uuid)'::regprocedure)
    ) > 0
    and position(
        'item.audience_rating = ''general'''
        in pg_get_functiondef('public.record_content_view(uuid,uuid)'::regprocedure)
    ) > 0
    and position(
        'item.cost_type = ''free'''
        in pg_get_functiondef('public.record_content_view(uuid,uuid)'::regprocedure)
    ) > 0
    and position(
        'not item.banned'
        in pg_get_functiondef('public.record_content_view(uuid,uuid)'::regprocedure)
    ) > 0,
    'view recording enforces the same non-banned free-content gate'
);

select ok(
    not exists (
        select 1
        from pg_attribute
        where attrelid = 'public.content'::regclass
          and attname = 'subscriber_count'
          and not attisdropped
    ),
    'content does not contain author subscriber counts'
);

select ok(
    not exists (
        select 1
        from pg_attribute
        where attrelid = 'public.content_parts'::regclass
          and attname = 'subscriber_count'
          and not attisdropped
    ),
    'content_parts do not contain author subscriber counts'
);

select ok(
    to_regclass('public.content_items') is null,
    'final schema uses the content table name directly'
);

select ok(
    to_regclass('public.content_counters') is null,
    'aggregate counters are stored on content instead of a duplicate table'
);

select * from finish();

rollback;
