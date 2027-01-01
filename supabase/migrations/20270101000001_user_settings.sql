create table public.user_settings (
    id uuid primary key default gen_random_uuid(),
    uid uuid not null unique references auth.users (id) on delete cascade,
    settings jsonb not null default '{}'::jsonb
        check (jsonb_typeof(settings) = 'object'),
    create_at timestamptz not null default now(),
    update_at timestamptz not null default now()
);

create function public.set_user_settings_update_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
    new.update_at := now();
    return new;
end;
$$;

create trigger user_settings_set_update_at
    before update on public.user_settings
    for each row
    execute function public.set_user_settings_update_at();

create function public.handle_new_auth_user_settings()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
    insert into public.user_settings (uid)
    values (new.id)
    on conflict (uid) do nothing;

    return new;
end;
$$;

revoke all on function public.handle_new_auth_user_settings()
    from public, anon, authenticated;

create trigger on_auth_user_create_settings
    after insert on auth.users
    for each row
    execute function public.handle_new_auth_user_settings();

insert into public.user_settings (uid)
select auth_user.id
from auth.users as auth_user
on conflict (uid) do nothing;

alter table public.user_settings enable row level security;
revoke all on public.user_settings from anon, authenticated;

grant select on public.user_settings to authenticated;
grant update (settings) on public.user_settings to authenticated;
grant select, insert, update, delete on public.user_settings to service_role;

create policy "Users can view their own settings"
    on public.user_settings
    for select
    to authenticated
    using ((select auth.uid()) = uid);

create policy "Users can update their own settings"
    on public.user_settings
    for update
    to authenticated
    using ((select auth.uid()) = uid)
    with check ((select auth.uid()) = uid);
