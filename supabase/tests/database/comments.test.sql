begin;

select plan(22);

select ok(
    (select relrowsecurity from pg_class where oid = 'public.comments'::regclass),
    'comments has row level security enabled'
);

select ok(
    (
        select count(*) = 7
        from pg_attribute
        where attrelid = 'public.comments'::regclass
          and attnum > 0
          and not attisdropped
          and attname in (
              'id', 'content_id', 'uid', 'body', 'banned', 'create_at', 'update_at'
          )
    ),
    'comments contains its required fields'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.comments'::regclass
          and contype = 'f'
          and confrelid = 'public.content'::regclass
    ),
    'comments reference content'
);

select ok(
    (
        select attnotnull
           and pg_get_expr(defaults.adbin, defaults.adrelid) = 'now()'
        from pg_attribute as attribute
        join pg_attrdef as defaults
          on defaults.adrelid = attribute.attrelid
         and defaults.adnum = attribute.attnum
        where attribute.attrelid = 'public.comments'::regclass
          and attribute.attname = 'create_at'
    )
    and exists (
        select 1
        from pg_attribute as attribute
        join pg_attrdef as defaults
          on defaults.adrelid = attribute.attrelid
         and defaults.adnum = attribute.attnum
        where attribute.attrelid = 'public.comments'::regclass
          and attribute.attname = 'uid'
          and pg_get_expr(defaults.adbin, defaults.adrelid) = 'auth.uid()'
    ),
    'comment creation time and owner are server-derived'
);

select ok(
    exists (
        select 1
        from pg_constraint
        where conrelid = 'public.comments'::regclass
          and contype = 'c'
          and position('5000' in pg_get_constraintdef(oid)) > 0
          and position('btrim' in lower(pg_get_constraintdef(oid))) > 0
    ),
    'comment bodies are non-empty and length-bounded'
);

select ok(
    has_column_privilege('anon', 'public.comments', 'body', 'SELECT')
    and has_column_privilege('authenticated', 'public.comments', 'body', 'SELECT'),
    'readers can select public comments'
);

select ok(
    has_column_privilege('authenticated', 'public.comments', 'content_id', 'INSERT')
    and has_column_privilege('authenticated', 'public.comments', 'body', 'INSERT'),
    'authenticated users can create comment bodies'
);

select ok(
    not has_column_privilege('authenticated', 'public.comments', 'uid', 'INSERT')
    and not has_column_privilege('authenticated', 'public.comments', 'banned', 'INSERT'),
    'clients cannot choose a comment owner or moderation state'
);

select ok(
    has_column_privilege('authenticated', 'public.comments', 'body', 'UPDATE'),
    'users can edit their comment body'
);

select ok(
    not has_column_privilege('authenticated', 'public.comments', 'id', 'UPDATE')
    and not has_column_privilege('authenticated', 'public.comments', 'content_id', 'UPDATE')
    and not has_column_privilege('authenticated', 'public.comments', 'uid', 'UPDATE')
    and not has_column_privilege('authenticated', 'public.comments', 'banned', 'UPDATE')
    and not has_column_privilege('authenticated', 'public.comments', 'create_at', 'UPDATE')
    and not has_column_privilege('authenticated', 'public.comments', 'update_at', 'UPDATE'),
    'comment ownership, target, moderation, and timestamps are server-controlled'
);

select ok(
    has_table_privilege('authenticated', 'public.comments', 'DELETE'),
    'users can remove their own comments'
);

select ok(
    has_table_privilege('service_role', 'public.comments', 'INSERT')
    and has_table_privilege('service_role', 'public.comments', 'DELETE')
    and has_column_privilege('service_role', 'public.comments', 'banned', 'UPDATE')
    and not has_column_privilege('service_role', 'public.comments', 'uid', 'UPDATE')
    and not has_column_privilege('service_role', 'public.comments', 'content_id', 'UPDATE'),
    'trusted moderation can hide comments but cannot reassign their identity'
);

