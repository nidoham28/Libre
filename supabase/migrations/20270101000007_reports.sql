create table public.content_report_counters (
    content_id uuid primary key
        references public.content (id) on delete restrict,
    report_count bigint not null default 0
        check (report_count >= 0),
    update_at timestamptz not null default now()
);

create table public.content_part_report_counters (
    part_id uuid primary key
        references public.content_parts (id) on delete cascade,
    report_count bigint not null default 0
        check (report_count >= 0),
    update_at timestamptz not null default now()
);

insert into public.content_report_counters (content_id)
select item.id
from public.content as item;

insert into public.content_part_report_counters (part_id)
select part.id
from public.content_parts as part;

create function public.initialize_content_counters()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
    insert into public.content_report_counters (content_id)
    values (new.id);

    return new;
end;
$$;

revoke all on function public.initialize_content_counters()
    from public, anon, authenticated;

create trigger content_initialize_counters
    after insert on public.content
    for each row
    execute function public.initialize_content_counters();

create function public.initialize_content_part_report_counter()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
    insert into public.content_part_report_counters (part_id)
    values (new.id);

    return new;
end;
$$;

revoke all on function public.initialize_content_part_report_counter()
    from public, anon, authenticated;

create trigger content_parts_initialize_report_counter
    after insert on public.content_parts
    for each row
    execute function public.initialize_content_part_report_counter();

create function public.set_report_counter_update_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
    new.update_at := now();
    return new;
end;
$$;

create trigger content_report_counters_set_update_at
    before update on public.content_report_counters
    for each row
    execute function public.set_report_counter_update_at();
create trigger content_part_report_counters_set_update_at
    before update on public.content_part_report_counters
    for each row
    execute function public.set_report_counter_update_at();

alter table public.content_report_counters enable row level security;
alter table public.content_part_report_counters enable row level security;
revoke all on public.content_report_counters, public.content_part_report_counters
    from public, anon, authenticated;
grant select on public.content_report_counters, public.content_part_report_counters
    to authenticated;
grant select, insert, update, delete
    on public.content_report_counters, public.content_part_report_counters
    to service_role;

create policy "Authors can view their content report totals"
    on public.content_report_counters
    for select
    to authenticated
    using (
        exists (
            select 1
            from public.content as item
            join public.user_profile as profile
              on profile.uid = item.author_uid
            where item.id = content_report_counters.content_id
              and item.author_uid = (select auth.uid())
              and not item.banned
              and profile.account_type = 'author'
              and not profile.banned
        )
    );

create policy "Authors can view their part report totals"
    on public.content_part_report_counters
    for select
    to authenticated
    using (
        exists (
            select 1
            from public.content_parts as part
            join public.content as item
              on item.id = part.content_id
             and item.author_uid = part.author_uid
            join public.user_profile as profile
              on profile.uid = part.author_uid
            where part.id = content_part_report_counters.part_id
              and part.author_uid = (select auth.uid())
              and not part.banned
              and not item.banned
              and profile.account_type = 'author'
              and not profile.banned
        )
    );

create table public.content_reports (
    id uuid primary key default gen_random_uuid(),
    content_id uuid not null
        references public.content (id) on delete restrict,
    uid uuid not null default auth.uid()
        references auth.users (id) on delete cascade,
    reason text not null
        check (
            char_length(reason) between 1 and 100
            and length(btrim(reason)) > 0
        ),
    details text
        check (details is null or char_length(details) <= 2000),
    status text not null default 'pending'
        check (status in ('pending', 'reviewed', 'action_taken', 'dismissed')),
    create_at timestamptz not null default now(),
    update_at timestamptz not null default now(),
    constraint content_reports_user_content_unique unique (uid, content_id)
);

create table public.content_part_reports (
    id uuid primary key default gen_random_uuid(),
    part_id uuid not null
        references public.content_parts (id) on delete restrict,
    uid uuid not null default auth.uid()
        references auth.users (id) on delete cascade,
    reason text not null
        check (
            char_length(reason) between 1 and 100
            and length(btrim(reason)) > 0
        ),
    details text
        check (details is null or char_length(details) <= 2000),
    status text not null default 'pending'
        check (status in ('pending', 'reviewed', 'action_taken', 'dismissed')),
    create_at timestamptz not null default now(),
    update_at timestamptz not null default now(),
    constraint content_part_reports_user_part_unique unique (uid, part_id)
);

