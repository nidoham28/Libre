create table public.downloads (
    id uuid primary key default gen_random_uuid(),
    content_id uuid not null
        references public.content (id) on delete restrict,
    part_id uuid,
    uid uuid not null default auth.uid()
        references auth.users (id) on delete cascade,
    event_id uuid not null,
    create_at timestamptz not null default now(),
    constraint downloads_user_event_unique unique (uid, event_id),
    constraint downloads_part_content_fkey
        foreign key (part_id, content_id)
        references public.content_parts (id, content_id) on delete restrict
);

create index downloads_content_created_idx
    on public.downloads (content_id, create_at desc, id desc);
create index downloads_part_created_idx
    on public.downloads (part_id, create_at desc, id desc)
    where part_id is not null;

alter table public.downloads enable row level security;

revoke all on public.downloads from public, anon, authenticated;
grant select on public.downloads to authenticated;
grant select, insert, delete on public.downloads to service_role;

create policy "Users can view their own download events"
    on public.downloads
    for select
    to authenticated
    using (uid = (select auth.uid()));

create function public.record_content_download(
    p_content_id uuid,
    p_part_id uuid,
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
    v_existing_part_id uuid;
    v_download_count bigint;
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
        join public.user_profile as author
          on author.uid = item.author_uid
        where item.id = p_content_id
          and item.author_uid <> v_uid
          and item.status = 'published'
          and item.audience_rating = 'general'
          and item.cost_type = 'free'
          and not item.banned
          and not author.banned
    ) then
        raise exception 'Content is unavailable'
            using errcode = 'P0002';
    end if;

    if p_part_id is not null
       and not exists (
            select 1
            from public.content_parts as part
            join public.content as item
              on item.id = part.content_id
            where part.id = p_part_id
              and part.content_id = p_content_id
              and part.status = 'published'
              and not part.banned
              and coalesce(part.cost_type, item.cost_type) = 'free'
       ) then
        raise exception 'Content part is unavailable'
            using errcode = 'P0002';
    end if;

    insert into public.downloads (content_id, part_id, uid, event_id)
    values (p_content_id, p_part_id, v_uid, p_event_id)
    on conflict (uid, event_id) do nothing;

    if not found then
        select download.content_id, download.part_id
        into v_existing_content_id, v_existing_part_id
        from public.downloads as download
        where download.uid = v_uid
          and download.event_id = p_event_id;

        if v_existing_content_id is distinct from p_content_id
           or v_existing_part_id is distinct from p_part_id then
            raise exception 'Event ID has already been used for another download'
                using errcode = '22023';
        end if;
    end if;

    select item.downloads_count
    into v_download_count
    from public.content as item
    where item.id = p_content_id;

    return coalesce(v_download_count, 0);
end;
$$;

revoke all on function public.record_content_download(uuid, uuid, uuid)
    from public, anon;
grant execute on function public.record_content_download(uuid, uuid, uuid)
    to authenticated;

create function public.maintain_download_counts()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
    v_content_id uuid;
    v_part_id uuid;
    v_uid uuid;
    v_delta bigint;
    v_author_uid uuid;
begin
    if tg_op = 'INSERT' then
        v_content_id := new.content_id;
        v_part_id := new.part_id;
        v_uid := new.uid;
        v_delta := 1;
    else
        v_content_id := old.content_id;
        v_part_id := old.part_id;
        v_uid := old.uid;
        v_delta := -1;
    end if;

    select item.author_uid
    into v_author_uid
    from public.content as item
    where item.id = v_content_id;

    if v_author_uid is null then
        raise exception 'Download content or author is unavailable';
    end if;

    if v_part_id is null then
        update public.content
        set downloads_count = downloads_count + v_delta
        where id = v_content_id;
    else
        update public.content_parts
        set downloads_count = downloads_count + v_delta
        where id = v_part_id
          and content_id = v_content_id;

        if not found then
            raise exception 'Downloaded content part is unavailable';
        end if;
    end if;

    update public.user_profile
    set download_count = download_count + v_delta
    where uid = v_author_uid;

    if not found then
        raise exception 'Download author profile is unavailable';
    end if;

    return null;
end;
$$;

revoke all on function public.maintain_download_counts()
    from public, anon, authenticated;

create trigger downloads_maintain_counts
    after insert or delete on public.downloads
    for each row
    execute function public.maintain_download_counts();
