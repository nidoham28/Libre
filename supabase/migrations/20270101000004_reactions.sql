create table public.reactions (
    id uuid primary key default gen_random_uuid(),
    content_id uuid not null
        references public.content (id) on delete restrict,
    reaction_type text not null
        check (reaction_type in ('like', 'dislike')),
    create_at timestamptz not null default now(),
    uid uuid not null default auth.uid()
        references auth.users (id) on delete cascade,
    constraint reactions_uid_content_unique unique (uid, content_id)
);

create index reactions_content_type_idx
    on public.reactions (content_id, reaction_type);

alter table public.reactions enable row level security;

revoke all on public.reactions from public, anon, authenticated;
grant select, delete on public.reactions to authenticated;
grant insert (content_id, reaction_type)
    on public.reactions to authenticated;
grant update (reaction_type)
    on public.reactions to authenticated;
grant select, insert, update, delete
    on public.reactions to service_role;

create function public.can_react_to_content(p_content_id uuid)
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
              and item.author_uid <> auth.uid()
              and item.status = 'published'
              and item.audience_rating = 'general'
              and item.cost_type = 'free'
              and not item.banned
              and not author.banned
       );
$$;

revoke all on function public.can_react_to_content(uuid)
    from public, anon, authenticated;
grant execute on function public.can_react_to_content(uuid)
    to authenticated;

create policy "Users can view their own reactions"
    on public.reactions
    for select
    to authenticated
    using ((select auth.uid()) = uid);

create policy "Users can react to eligible content"
    on public.reactions
    for insert
    to authenticated
    with check (
        uid = (select auth.uid())
        and (select public.can_react_to_content(content_id))
    );

create policy "Users can change their own eligible reactions"
    on public.reactions
    for update
    to authenticated
    using (
        uid = (select auth.uid())
        and (select public.can_react_to_content(content_id))
    )
    with check (
        uid = (select auth.uid())
        and (select public.can_react_to_content(content_id))
    );

create policy "Users can remove their own reactions"
    on public.reactions
    for delete
    to authenticated
    using (uid = (select auth.uid()));

create function public.maintain_reaction_counts()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
    v_content_id uuid;
    v_likes_delta bigint := 0;
    v_dislikes_delta bigint := 0;
    v_author_uid uuid;
begin
    if tg_op = 'INSERT' then
        v_content_id := new.content_id;
        v_likes_delta := case when new.reaction_type = 'like' then 1 else 0 end;
        v_dislikes_delta := case when new.reaction_type = 'dislike' then 1 else 0 end;
    elsif tg_op = 'DELETE' then
        v_content_id := old.content_id;
        v_likes_delta := case when old.reaction_type = 'like' then -1 else 0 end;
        v_dislikes_delta := case when old.reaction_type = 'dislike' then -1 else 0 end;
    else
        if old.reaction_type is not distinct from new.reaction_type then
            return null;
        end if;

        v_content_id := new.content_id;
        v_likes_delta :=
            case when new.reaction_type = 'like' then 1 else 0 end
            - case when old.reaction_type = 'like' then 1 else 0 end;
        v_dislikes_delta :=
            case when new.reaction_type = 'dislike' then 1 else 0 end
            - case when old.reaction_type = 'dislike' then 1 else 0 end;
    end if;

    select item.author_uid
    into v_author_uid
    from public.content as item
    where item.id = v_content_id;

    if v_author_uid is null then
        raise exception 'Reaction content or author is unavailable';
    end if;

    update public.content
    set likes_count = likes_count + v_likes_delta,
        dislikes_count = dislikes_count + v_dislikes_delta
    where id = v_content_id;

    update public.user_profile
    set likes_count = likes_count + v_likes_delta,
        dislikes_count = dislikes_count + v_dislikes_delta
    where uid = v_author_uid;

    if not found then
        raise exception 'Reaction author profile is unavailable';
    end if;

    return null;
end;
$$;

revoke all on function public.maintain_reaction_counts()
    from public, anon, authenticated;

create trigger reactions_maintain_counts
    after insert or update or delete on public.reactions
    for each row
    execute function public.maintain_reaction_counts();
