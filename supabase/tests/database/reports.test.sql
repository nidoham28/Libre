begin;

select plan(20);

select ok(
    (select relrowsecurity from pg_class where oid = 'public.content_reports'::regclass)
    and (
        select relrowsecurity
        from pg_class
        where oid = 'public.content_part_reports'::regclass
    ),
    'content and part reports have row level security enabled'
);

select ok(
    (
        select count(*) = 8
        from pg_attribute
        where attrelid = 'public.content_reports'::regclass
          and attnum > 0
          and not attisdropped
          and attname in (
              'id', 'content_id', 'uid', 'reason', 'details', 'status',
              'create_at', 'update_at'
          )
    )
    and (
        select count(*) = 8
        from pg_attribute
        where attrelid = 'public.content_part_reports'::regclass
          and attnum > 0
          and not attisdropped
          and attname in (
              'id', 'part_id', 'uid', 'reason', 'details', 'status',
              'create_at', 'update_at'
          )
    ),
    'both report tables contain their required fields'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content_reports'::regclass
          and contype = 'f'
          and confrelid = 'public.content'::regclass
    )
    and exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content_part_reports'::regclass
          and contype = 'f'
          and confrelid = 'public.content_parts'::regclass
    ),
    'reports reference their content or part targets'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content_reports'::regclass
          and contype = 'u'
          and lower(pg_get_constraintdef(oid)) = 'unique (uid, content_id)'
    )
    and exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content_part_reports'::regclass
          and contype = 'u'
          and lower(pg_get_constraintdef(oid)) = 'unique (uid, part_id)'
    ),
    'each user can report a target only once'
);

select ok(
    (
        select count(*) = 2
        from pg_constraint
        where conrelid in (
            'public.content_reports'::regclass,
            'public.content_part_reports'::regclass
        )
          and contype = 'c'
          and position('pending' in lower(pg_get_constraintdef(oid))) > 0
          and position('dismissed' in lower(pg_get_constraintdef(oid))) > 0
    ),
    'report status values are constrained'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content_reports'::regclass
          and contype = 'c'
          and position('100' in pg_get_constraintdef(oid)) > 0
    )
    and exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content_reports'::regclass
          and contype = 'c'
          and position('2000' in pg_get_constraintdef(oid)) > 0
    )
    and exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content_part_reports'::regclass
          and contype = 'c'
          and position('100' in pg_get_constraintdef(oid)) > 0
    )
    and exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content_part_reports'::regclass
          and contype = 'c'
          and position('2000' in pg_get_constraintdef(oid)) > 0
    ),
    'report reason and details have bounded lengths'
);

select ok(
    has_table_privilege('authenticated', 'public.content_reports', 'SELECT')
    and has_table_privilege('authenticated', 'public.content_part_reports', 'SELECT'),
    'authenticated users can read their own reports'
);

select ok(
    has_column_privilege('authenticated', 'public.content_reports', 'content_id', 'INSERT')
    and has_column_privilege('authenticated', 'public.content_reports', 'reason', 'INSERT')
    and has_column_privilege('authenticated', 'public.content_part_reports', 'part_id', 'INSERT')
    and has_column_privilege('authenticated', 'public.content_part_reports', 'reason', 'INSERT'),
    'authenticated users can submit reports with a reason'
);

select ok(
    not has_column_privilege('authenticated', 'public.content_reports', 'uid', 'INSERT')
    and not has_column_privilege('authenticated', 'public.content_reports', 'status', 'INSERT')
    and not has_column_privilege('authenticated', 'public.content_part_reports', 'uid', 'INSERT')
    and not has_column_privilege('authenticated', 'public.content_part_reports', 'status', 'INSERT'),
    'clients cannot set report ownership or moderation status'
);

