begin;

select plan(29);

select ok(
    (select relrowsecurity from pg_class where oid = 'public.reactions'::regclass),
    'reactions has row level security enabled'
);

select ok(
    (
        select count(*) = 5
        from pg_attribute
        where attrelid = 'public.reactions'::regclass
          and attnum > 0
          and not attisdropped
          and attname in ('id', 'content_id', 'reaction_type', 'create_at', 'uid')
    ),
    'reactions contains the requested five fields'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.reactions'::regclass
          and contype = 'p'
          and lower(pg_get_constraintdef(oid)) = 'primary key (id)'
    ),
    'id is the reactions primary key'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.reactions'::regclass
          and contype = 'f'
          and conkey = array[
              (
                  select attnum
                  from pg_attribute
                  where attrelid = 'public.reactions'::regclass
                    and attname = 'content_id'
              )
          ]::smallint[]
          and confrelid = 'public.content'::regclass
    ),
    'content_id references content'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.reactions'::regclass
          and contype = 'f'
          and conkey = array[
              (
                  select attnum
                  from pg_attribute
                  where attrelid = 'public.reactions'::regclass
                    and attname = 'uid'
              )
          ]::smallint[]
          and confrelid = 'auth.users'::regclass
    ),
    'uid references auth.users'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.reactions'::regclass
          and contype = 'u'
          and lower(pg_get_constraintdef(oid)) = 'unique (uid, content_id)'
    ),
    'each user has at most one reaction per content'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.reactions'::regclass
          and contype = 'c'
          and position('like' in lower(pg_get_constraintdef(oid))) > 0
          and position('dislike' in lower(pg_get_constraintdef(oid))) > 0
    ),
    'reaction_type is constrained to like or dislike'
);

select ok(
    (
        select attnotnull
           and pg_get_expr(defaults.adbin, defaults.adrelid) = 'now()'
        from pg_attribute as attribute
        join pg_attrdef as defaults
          on defaults.adrelid = attribute.attrelid
         and defaults.adnum = attribute.attnum
        where attribute.attrelid = 'public.reactions'::regclass
          and attribute.attname = 'create_at'
    ),
    'create_at is non-null and server-generated'
);

select ok(
    has_table_privilege('authenticated', 'public.reactions', 'SELECT'),
    'authenticated users can read their own reaction rows'
);

select ok(
    has_column_privilege('authenticated', 'public.reactions', 'content_id', 'INSERT'),
    'authenticated users can select a reaction target'
);

select ok(
    has_column_privilege('authenticated', 'public.reactions', 'reaction_type', 'INSERT'),
    'authenticated users can choose the reaction type'
);

select ok(
    not has_column_privilege('authenticated', 'public.reactions', 'uid', 'INSERT'),
    'authenticated users cannot impersonate another reaction owner'
);

select ok(
    has_column_privilege('authenticated', 'public.reactions', 'reaction_type', 'UPDATE'),
    'authenticated users can change their reaction type'
);

select ok(
    not has_column_privilege('authenticated', 'public.reactions', 'id', 'UPDATE')
    and not has_column_privilege('authenticated', 'public.reactions', 'content_id', 'UPDATE')
    and not has_column_privilege('authenticated', 'public.reactions', 'uid', 'UPDATE')
    and not has_column_privilege('authenticated', 'public.reactions', 'create_at', 'UPDATE'),
    'reaction identity, target, owner, and timestamp are immutable to clients'
);

select ok(
    has_table_privilege('authenticated', 'public.reactions', 'DELETE'),
    'authenticated users can remove their own reaction'
);

select ok(
    not has_table_privilege('anon', 'public.reactions', 'SELECT')
    and not has_table_privilege('anon', 'public.reactions', 'INSERT'),
    'anonymous users cannot access reactions'
);

select ok(
    has_table_privilege('service_role', 'public.reactions', 'SELECT')
    and has_table_privilege('service_role', 'public.reactions', 'INSERT'),
    'trusted server processes can access canonical reaction records'
);

select ok(
    exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'reactions'
          and policyname = 'Users can view their own reactions'
          and position('auth.uid()' in lower(qual)) > 0
          and position('uid' in lower(qual)) > 0
    ),
    'reaction reads are restricted to the owning user'
);

select ok(
    exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'reactions'
          and policyname = 'Users can react to eligible content'
          and position('can_react_to_content' in lower(with_check)) > 0
    ),
    'reactions require eligible non-banned content and prevent self-reactions'
);

select ok(
    exists (
        select 1
        from pg_proc
        where oid = 'public.can_react_to_content(uuid)'::regprocedure
          and prosecdef
          and coalesce(array_to_string(proconfig, ','), '') like '%search_path=""%'
          and position('author.banned' in lower(pg_get_functiondef(oid))) > 0
          and position('item.author_uid <>' in lower(pg_get_functiondef(oid))) > 0
          and position('item.status = ''published''' in lower(pg_get_functiondef(oid))) > 0
          and position('item.cost_type = ''free''' in lower(pg_get_functiondef(oid))) > 0
    ),
    'eligibility helper securely checks bans, self-reactions, and serving rules'
);

select ok(
    has_function_privilege(
        'authenticated',
        'public.can_react_to_content(uuid)',
        'EXECUTE'
    )
    and not has_function_privilege(
        'anon',
        'public.can_react_to_content(uuid)',
        'EXECUTE'
    ),
    'only authenticated users can call the eligibility helper'
);

select ok(
    exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'reactions'
          and policyname = 'Users can change their own eligible reactions'
          and qual is not null
          and with_check is not null
    ),
    'reaction updates enforce ownership and eligibility'
);

select ok(
    exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'reactions'
          and policyname = 'Users can remove their own reactions'
          and position('auth.uid()' in lower(qual)) > 0
    ),
    'reaction deletion is restricted to the owner'
);

select ok(
    exists (
        select 1
        from pg_indexes
        where schemaname = 'public'
          and tablename = 'reactions'
          and indexname = 'reactions_content_type_idx'
    ),
    'reactions are indexed by content and type'
);

select ok(
    exists (
        select 1
        from pg_trigger
        where tgrelid = 'public.reactions'::regclass
          and tgname = 'reactions_maintain_counts'
          and not tgisinternal
          and tgfoid = 'public.maintain_reaction_counts()'::regprocedure
    ),
    'reaction changes maintain aggregate counters'
);

select ok(
    (
        select prosecdef
        from pg_proc
        where oid = 'public.maintain_reaction_counts()'::regprocedure
    ),
    'counter trigger runs with trusted database privileges'
);

select ok(
    exists (
        select 1
        from pg_proc
        where oid = 'public.maintain_reaction_counts()'::regprocedure
          and coalesce(array_to_string(proconfig, ','), '') like '%search_path=""%'
    ),
    'counter trigger uses a hardened search path'
);

select ok(
    position('public.content' in lower(
        pg_get_functiondef('public.maintain_reaction_counts()'::regprocedure)
    )) > 0
    and position('likes_count' in lower(
        pg_get_functiondef('public.maintain_reaction_counts()'::regprocedure)
    )) > 0
    and position('dislikes_count' in lower(
        pg_get_functiondef('public.maintain_reaction_counts()'::regprocedure)
    )) > 0
    and position('public.user_profile' in lower(
        pg_get_functiondef('public.maintain_reaction_counts()'::regprocedure)
    )) > 0,
    'canonical reactions update content and author like/dislike totals'
);

select ok(
    not has_function_privilege(
        'authenticated',
        'public.maintain_reaction_counts()',
        'EXECUTE'
    ),
    'authenticated users cannot invoke the counter trigger directly'
);

select * from finish();

rollback;
