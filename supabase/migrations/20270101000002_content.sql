create table public.content (
    id uuid primary key default gen_random_uuid(),
    author_uid uuid not null references auth.users (id) on delete restrict,
    title text not null check (length(btrim(title)) > 0),
    description text check (description is null or length(description) <= 5000),
    content_type text not null default 'story'
        check (content_type in ('story', 'article')),
    genres text[] not null default '{}'
        check (
            cardinality(genres) <= 12
            and array_position(genres, null) is null
        ),
    language text
        check (
            language is null
            or (
                language = btrim(language)
                and length(language) between 2 and 35
            )
        ),
    audience_rating text not null default 'general'
        check (audience_rating in ('general', '18_plus')),
    cover_image_url text
        check (cover_image_url is null or cover_image_url ~* '^https?://'),
    total_parts bigint not null default 0
        check (total_parts >= 0),
    finished boolean not null default false,
    status text not null default 'draft'
        constraint content_status_check
        check (status in ('draft', 'private', 'published', 'pending')),
    banned boolean not null default false,
    cost_type text not null default 'free'
        check (cost_type in ('free', 'paid')),
    cost_amount numeric,
    cost_currency text,
    metadata jsonb not null default '{}'::jsonb
        constraint content_metadata_object_check
        check (jsonb_typeof(metadata) = 'object'),
    views_count bigint not null default 0 check (views_count >= 0),
    likes_count bigint not null default 0 check (likes_count >= 0),
    dislikes_count bigint not null default 0 check (dislikes_count >= 0),
    comments_count bigint not null default 0 check (comments_count >= 0),
    downloads_count bigint not null default 0 check (downloads_count >= 0),
    create_at timestamptz not null default now(),
    update_at timestamptz not null default now(),
    constraint content_cost_check
        check (
            (
                cost_type = 'free'
                and cost_amount is null
                and cost_currency is null
            )
            or (
                cost_type = 'paid'
                and cost_amount is not null
                and cost_amount > 0
                and cost_amount < 'Infinity'::numeric
                and cost_currency is not null
                and char_length(cost_currency) = 3
                and cost_currency ~ '^[A-Z]{3}$'
            )
        ),
    constraint content_author_pair_unique unique (id, author_uid)
);

create index content_author_status_updated_idx
    on public.content (author_uid, status, update_at desc, id desc)
    where not banned;
create index content_published_created_idx
    on public.content (create_at desc, id desc)
    where status = 'published'
      and not banned
      and audience_rating = 'general'
      and cost_type = 'free';
create index content_genres_idx
    on public.content using gin (genres);

create function public.set_content_update_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
    new.update_at := now();
    return new;
end;
$$;

create trigger content_set_update_at
    before update on public.content
    for each row
    execute function public.set_content_update_at();

alter table public.content enable row level security;
revoke all on public.content from public, anon, authenticated;
grant select on public.content to anon, authenticated;
grant insert (
    author_uid,
    title,
    description,
    content_type,
    genres,
    language,
    audience_rating,
    cover_image_url,
    cost_type,
    cost_amount,
    cost_currency,
    finished,
    status,
    metadata
)
    on public.content to authenticated;
grant update (
    title,
    description,
    content_type,
    genres,
    language,
    audience_rating,
    cover_image_url,
    cost_type,
    cost_amount,
    cost_currency,
    finished,
    status,
    metadata
)
    on public.content to authenticated;
grant select, insert, update, delete on public.content to service_role;

create policy "Readers can view eligible content metadata"
    on public.content
    for select
    to anon, authenticated
    using (
        not banned
        and (
            (
                status = 'published'
                and audience_rating = 'general'
                and cost_type = 'free'
            )
            or author_uid = (select auth.uid())
        )
        and (
            (select auth.uid()) is null
            or exists (
                select 1
                from public.user_profile as profile
                where profile.uid = (select auth.uid())
                  and not profile.banned
            )
        )
    );