create index content_reports_moderation_queue_idx
    on public.content_reports (status, create_at, id);
create index content_part_reports_moderation_queue_idx
    on public.content_part_reports (status, create_at, id);

alter table public.content_reports enable row level security;
alter table public.content_part_reports enable row level security;

revoke all on public.content_reports from public, anon, authenticated;
revoke all on public.content_part_reports from public, anon, authenticated;
grant select on public.content_reports to authenticated;
grant insert (content_id, reason, details)
    on public.content_reports to authenticated;
grant select on public.content_part_reports to authenticated;
grant insert (part_id, reason, details)
    on public.content_part_reports to authenticated;
revoke all on public.content_reports, public.content_part_reports
    from service_role;
grant select, insert, delete
    on public.content_reports, public.content_part_reports to service_role;
grant update (status)
    on public.content_reports, public.content_part_reports to service_role;

create policy "Users can view their own content reports"
    on public.content_reports
    for select
    to authenticated
    using (uid = (select auth.uid()));

create policy "Users can report eligible content"
    on public.content_reports
    for insert
    to authenticated
    with check (
        uid = (select auth.uid())
        and public.can_react_to_content(content_id)
    );

create policy "Users can view their own part reports"
    on public.content_part_reports
    for select
    to authenticated
    using (uid = (select auth.uid()));

create policy "Users can report eligible content parts"
    on public.content_part_reports
    for insert
    to authenticated
    with check (
        uid = (select auth.uid())
        and exists (
            select 1
            from public.content_parts as part
            join public.content as item
              on item.id = part.content_id
            where part.id = content_part_reports.part_id
              and part.status = 'published'
              and not part.banned
              and coalesce(part.cost_type, item.cost_type) = 'free'
              and public.can_react_to_content(item.id)
        )
    );

create function public.set_report_update_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
    if new.id is distinct from old.id
       or new.uid is distinct from old.uid
       or new.reason is distinct from old.reason
       or new.details is distinct from old.details
       or new.create_at is distinct from old.create_at then
        raise exception 'Report identity and submission fields are immutable';
    end if;

    new.update_at := now();
    return new;
end;
$$;

revoke all on function public.set_report_update_at()
    from public, anon, authenticated;

create trigger content_reports_set_update_at
    before update on public.content_reports
    for each row
    execute function public.set_report_update_at();
create trigger content_part_reports_set_update_at
    before update on public.content_part_reports
    for each row
    execute function public.set_report_update_at();

create function public.maintain_content_report_count()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
    v_content_id uuid;
    v_delta bigint;
begin
    if tg_op = 'INSERT' then
        v_content_id := new.content_id;
        v_delta := 1;
    else
        v_content_id := old.content_id;
        v_delta := -1;
    end if;

    update public.content_report_counters
    set report_count = report_count + v_delta
    where content_id = v_content_id;

    if not found then
        raise exception 'Content report counter is unavailable';
    end if;

    return null;
end;
$$;

create function public.maintain_content_part_report_count()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
    v_part_id uuid;
    v_delta bigint;
begin
    if tg_op = 'INSERT' then
        v_part_id := new.part_id;
        v_delta := 1;
    else
        v_part_id := old.part_id;
        v_delta := -1;
    end if;

    update public.content_part_report_counters
    set report_count = report_count + v_delta
    where part_id = v_part_id;

    if not found then
        raise exception 'Content part report counter is unavailable';
    end if;

    return null;
end;
$$;

revoke all on function public.maintain_content_report_count()
    from public, anon, authenticated;
revoke all on function public.maintain_content_part_report_count()
    from public, anon, authenticated;

create trigger content_reports_maintain_count
    after insert or delete on public.content_reports
    for each row
    execute function public.maintain_content_report_count();
create trigger content_part_reports_maintain_count
    after insert or delete on public.content_part_reports
    for each row
    execute function public.maintain_content_part_report_count();
