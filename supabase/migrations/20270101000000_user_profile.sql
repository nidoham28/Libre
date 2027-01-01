create table public.user_profile (
    uid uuid primary key references auth.users (id) on delete cascade,
    account_role text not null default 'user'
        check (account_role in ('user', 'admin')),
    account_type text not null default 'consume'
        check (account_type in ('consume', 'author')),
    username text
        check (
            username is null
            or (
                length(btrim(username)) between 3 and 32
                and username = btrim(username)
                and username !~ '[[:space:]]'
            )
        ),
    display_name text
        check (
            display_name is null
            or length(btrim(display_name)) between 1 and 80
        ),
    biography text check (biography is null or length(biography) <= 500),
    avatar_url text
        check (avatar_url is null or avatar_url ~* '^https?://'),
    cover_url text
        check (cover_url is null or cover_url ~* '^https?://'),
    date_of_birth date,
    gender text check (gender is null or length(gender) <= 50),
    country text check (country is null or length(country) <= 100),
    language text check (language is null or length(language) <= 35),
    banned boolean not null default false,
    subscriber_count bigint not null default 0
        check (subscriber_count >= 0),
    likes_count bigint not null default 0
        check (likes_count >= 0),
    views_count bigint not null default 0
        check (views_count >= 0),
    download_count bigint not null default 0
        check (download_count >= 0),
    comments_count bigint not null default 0
        check (comments_count >= 0),
    dislikes_count bigint not null default 0
        check (dislikes_count >= 0),
    create_at timestamptz not null default now(),
    update_at timestamptz not null default now()
);

create unique index user_profile_username_lower_unique_idx
    on public.user_profile (lower(username))
    where username is not null;

create index user_profile_username_prefix_idx
    on public.user_profile (lower(username) text_pattern_ops)
    where not banned and username is not null;

create index user_profile_display_name_prefix_idx
    on public.user_profile (lower(display_name) text_pattern_ops)
    where not banned and display_name is not null;

create index user_profile_username_sort_idx
    on public.user_profile (lower(username) desc, uid desc)
    where not banned;
create index user_profile_display_name_sort_idx
    on public.user_profile (lower(display_name) desc, uid desc)
    where not banned;
create index user_profile_country_sort_idx
    on public.user_profile (lower(country) desc, uid desc)
    where not banned;
create index user_profile_language_sort_idx
    on public.user_profile (lower(language) desc, uid desc)
    where not banned;
create index user_profile_subscriber_count_sort_idx
    on public.user_profile (subscriber_count desc, uid desc)
    where not banned;
create index user_profile_likes_count_sort_idx
    on public.user_profile (likes_count desc, uid desc)
    where not banned;
create index user_profile_views_count_sort_idx
    on public.user_profile (views_count desc, uid desc)
    where not banned;
create index user_profile_download_count_sort_idx
    on public.user_profile (download_count desc, uid desc)
    where not banned;
create index user_profile_comments_count_sort_idx
    on public.user_profile (comments_count desc, uid desc)
    where not banned;
create index user_profile_dislikes_count_sort_idx
    on public.user_profile (dislikes_count desc, uid desc)
    where not banned;
create index user_profile_create_at_sort_idx
    on public.user_profile (create_at desc, uid desc)
    where not banned;

create function public.set_user_profile_update_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
    new.update_at := now();
    return new;
end;
$$;

create trigger user_profile_set_update_at
    before update on public.user_profile
    for each row
    execute function public.set_user_profile_update_at();

create function public.handle_new_auth_user_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
    insert into public.user_profile (uid)
    values (new.id)
    on conflict (uid) do nothing;

    return new;
end;
$$;

revoke all on function public.handle_new_auth_user_profile()
    from public, anon, authenticated;

create trigger on_auth_user_create_profile
    after insert on auth.users
    for each row
    execute function public.handle_new_auth_user_profile();

insert into public.user_profile (uid)
select auth_user.id
from auth.users as auth_user
on conflict (uid) do nothing;

alter table public.user_profile enable row level security;
revoke all on public.user_profile from anon, authenticated;

grant select on public.user_profile to authenticated;
grant update (
    username,
    display_name,
    biography,
    avatar_url,
    cover_url,
    date_of_birth,
    gender,
    country,
    language
)
    on public.user_profile to authenticated;
grant select, insert, update, delete on public.user_profile to service_role;