select ok(
    not has_table_privilege('anon', 'public.comments', 'INSERT'),
    'anonymous users cannot create comments'
);

select ok(
    exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'comments'
          and policyname = 'Readers can view eligible comments'
          and position('can_view_content_comment' in lower(qual)) > 0
    ),
    'comment reads exclude banned comments and ineligible content'
);

select ok(
    exists (
        select 1
        from pg_policies
        where schemaname = 'public'
          and tablename = 'comments'
          and policyname = 'Users can create comments on eligible content'
          and position('auth.uid()' in lower(with_check)) > 0
          and position('can_comment_on_content' in lower(with_check)) > 0
    ),
    'comment insertion enforces ownership and content eligibility'
);

select ok(
    exists (
        select 1
        from pg_proc
        where oid = 'public.can_comment_on_content(uuid)'::regprocedure
          and prosecdef
          and coalesce(array_to_string(proconfig, ','), '') like '%search_path=""%'
          and position('item.status = ''published''' in lower(pg_get_functiondef(oid))) > 0
          and position('item.cost_type = ''free''' in lower(pg_get_functiondef(oid))) > 0
          and position('not author.banned' in lower(pg_get_functiondef(oid))) > 0
    )
    and exists (
        select 1
        from pg_proc
        where oid = 'public.can_view_content_comment(uuid)'::regprocedure
          and prosecdef
          and coalesce(array_to_string(proconfig, ','), '') like '%search_path=""%'
          and position('from public.comments' in lower(pg_get_functiondef(oid))) > 0
          and position('not comment.banned' in lower(pg_get_functiondef(oid))) > 0
          and position('not commenter.banned' in lower(pg_get_functiondef(oid))) > 0
    ),
    'comment eligibility helper checks publication and account/content bans'
);

select ok(
    has_function_privilege(
        'anon',
        'public.can_view_content_comment(uuid)',
        'EXECUTE'
    )
    and has_function_privilege(
        'authenticated',
        'public.can_view_content_comment(uuid)',
        'EXECUTE'
    )
    and has_function_privilege(
        'authenticated',
        'public.can_comment_on_content(uuid)',
        'EXECUTE'
    )
    and not has_function_privilege(
        'anon',
        'public.can_comment_on_content(uuid)',
        'EXECUTE'
    ),
    'helpers are executable only by their intended reader/writer roles'
);

select ok(
    exists (
        select 1
        from pg_trigger
        where tgrelid = 'public.comments'::regclass
          and tgname = 'comments_maintain_counts'
          and not tgisinternal
          and tgfoid = 'public.maintain_comment_counts()'::regprocedure
    ),
    'comment changes maintain aggregate counts'
);

select ok(
    (
        select prosecdef
        from pg_proc
        where oid = 'public.maintain_comment_counts()'::regprocedure
    )
    and position('comments_count' in lower(
        pg_get_functiondef('public.maintain_comment_counts()'::regprocedure)
    )) > 0
    and position('public.user_profile' in lower(
        pg_get_functiondef('public.maintain_comment_counts()'::regprocedure)
    )) > 0,
    'trusted comment trigger updates content and author totals'
);

select ok(
    exists (
        select 1
        from pg_indexes
        where schemaname = 'public'
          and tablename = 'comments'
          and indexname = 'comments_content_created_idx'
    ),
    'comments support stable per-content chronology'
);

select ok(
    exists (
        select 1
        from pg_indexes
        where schemaname = 'public'
          and tablename = 'comments'
          and indexname = 'comments_user_created_idx'
    ),
    'users can efficiently list their comment history'
);

select ok(
    exists (
        select 1
        from pg_trigger
        where tgrelid = 'public.user_profile'::regclass
          and tgname = 'user_profile_hide_banned_comments'
          and not tgisinternal
          and tgfoid = 'public.hide_banned_user_comments()'::regprocedure
    ),
    'banning a user hides their existing comments and updates totals'
);

select * from finish();

rollback;
