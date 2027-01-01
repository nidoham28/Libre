create table public.comments (
    id uuid primary key default gen_random_uuid(),
    content_id uuid not null
        references public.content (id) on delete restrict,
    uid uuid not null default auth.uid()
        references auth.users (id) on delete cascade,
    body text not null
        check (
            char_length(body) between 1 and 5000
            and length(btrim(body)) > 0
        ),
    banned boolean not null default false,
    create_at timestamptz not null default now(),
    update_at timestamptz not null default now()
);

create index comments_content_created_idx
    on public.comments (content_id, create_at desc, id desc)
    where not banned;
create index comments_user_created_idx
    on public.comments (uid, create_at desc, id desc);

alter table public.comments enable row level security;

revoke all on public.comments from public, anon, authenticated;
grant select on public.comments to anon, authenticated;
grant insert (content_id, body)
    on public.comments to authenticated;
grant update (body)
    on public.comments to authenticated;
grant delete on public.comments to authenticated;
revoke all on public.comments from service_role;
grant select, insert, delete on public.comments to service_role;
grant update (body, banned) on public.comments to service_role;

create function public.can_comment_on_content(p_content_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
    select auth.uid() is not null
    and exists (
        select 1
        from public.user_profile as actor
        where actor.uid = auth.uid()
          and not actor.banned
    )
    and exists (
        select 1
        from public.content as item
        join public.user_profile as author
          on author.uid = item.author_uid
        where item.id = p_content_id
          and item.status = 'published'
          and item.audience_rating = 'general'
          and item.cost_type = 'free'
          and not item.banned
          and not author.banned
    );
$$;

revoke all on function public.can_comment_on_content(uuid)
    from public, anon, authenticated;
grant execute on function public.can_comment_on_content(uuid)
    to authenticated;

create function public.can_view_content_comment(p_comment_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
    select exists (
        select 1
        from public.comments as comment
        join public.content as item
          on item.id = comment.content_id
        join public.user_profile as author
          on author.uid = item.author_uid
        join public.user_profile as commenter
          on commenter.uid = comment.uid
        where comment.id = p_comment_id
          and not comment.banned
          and item.status = 'published'
          and item.audience_rating = 'general'
          and item.cost_type = 'free'
          and not item.banned
          and not author.banned
          and not commenter.banned
    )
    and (
        auth.uid() is null
        or exists (
            select 1
            from public.user_profile as viewer
            where viewer.uid = auth.uid()
              and not viewer.banned
        )
    );
$$;

revoke all on function public.can_view_content_comment(uuid)
    from public, anon, authenticated;
grant execute on function public.can_view_content_comment(uuid)
    to anon, authenticated;

create policy "Readers can view eligible comments"
    on public.comments
    for select
    to anon, authenticated
    using (
        public.can_view_content_comment(id)
    );

create policy "Users can create comments on eligible content"
    on public.comments
    for insert
    to authenticated
    with check (
        uid = (select auth.uid())
        and public.can_comment_on_content(content_id)
    );

create policy "Users can update their own comments"
    on public.comments
    for update
    to authenticated
    using (
        uid = (select auth.uid())
        and not banned
        and public.can_view_content_comment(id)
    )
    with check (
        uid = (select auth.uid())
        and not banned
        and public.can_view_content_comment(id)
    );

create policy "Users can delete their own comments"
    on public.comments
    for delete
    to authenticated
    using (uid = (select auth.uid()));

create function public.set_comment_update_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
    if new.id is distinct from old.id
       or new.content_id is distinct from old.content_id
       or new.uid is distinct from old.uid
       or new.create_at is distinct from old.create_at then
        raise exception 'Comment identity fields are immutable';
    end if;

    new.update_at := now();
    return new;
end;
$$;

revoke all on function public.set_comment_update_at()
    from public, anon, authenticated;

create trigger comments_set_update_at
    before update on public.comments
    for each row
    execute function public.set_comment_update_at();

create function public.maintain_comment_counts()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
    v_content_id uuid;
    v_delta bigint := 0;
    v_author_uid uuid;
begin
    if tg_op = 'INSERT' then
        if new.banned then
            return null;
        end if;

        v_content_id := new.content_id;
        v_delta := 1;
    elsif tg_op = 'DELETE' then
        if old.banned then
            return null;
        end if;

        v_content_id := old.content_id;
        v_delta := -1;
    else
        if old.banned is not distinct from new.banned then
            return null;
        end if;

        v_content_id := new.content_id;
        v_delta := case when new.banned then -1 else 1 end;
    end if;

    select item.author_uid
    into v_author_uid
    from public.content as item
    where item.id = v_content_id;

    if v_author_uid is null then
        raise exception 'Comment content or author is unavailable';
    end if;

    update public.content
    set comments_count = comments_count + v_delta
    where id = v_content_id;

    update public.user_profile
    set comments_count = comments_count + v_delta
    where uid = v_author_uid;

    if not found then
        raise exception 'Comment author profile is unavailable';
    end if;

    return null;
end;
$$;

revoke all on function public.maintain_comment_counts()
    from public, anon, authenticated;

create trigger comments_maintain_counts
    after insert or update or delete on public.comments
    for each row
    execute function public.maintain_comment_counts();

create function public.hide_banned_user_comments()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
    if new.banned and not old.banned then
        update public.comments
        set banned = true
        where uid = new.uid
          and not banned;
    end if;

    return new;
end;
$$;

revoke all on function public.hide_banned_user_comments()
    from public, anon, authenticated;

create trigger user_profile_hide_banned_comments
    after update of banned on public.user_profile
    for each row
    when (new.banned and not old.banned)
    execute function public.hide_banned_user_comments();