create policy "Users can view their own profile"
    on public.user_profile
    for select
    to authenticated
    using ((select auth.uid()) = uid);

create policy "Users can update their own profile"
    on public.user_profile
    for update
    to authenticated
    using ((select auth.uid()) = uid)
    with check ((select auth.uid()) = uid);

create function public.search_users(
    p_query text default null,
    p_country text default null,
    p_language text default null,
    p_account_type text default null,
    p_sort_by text default 'username',
    p_sort_direction text default 'asc',
    p_limit integer default 20,
    p_offset integer default 0
)
returns table (
    uid uuid,
    username text,
    display_name text,
    avatar_url text
)
language plpgsql
security definer
set search_path = ''
as $$
declare
    v_query text;
    v_pattern text;
    v_country text;
    v_language text;
    v_sort_expression text;
    v_sort_direction text := lower(p_sort_direction);
    v_sql text;
begin
    if auth.uid() is null then
        raise exception 'Authentication required'
            using errcode = '28000';
    end if;

    if not exists (
        select 1
        from public.user_profile as caller
        where caller.uid = auth.uid()
          and not caller.banned
    ) then
        raise exception 'User is unavailable'
            using errcode = 'P0002';
    end if;

    if p_query is not null then
        v_query := lower(btrim(p_query));
        if length(v_query) not between 2 and 80 then
            raise exception 'Search query must be between 2 and 80 characters'
                using errcode = '22023';
        end if;
        v_pattern := replace(
            replace(
                replace(v_query, chr(92), chr(92) || chr(92)),
                '%',
                chr(92) || '%'
            ),
            '_',
            chr(92) || '_'
        ) || '%';
    end if;

    if p_country is not null then
        v_country := lower(btrim(p_country));
        if length(v_country) not between 1 and 100 then
            raise exception 'Country filter must be between 1 and 100 characters'
                using errcode = '22023';
        end if;
    end if;

    if p_language is not null then
        v_language := lower(btrim(p_language));
        if length(v_language) not between 1 and 35 then
            raise exception 'Language filter must be between 1 and 35 characters'
                using errcode = '22023';
        end if;
    end if;

    if p_account_type is not null
       and p_account_type not in ('consume', 'author') then
        raise exception 'Invalid account type filter'
            using errcode = '22023';
    end if;

    if p_limit is null or p_limit not between 1 and 50 then
        raise exception 'Limit must be between 1 and 50'
            using errcode = '22023';
    end if;

    if p_offset is null or p_offset not between 0 and 10000 then
        raise exception 'Offset must be between 0 and 10000'
            using errcode = '22023';
    end if;

    if v_sort_direction is null or v_sort_direction not in ('asc', 'desc') then
        raise exception 'Sort direction must be asc or desc'
            using errcode = '22023';
    end if;

    v_sort_expression := case p_sort_by
        when 'username' then 'lower(profile.username)'
        when 'display_name' then 'lower(profile.display_name)'
        when 'country' then 'lower(profile.country)'
        when 'language' then 'lower(profile.language)'
        when 'subscriber_count' then 'profile.subscriber_count'
        when 'likes_count' then 'profile.likes_count'
        when 'views_count' then 'profile.views_count'
        when 'download_count' then 'profile.download_count'
        when 'comments_count' then 'profile.comments_count'
        when 'dislikes_count' then 'profile.dislikes_count'
        when 'create_at' then 'profile.create_at'
        else null
    end;

    if v_sort_expression is null then
        raise exception 'Unsupported sort field'
            using errcode = '22023';
    end if;

    v_sql := format(
        'select profile.uid,
                profile.username,
                profile.display_name,
                profile.avatar_url
         from public.user_profile as profile
         where not profile.banned
           and ($1 is null
                or lower(profile.username) like $1 escape chr(92)
                or lower(profile.display_name) like $1 escape chr(92))
           and ($2 is null or lower(profile.country) = $2)
           and ($3 is null or lower(profile.language) = $3)
           and ($4 is null or profile.account_type = $4)
         order by %s %s, profile.uid %s
         limit $5 offset $6',
        v_sort_expression,
        v_sort_direction,
        v_sort_direction
    );

    return query execute v_sql
        using v_pattern, v_country, v_language, p_account_type, p_limit, p_offset;
end;
$$;

revoke all on function public.search_users(
    text, text, text, text, text, text, integer, integer
) from public, anon;
grant execute on function public.search_users(
    text, text, text, text, text, text, integer, integer
) to authenticated;