create policy "Authors can create their own content"
    on public.content
    for insert
    to authenticated
    with check (
        author_uid = (select auth.uid())
        and not banned
        and exists (
            select 1
            from public.user_profile as profile
            where profile.uid = (select auth.uid())
              and profile.account_type = 'author'
              and not profile.banned
        )
    );

create policy "Authors can update their own content"
    on public.content
    for update
    to authenticated
    using (
        author_uid = (select auth.uid())
        and not banned
        and exists (
            select 1
            from public.user_profile as profile
            where profile.uid = (select auth.uid())
              and profile.account_type = 'author'
              and not profile.banned
        )
    )
    with check (
        author_uid = (select auth.uid())
        and not banned
        and exists (
            select 1
            from public.user_profile as profile
            where profile.uid = (select auth.uid())
              and profile.account_type = 'author'
              and not profile.banned
        )
    );

create table public.content_views (
    id uuid primary key default gen_random_uuid(),
    content_id uuid not null
        references public.content (id) on delete restrict,
    uid uuid not null
        references auth.users (id) on delete restrict,
    event_id uuid not null,
    create_at timestamptz not null default now(),
    constraint content_views_user_event_unique unique (uid, event_id)
);

create index content_views_content_created_idx
    on public.content_views (content_id, create_at desc);

alter table public.content_views enable row level security;
revoke all on public.content_views from public, anon, authenticated;
grant select, insert, update, delete on public.content_views to service_role;

create function public.increment_content_view_count()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
    update public.content
    set views_count = views_count + 1
    where id = new.content_id;

    return new;
end;
$$;

revoke all on function public.increment_content_view_count()
    from public, anon, authenticated;

create trigger content_views_increment_content_count
    after insert on public.content_views
    for each row
    execute function public.increment_content_view_count();

create function public.increment_author_views_count()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
    update public.user_profile as profile
    set views_count = profile.views_count + 1
    from public.content as item
    where item.id = new.content_id
      and profile.uid = item.author_uid;

    return new;
end;
$$;

revoke all on function public.increment_author_views_count()
    from public, anon, authenticated;

create trigger content_views_increment_author_count
    after insert on public.content_views
    for each row
    execute function public.increment_author_views_count();

create function public.record_content_view(
    p_content_id uuid,
    p_event_id uuid
)
returns bigint
language plpgsql
security definer
set search_path = ''
as $$
declare
    v_uid uuid := auth.uid();
    v_existing_content_id uuid;
    v_view_count bigint;
begin
    if v_uid is null then
        raise exception 'Authentication required'
            using errcode = '28000';
    end if;

    if p_event_id is null then
        raise exception 'Event ID is required'
            using errcode = '22023';
    end if;

    if not exists (
        select 1
        from public.user_profile as profile
        where profile.uid = v_uid
          and not profile.banned
    ) then
        raise exception 'Content is unavailable'
            using errcode = 'P0002';
    end if;

    if not exists (
        select 1
        from public.content as item
        where item.id = p_content_id
          and item.status = 'published'
          and item.audience_rating = 'general'
          and item.cost_type = 'free'
          and not item.banned
    ) then
        raise exception 'Content is unavailable'
            using errcode = 'P0002';
    end if;

    insert into public.content_views (content_id, uid, event_id)
    values (p_content_id, v_uid, p_event_id)
    on conflict (uid, event_id) do nothing;

    if not found then
        select view.content_id
        into v_existing_content_id
        from public.content_views as view
        where view.uid = v_uid
          and view.event_id = p_event_id;

        if v_existing_content_id is distinct from p_content_id then
            raise exception 'Event ID has already been used for another content item'
                using errcode = '22023';
        end if;
    end if;

    select item.views_count
    into v_view_count
    from public.content as item
    where item.id = p_content_id;

    return coalesce(v_view_count, 0);
end;
$$;

revoke all on function public.record_content_view(uuid, uuid)
    from public, anon;
grant execute on function public.record_content_view(uuid, uuid)
    to authenticated;
