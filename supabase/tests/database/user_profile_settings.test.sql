begin;

select plan(28);

select ok(
    (select relrowsecurity from pg_class where oid = 'public.user_profile'::regclass),
    'user_profile has row level security enabled'
);

select ok(
    (select relrowsecurity from pg_class where oid = 'public.user_settings'::regclass),
    'user_settings has row level security enabled'
);

select ok(
    has_column_privilege('authenticated', 'public.user_profile', 'display_name', 'UPDATE'),
    'authenticated users can update display_name'
);

select ok(
    not has_column_privilege('authenticated', 'public.user_profile', 'uid', 'UPDATE'),
    'authenticated users cannot change uid'
);

select ok(
    not has_column_privilege('authenticated', 'public.user_profile', 'create_at', 'UPDATE'),
    'authenticated users cannot change create_at'
);

select ok(
    not has_column_privilege('authenticated', 'public.user_profile', 'update_at', 'UPDATE'),
    'authenticated users cannot change update_at'
);

select ok(
    has_column_privilege('authenticated', 'public.user_profile', 'username', 'UPDATE'),
    'authenticated users can update username'
);

select ok(
    has_column_privilege('authenticated', 'public.user_profile', 'date_of_birth', 'UPDATE'),
    'authenticated users can update their self-reported date of birth'
);

select ok(
    not has_column_privilege('authenticated', 'public.user_profile', 'account_role', 'UPDATE'),
    'authenticated users cannot update account_role'
);

select ok(
    not has_column_privilege('authenticated', 'public.user_profile', 'account_type', 'UPDATE'),
    'authenticated users cannot update account_type'
);

select ok(
    not has_column_privilege('authenticated', 'public.user_profile', 'banned', 'UPDATE'),
    'authenticated users cannot change their banned status'
);

select ok(
    not has_column_privilege('authenticated', 'public.user_profile', 'subscriber_count', 'UPDATE'),
    'authenticated users cannot change subscriber_count'
);

select ok(
    not has_column_privilege('authenticated', 'public.user_profile', 'likes_count', 'UPDATE'),
    'authenticated users cannot change likes_count'
);

select ok(
    not has_column_privilege('authenticated', 'public.user_profile', 'views_count', 'UPDATE'),
    'authenticated users cannot change views_count'
);

select ok(
    not has_column_privilege('authenticated', 'public.user_profile', 'download_count', 'UPDATE'),
    'authenticated users cannot change download_count'
);

select ok(
    not has_column_privilege('authenticated', 'public.user_profile', 'comments_count', 'UPDATE'),
    'authenticated users cannot change comments_count'
);

select ok(
    not has_column_privilege('authenticated', 'public.user_profile', 'dislikes_count', 'UPDATE'),
    'authenticated users cannot change dislikes_count'
);

select ok(
    has_column_privilege('authenticated', 'public.user_settings', 'settings', 'UPDATE'),
    'authenticated users can update their settings field'
);

select ok(
    not has_table_privilege('authenticated', 'public.user_profile', 'INSERT'),
    'authenticated users cannot insert profile rows directly'
);

select ok(
    not has_table_privilege('anon', 'public.user_settings', 'SELECT'),
    'anonymous users cannot read user settings'
);

select ok(
    not has_table_privilege('anon', 'public.user_profile', 'SELECT'),
    'anonymous users cannot read private profile fields'
);

select ok(
    has_function_privilege(
        'authenticated',
        'public.search_users(text,text,text,text,text,text,integer,integer)',
        'EXECUTE'
    ),
    'authenticated users can search profiles'
);

select ok(
    not has_function_privilege(
        'anon',
        'public.search_users(text,text,text,text,text,text,integer,integer)',
        'EXECUTE'
    ),
    'anonymous users cannot search usernames'
);

select ok(
    pg_get_function_result(
        'public.search_users(text,text,text,text,text,text,integer,integer)'::regprocedure
    ) = 'TABLE(uid uuid, username text, display_name text, avatar_url text)',
    'profile search exposes only approved discovery fields'
);

select ok(
    exists (
        select 1
        from pg_trigger
        where tgrelid = 'auth.users'::regclass
          and tgname = 'on_auth_user_create_profile'
          and not tgisinternal
          and tgfoid = 'public.handle_new_auth_user_profile()'::regprocedure
    )
    and exists (
        select 1
        from pg_trigger
        where tgrelid = 'auth.users'::regclass
          and tgname = 'on_auth_user_create_settings'
          and not tgisinternal
          and tgfoid = 'public.handle_new_auth_user_settings()'::regprocedure
    ),
    'Auth user signup triggers create both profile and settings rows'
);

select ok(
    (
        select prosecdef
            and coalesce(array_to_string(proconfig, ','), '') like '%search_path=""%'
            and position('on conflict (uid) do nothing' in lower(pg_get_functiondef(oid))) > 0
        from pg_proc
        where oid = 'public.handle_new_auth_user_profile()'::regprocedure
    )
    and (
        select prosecdef
            and coalesce(array_to_string(proconfig, ','), '') like '%search_path=""%'
            and position('on conflict (uid) do nothing' in lower(pg_get_functiondef(oid))) > 0
        from pg_proc
        where oid = 'public.handle_new_auth_user_settings()'::regprocedure
    ),
    'signup trigger functions are hardened and safe to retry'
);

select ok(
    (
        select position(
            'user' in pg_get_expr(defaults.adbin, defaults.adrelid)
        ) > 0
        from pg_attribute as attribute
        join pg_attrdef as defaults
          on defaults.adrelid = attribute.attrelid
         and defaults.adnum = attribute.attnum
        where attribute.attrelid = 'public.user_profile'::regclass
          and attribute.attname = 'account_role'
    )
    and (
        select position(
            'consume' in pg_get_expr(defaults.adbin, defaults.adrelid)
        ) > 0
        from pg_attribute as attribute
        join pg_attrdef as defaults
          on defaults.adrelid = attribute.attrelid
         and defaults.adnum = attribute.attnum
        where attribute.attrelid = 'public.user_profile'::regclass
          and attribute.attname = 'account_type'
    )
    and (
        select position(
            '{}' in pg_get_expr(defaults.adbin, defaults.adrelid)
        ) > 0
        from pg_attribute as attribute
        join pg_attrdef as defaults
          on defaults.adrelid = attribute.attrelid
         and defaults.adnum = attribute.attnum
        where attribute.attrelid = 'public.user_settings'::regclass
          and attribute.attname = 'settings'
    ),
    'signup creates consume/user defaults and empty settings'
);

select ok(
    not exists (
        select 1
        from auth.users as auth_user
        where not exists (
            select 1
            from public.user_profile as profile
            where profile.uid = auth_user.id
        )
    )
    and not exists (
        select 1
        from auth.users as auth_user
        where not exists (
            select 1
            from public.user_settings as settings
            where settings.uid = auth_user.id
        )
    ),
    'existing Auth users are backfilled with both default rows'
);

select * from finish();

rollback;