select ok(
    not has_table_privilege('authenticated', 'public.content_reports', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.content_reports', 'DELETE')
    and not has_table_privilege('authenticated', 'public.content_part_reports', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.content_part_reports', 'DELETE'),
    'reporters cannot modify or remove submitted reports'
);

select ok(
    not has_table_privilege('anon', 'public.content_reports', 'SELECT')
    and not has_table_privilege('anon', 'public.content_part_reports', 'SELECT')
    and not has_table_privilege('anon', 'public.content_reports', 'INSERT')
    and not has_table_privilege('anon', 'public.content_part_reports', 'INSERT'),
    'anonymous users cannot access private report records'
);

select ok(
    has_table_privilege('service_role', 'public.content_reports', 'SELECT')
    and has_table_privilege('service_role', 'public.content_reports', 'INSERT')
    and has_table_privilege('service_role', 'public.content_reports', 'DELETE')
    and has_table_privilege('service_role', 'public.content_part_reports', 'SELECT')
    and has_column_privilege('service_role', 'public.content_reports', 'status', 'UPDATE')
    and has_column_privilege('service_role', 'public.content_part_reports', 'status', 'UPDATE')
    and not has_column_privilege('service_role', 'public.content_reports', 'uid', 'UPDATE')
    and not has_column_privilege('service_role', 'public.content_reports', 'content_id', 'UPDATE')
    and not has_column_privilege('service_role', 'public.content_part_reports', 'part_id', 'UPDATE'),
    'trusted moderation services can review report records'
);

select ok(
    exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'content_reports'
          and policyname = 'Users can view their own content reports'
          and position('auth.uid()' in lower(qual)) > 0
    )
    and exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'content_part_reports'
          and policyname = 'Users can view their own part reports'
          and position('auth.uid()' in lower(qual)) > 0
    ),
    'report reads are restricted to the reporter'
);

select ok(
    exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'content_reports'
          and policyname = 'Users can report eligible content'
          and position('can_react_to_content' in lower(with_check)) > 0
    ),
    'content reports require an eligible non-self target'
);

select ok(
    exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'content_part_reports'
          and policyname = 'Users can report eligible content parts'
          and position('can_react_to_content' in lower(with_check)) > 0
          and position('part.status = ''published''' in lower(with_check)) > 0
          and position('not part.banned' in lower(with_check)) > 0
          and position('coalesce(part.cost_type, item.cost_type) = ''free''' in lower(with_check)) > 0
    ),
    'part reports require an eligible published free part'
);

select ok(
    (
        select relrowsecurity
        from pg_class
        where oid = 'public.content_report_counters'::regclass
    )
    and (
        select relrowsecurity
        from pg_class
        where oid = 'public.content_part_report_counters'::regclass
    ),
    'aggregate report totals remain in protected counter tables'
);

select ok(
    exists (
        select 1
        from pg_trigger
        where tgrelid = 'public.content_reports'::regclass
          and tgname = 'content_reports_maintain_count'
          and tgfoid = 'public.maintain_content_report_count()'::regprocedure
          and not tgisinternal
    )
    and exists (
        select 1
        from pg_trigger
        where tgrelid = 'public.content_part_reports'::regclass
          and tgname = 'content_part_reports_maintain_count'
          and tgfoid = 'public.maintain_content_part_report_count()'::regprocedure
          and not tgisinternal
    ),
    'report submissions maintain both private report totals'
);

select ok(
    (
        select prosecdef
        from pg_proc
        where oid = 'public.maintain_content_report_count()'::regprocedure
    )
    and (
        select prosecdef
        from pg_proc
        where oid = 'public.maintain_content_part_report_count()'::regprocedure
    )
    and position('public.content_report_counters' in lower(
        pg_get_functiondef('public.maintain_content_report_count()'::regprocedure)
    )) > 0
    and position('public.content_part_report_counters' in lower(
        pg_get_functiondef('public.maintain_content_part_report_count()'::regprocedure)
    )) > 0,
    'trusted triggers update protected report-count rows'
);

select ok(
    exists (
        select 1
        from pg_trigger
        where tgrelid = 'public.content_reports'::regclass
          and tgname = 'content_reports_set_update_at'
          and not tgisinternal
    )
    and exists (
        select 1
        from pg_trigger
        where tgrelid = 'public.content_part_reports'::regclass
          and tgname = 'content_part_reports_set_update_at'
          and not tgisinternal
    ),
    'moderation status updates receive server timestamps'
);

select ok(
    exists (
        select 1
        from pg_indexes
        where schemaname = 'public'
          and indexname = 'content_reports_moderation_queue_idx'
    )
    and exists (
        select 1
        from pg_indexes
        where schemaname = 'public'
          and indexname = 'content_part_reports_moderation_queue_idx'
    ),
    'moderation queues have stable status/time indexes'
);

select * from finish();

rollback;
