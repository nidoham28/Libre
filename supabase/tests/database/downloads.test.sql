begin;

select plan(21);

select ok(
    (select relrowsecurity from pg_class where oid = 'public.downloads'::regclass),
    'downloads has row level security enabled'
);

select ok(
    (
        select count(*) = 6
        from pg_attribute
        where attrelid = 'public.downloads'::regclass
          and attnum > 0
          and not attisdropped
          and attname in ('id', 'content_id', 'part_id', 'uid', 'event_id', 'create_at')
    ),
    'downloads contains its required event fields'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.downloads'::regclass
          and contype = 'u'
          and lower(pg_get_constraintdef(oid)) = 'unique (uid, event_id)'
    ),
    'download event IDs are idempotent per user'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.downloads'::regclass
          and contype = 'f'
          and confrelid = 'public.content'::regclass
          and conkey = array[
              (
                  select attnum
                  from pg_attribute
                  where attrelid = 'public.downloads'::regclass
                    and attname = 'content_id'
              )
          ]::smallint[]
    ),
    'downloads reference content'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.downloads'::regclass
          and contype = 'f'
          and confrelid = 'public.content_parts'::regclass
          and cardinality(conkey) = 2
          and cardinality(confkey) = 2
    ),
    'part downloads are constrained to the matching content item'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.content_parts'::regclass
          and contype = 'u'
          and lower(pg_get_constraintdef(oid)) = 'unique (id, content_id)'
    ),
    'content parts provide the composite download target key'
);

select ok(
    (
        select attnotnull
           and pg_get_expr(defaults.adbin, defaults.adrelid) = 'now()'
        from pg_attribute as attribute
        join pg_attrdef as defaults
          on defaults.adrelid = attribute.attrelid
         and defaults.adnum = attribute.attnum
        where attribute.attrelid = 'public.downloads'::regclass
          and attribute.attname = 'create_at'
    ),
    'download timestamps are server-generated'
);

select ok(
    has_table_privilege('authenticated', 'public.downloads', 'SELECT'),
    'authenticated users can read their own download events'
);

select ok(
    not has_table_privilege('authenticated', 'public.downloads', 'INSERT')
    and not has_table_privilege('authenticated', 'public.downloads', 'UPDATE')
    and not has_table_privilege('authenticated', 'public.downloads', 'DELETE'),
    'clients cannot directly write or delete download events'
);

select ok(
    not has_table_privilege('anon', 'public.downloads', 'SELECT')
    and not has_table_privilege('anon', 'public.downloads', 'INSERT'),
    'anonymous users cannot access download records'
);

select ok(
    has_table_privilege('service_role', 'public.downloads', 'SELECT')
    and has_table_privilege('service_role', 'public.downloads', 'INSERT')
    and has_table_privilege('service_role', 'public.downloads', 'DELETE'),
    'trusted server processes can manage download events'
);

select ok(
    exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'downloads'
          and policyname = 'Users can view their own download events'
          and position('auth.uid()' in lower(qual)) > 0
    ),
    'download event reads are restricted to the owner'
);

select ok(
    has_function_privilege(
        'authenticated',
        'public.record_content_download(uuid,uuid,uuid)',
        'EXECUTE'
    )
    and not has_function_privilege(
        'anon',
        'public.record_content_download(uuid,uuid,uuid)',
        'EXECUTE'
    ),
    'only authenticated users can record downloads'
);

select ok(
    exists (
        select 1
        from pg_proc
        where oid = 'public.record_content_download(uuid,uuid,uuid)'::regprocedure
          and prosecdef
          and coalesce(array_to_string(proconfig, ','), '') like '%search_path=""%'
    ),
    'download recording runs with a hardened search path'
);

select ok(
    position('profile.banned' in lower(
        pg_get_functiondef('public.record_content_download(uuid,uuid,uuid)'::regprocedure)
    )) > 0
    and position('item.status = ''published''' in lower(
        pg_get_functiondef('public.record_content_download(uuid,uuid,uuid)'::regprocedure)
    )) > 0
    and position('item.audience_rating = ''general''' in lower(
        pg_get_functiondef('public.record_content_download(uuid,uuid,uuid)'::regprocedure)
    )) > 0
    and position('item.cost_type = ''free''' in lower(
        pg_get_functiondef('public.record_content_download(uuid,uuid,uuid)'::regprocedure)
    )) > 0
    and position('not item.banned' in lower(
        pg_get_functiondef('public.record_content_download(uuid,uuid,uuid)'::regprocedure)
    )) > 0,
    'download recording enforces non-banned free published content'
);

select ok(
    position('part.content_id = p_content_id' in lower(
        pg_get_functiondef('public.record_content_download(uuid,uuid,uuid)'::regprocedure)
    )) > 0
    and position('part.status = ''published''' in lower(
        pg_get_functiondef('public.record_content_download(uuid,uuid,uuid)'::regprocedure)
    )) > 0
    and position('not part.banned' in lower(
        pg_get_functiondef('public.record_content_download(uuid,uuid,uuid)'::regprocedure)
    )) > 0
    and position('coalesce(part.cost_type, item.cost_type) = ''free''' in lower(
        pg_get_functiondef('public.record_content_download(uuid,uuid,uuid)'::regprocedure)
    )) > 0,
    'part downloads enforce parent, publication, ban, and cost rules'
);

select ok(
    position('on conflict (uid, event_id) do nothing' in lower(
        pg_get_functiondef('public.record_content_download(uuid,uuid,uuid)'::regprocedure)
    )) > 0
    and position('event id has already been used' in lower(
        pg_get_functiondef('public.record_content_download(uuid,uuid,uuid)'::regprocedure)
    )) > 0,
    'download retries are idempotent and event IDs cannot be reused for another target'
);

select ok(
    exists (
        select 1
        from pg_trigger
        where tgrelid = 'public.downloads'::regclass
          and tgname = 'downloads_maintain_counts'
          and not tgisinternal
          and tgfoid = 'public.maintain_download_counts()'::regprocedure
    ),
    'download events maintain aggregate counts'
);

select ok(
    (
        select prosecdef
        from pg_proc
        where oid = 'public.maintain_download_counts()'::regprocedure
    )
    and position('public.content_parts' in lower(
        pg_get_functiondef('public.maintain_download_counts()'::regprocedure)
    )) > 0
    and position('public.user_profile' in lower(
        pg_get_functiondef('public.maintain_download_counts()'::regprocedure)
    )) > 0,
    'trusted download trigger updates part and author counters'
);

select ok(
    exists (
        select 1
        from pg_indexes
        where schemaname = 'public'
          and tablename = 'downloads'
          and indexname = 'downloads_content_created_idx'
    )
    and exists (
        select 1
        from pg_indexes
        where schemaname = 'public'
          and tablename = 'downloads'
          and indexname = 'downloads_part_created_idx'
    ),
    'download records support content and part event lookups'
);

select ok(
    not has_function_privilege(
        'authenticated',
        'public.maintain_download_counts()',
        'EXECUTE'
    ),
    'authenticated users cannot invoke counter triggers directly'
);

select * from finish();

rollback;
