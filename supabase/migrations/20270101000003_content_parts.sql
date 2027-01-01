create table public.content_parts (
    id uuid primary key default gen_random_uuid(),
    content_id uuid not null,
    author_uid uuid not null,
    part_number integer not null check (part_number > 0),
    title text not null check (length(btrim(title)) between 1 and 160),
    metadata jsonb not null default '{}'::jsonb
        constraint content_parts_metadata_object_check
        check (jsonb_typeof(metadata) = 'object'),
    content_format text not null default 'markdown'
        constraint content_parts_format_check
        check (content_format = 'markdown'),
    content text not null default '',
    status text not null default 'draft'
        check (status in ('draft', 'private', 'published', 'pending')),
    banned boolean not null default false,
    cost_type text,
    cost_amount numeric,
    cost_currency text,
    views_count bigint not null default 0 check (views_count >= 0),
    likes_count bigint not null default 0 check (likes_count >= 0),
    dislikes_count bigint not null default 0 check (dislikes_count >= 0),
    comments_count bigint not null default 0 check (comments_count >= 0),
    downloads_count bigint not null default 0 check (downloads_count >= 0),
    create_at timestamptz not null default now(),
    update_at timestamptz not null default now(),
    constraint content_parts_content_number_unique
        unique (content_id, part_number),
    constraint content_parts_id_content_unique
        unique (id, content_id),
    constraint content_parts_content_author_fkey
        foreign key (content_id, author_uid)
        references public.content (id, author_uid) on delete restrict,
    constraint content_parts_cost_check
        check (
            (
                cost_type is null
                and cost_amount is null
                and cost_currency is null
            )
            or (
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
        )
);

create index content_parts_reader_order_idx
    on public.content_parts (content_id, part_number)
    where status = 'published';
create index content_parts_author_reference_idx
    on public.content_parts (content_id, author_uid);

create function public.set_content_part_update_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
    new.update_at := now();
    return new;
end;
$$;

create trigger content_parts_set_update_at
    before update on public.content_parts
    for each row
    execute function public.set_content_part_update_at();

create function public.maintain_content_parts_count()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
    if tg_op = 'INSERT' then
        update public.content
        set total_parts = total_parts + 1
        where id = new.content_id;
    elsif tg_op = 'DELETE' then
        update public.content
        set total_parts = total_parts - 1
        where id = old.content_id;
    elsif new.content_id is distinct from old.content_id then
        update public.content
        set total_parts = total_parts - 1
        where id = old.content_id;

        update public.content
        set total_parts = total_parts + 1
        where id = new.content_id;
    else
        update public.content
        set update_at = now()
        where id = new.content_id;
    end if;

    return null;
end;
$$;

revoke all on function public.maintain_content_parts_count()
    from public, anon, authenticated;

create trigger content_parts_maintain_parent
    after insert or update or delete on public.content_parts
    for each row
    execute function public.maintain_content_parts_count();

create function public.maintain_content_aggregate_counts()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
    v_old_content_id uuid;
    v_new_content_id uuid;
    v_old_views bigint := 0;
    v_old_likes bigint := 0;
    v_old_dislikes bigint := 0;
    v_old_comments bigint := 0;
    v_old_downloads bigint := 0;
    v_new_views bigint := 0;
    v_new_likes bigint := 0;
    v_new_dislikes bigint := 0;
    v_new_comments bigint := 0;
    v_new_downloads bigint := 0;
begin
    if tg_op <> 'INSERT' then
        v_old_content_id := old.content_id;
        v_old_views := old.views_count;
        v_old_likes := old.likes_count;
        v_old_dislikes := old.dislikes_count;
        v_old_comments := old.comments_count;
        v_old_downloads := old.downloads_count;
    end if;

    if tg_op <> 'DELETE' then
        v_new_content_id := new.content_id;
        v_new_views := new.views_count;
        v_new_likes := new.likes_count;
        v_new_dislikes := new.dislikes_count;
        v_new_comments := new.comments_count;
        v_new_downloads := new.downloads_count;
    end if;

    if v_old_content_id is not null
       and v_old_content_id is distinct from v_new_content_id then
        update public.content
        set views_count = views_count - v_old_views,
            likes_count = likes_count - v_old_likes,
            dislikes_count = dislikes_count - v_old_dislikes,
            comments_count = comments_count - v_old_comments,
            downloads_count = downloads_count - v_old_downloads
        where id = v_old_content_id;

        v_old_views := 0;
        v_old_likes := 0;
        v_old_dislikes := 0;
        v_old_comments := 0;
        v_old_downloads := 0;
    end if;

    if v_new_content_id is not null then
        update public.content
        set views_count = views_count + v_new_views - v_old_views,
            likes_count = likes_count + v_new_likes - v_old_likes,
            dislikes_count = dislikes_count + v_new_dislikes - v_old_dislikes,
            comments_count = comments_count + v_new_comments - v_old_comments,
            downloads_count = downloads_count + v_new_downloads - v_old_downloads
        where id = v_new_content_id;
    end if;

    return null;
end;
$$;

revoke all on function public.maintain_content_aggregate_counts()
    from public, anon, authenticated;

create trigger content_parts_aggregate_counters
    after insert or update or delete on public.content_parts
    for each row
    execute function public.maintain_content_aggregate_counts();

alter table public.content_parts enable row level security;
revoke all on public.content_parts from public, anon, authenticated;
grant select on public.content_parts to anon, authenticated;
grant insert (
    content_id,
    author_uid,
    part_number,
    title,
    metadata,
    content_format,
    content,
    status,
    cost_type,
    cost_amount,
    cost_currency
)
    on public.content_parts to authenticated;
grant update (
    part_number,
    title,
    metadata,
    content_format,
    content,
    status,
    cost_type,
    cost_amount,
    cost_currency
)
    on public.content_parts to authenticated;
grant delete on public.content_parts to authenticated;
grant select, insert, update, delete on public.content_parts to service_role;

create policy "Readers can view eligible content parts"
    on public.content_parts
    for select
    to anon, authenticated
    using (
        not banned
        and exists (
            select 1
            from public.content as item
            where item.id = content_parts.content_id
              and not item.banned
              and (
                  item.author_uid = (select auth.uid())
                  or (
                      item.status = 'published'
                      and item.audience_rating = 'general'
                      and item.cost_type = 'free'
                      and content_parts.status = 'published'
                      and coalesce(content_parts.cost_type, item.cost_type) = 'free'
                  )
              )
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

create policy "Authors can add parts to their own content"
    on public.content_parts
    for insert
    to authenticated
    with check (
        not banned
        and exists (
            select 1
            from public.content as item
            join public.user_profile as profile
              on profile.uid = item.author_uid
            where item.id = content_parts.content_id
              and item.author_uid = content_parts.author_uid
              and item.author_uid = (select auth.uid())
              and not item.banned
              and profile.account_type = 'author'
              and not profile.banned
        )
    );

create policy "Authors can update parts of their own content"
    on public.content_parts
    for update
    to authenticated
    using (
        not banned
        and exists (
            select 1
            from public.content as item
            join public.user_profile as profile
              on profile.uid = item.author_uid
            where item.id = content_parts.content_id
              and item.author_uid = content_parts.author_uid
              and item.author_uid = (select auth.uid())
              and not item.banned
              and profile.account_type = 'author'
              and not profile.banned
        )
    )
    with check (
        not banned
        and exists (
            select 1
            from public.content as item
            join public.user_profile as profile
              on profile.uid = item.author_uid
            where item.id = content_parts.content_id
              and item.author_uid = content_parts.author_uid
              and item.author_uid = (select auth.uid())
              and not item.banned
              and profile.account_type = 'author'
              and not profile.banned
        )
    );

create policy "Authors can delete parts of their own content"
    on public.content_parts
    for delete
    to authenticated
    using (
        not banned
        and exists (
            select 1
            from public.content as item
            join public.user_profile as profile
              on profile.uid = item.author_uid
            where item.id = content_parts.content_id
              and item.author_uid = content_parts.author_uid
              and item.author_uid = (select auth.uid())
              and not item.banned
              and profile.account_type = 'author'
              and not profile.banned
        )
    );
