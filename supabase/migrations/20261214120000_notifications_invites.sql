-- Lanka: in-app notifications and team invites.

create table public.notifications (
  id bigint generated always as identity primary key,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  kind text not null,
  title text not null,
  body text not null default '',
  link text,
  read_at timestamptz,
  created_at timestamptz not null default now()
);
create index on public.notifications (profile_id, created_at desc);

create table public.invites (
  id bigint generated always as identity primary key,
  team_id bigint not null references public.teams(id) on delete cascade,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  role text not null,
  invited_by uuid references public.profiles(id) on delete set null,
  status text not null default 'pending' check (status in ('pending','accepted','declined','cancelled')),
  created_at timestamptz not null default now(),
  decided_at timestamptz
);
create unique index invites_one_pending on public.invites (team_id, profile_id) where status = 'pending';
create index on public.invites (profile_id, status);

alter table public.notifications enable row level security;
alter table public.invites enable row level security;

create policy notif_own_read on public.notifications for select to authenticated using (profile_id = auth.uid());
create policy notif_own_update on public.notifications for update to authenticated
  using (profile_id = auth.uid()) with check (profile_id = auth.uid());
create policy notif_own_delete on public.notifications for delete to authenticated using (profile_id = auth.uid());

create policy invites_read on public.invites for select to authenticated
  using (profile_id = auth.uid() or can_manage_team(team_id));

-- ───────── helpers ─────────

create or replace function public.notify(p uuid, k text, t text, b text, l text)
returns void language sql security definer set search_path = public as $$
  insert into notifications (profile_id, kind, title, body, link)
  select p, k, t, coalesce(b, ''), l where p is not null
$$;
revoke execute on function public.notify(uuid, text, text, text, text) from public, anon, authenticated;

create or replace function public.pname(p uuid) returns text
language sql stable security definer set search_path = public as $$ select coalesce((select name from profiles where id = p), 'Хтось') $$;
create or replace function public.tname(t bigint) returns text
language sql stable security definer set search_path = public as $$ select coalesce((select title from teams where id = t), 'команда') $$;

-- ───────── invites RPC ─────────

create or replace function public.invite_member(t bigint, p uuid, r text)
returns bigint language plpgsql security definer set search_path = public as $$
declare tm teams; i bigint;
begin
  if not can_manage_team(t) then raise exception 'not allowed'; end if;
  select * into tm from teams where id = t;
  if tm.status <> 'recruiting' then raise exception 'recruiting is closed'; end if;
  if not (r = any(tm.open_roles)) then raise exception 'role is not open'; end if;
  if exists (select 1 from members where team_id = t and profile_id = p) then raise exception 'already a member'; end if;
  if tm.assignment_id is not null and not exists (
       select 1 from assignment_students where assignment_id = tm.assignment_id and profile_id = p) then
    raise exception 'invitee is not in this assignment';
  end if;
  insert into invites (team_id, profile_id, role, invited_by) values (t, p, r, auth.uid()) returning id into i;
  return i;
end $$;

create or replace function public.respond_invite(inv bigint, accept boolean)
returns void language plpgsql security definer set search_path = public as $$
declare v invites; tm teams; cnt int;
begin
  select * into v from invites where id = inv for update;
  if v.id is null or v.profile_id <> auth.uid() or v.status <> 'pending' then raise exception 'not allowed'; end if;
  if not accept then
    update invites set status = 'declined', decided_at = now() where id = inv;
    return;
  end if;
  select * into tm from teams where id = v.team_id for update;
  if not (v.role = any(tm.open_roles)) then raise exception 'role is not open'; end if;
  select count(*) into cnt from members where team_id = v.team_id;
  if tm.max_size is not null and cnt >= tm.max_size then raise exception 'team is full'; end if;
  if tm.assignment_id is not null and exists (
       select 1 from members m join teams x on x.id = m.team_id
       where m.profile_id = auth.uid() and x.assignment_id = tm.assignment_id) then
    raise exception 'already in a team for this assignment';
  end if;
  perform set_config('lanka.internal', '1', true);
  insert into members (team_id, profile_id, role) values (v.team_id, auth.uid(), v.role) on conflict do nothing;
  update teams set open_roles = array_remove(open_roles, v.role), owner_id = coalesce(owner_id, auth.uid()) where id = v.team_id;
  update invites set status = 'accepted', decided_at = now() where id = inv;
  update applications set status = 'rejected', decided_at = now()
   where team_id = v.team_id and role = v.role and status = 'pending';
end $$;

create or replace function public.cancel_invite(inv bigint)
returns void language plpgsql security definer set search_path = public as $$
declare v invites;
begin
  select * into v from invites where id = inv;
  if v.id is null or not can_manage_team(v.team_id) then raise exception 'not allowed'; end if;
  update invites set status = 'cancelled', decided_at = now() where id = inv and status = 'pending';
end $$;

create or replace function public.mark_notifications_read()
returns void language sql security definer set search_path = public as $$
  update notifications set read_at = now() where profile_id = auth.uid() and read_at is null
$$;

-- ───────── triggers that notify ─────────

create or replace function public.on_application() returns trigger
language plpgsql security definer set search_path = public as $$
declare owner uuid;
begin
  if tg_op = 'INSERT' then
    select owner_id into owner from teams where id = new.team_id;
    perform notify(owner, 'application_new', 'Нова заявка в «' || tname(new.team_id) || '»',
                   pname(new.profile_id) || ' хоче бути ' || new.role, '/teams/' || new.team_id);
  elsif new.status is distinct from old.status and new.status in ('accepted', 'rejected') then
    perform notify(new.profile_id, 'application_' || new.status,
                   case when new.status = 'accepted' then 'Тебе прийняли в «' || tname(new.team_id) || '»'
                        else 'Заявку в «' || tname(new.team_id) || '» відхилено' end,
                   'Роль: ' || new.role, '/teams/' || new.team_id);
  end if;
  return new;
end $$;
create trigger on_application after insert or update on public.applications
  for each row execute function public.on_application();

create or replace function public.on_invite() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    perform notify(new.profile_id, 'invite_new', 'Запрошення в «' || tname(new.team_id) || '»',
                   pname(new.invited_by) || ' кличе тебе на роль ' || new.role, '/profile');
  elsif new.status is distinct from old.status and new.status in ('accepted', 'declined') then
    perform notify(new.invited_by, 'invite_' || new.status,
                   pname(new.profile_id) || case when new.status = 'accepted' then ' прийняв' else ' відхилив' end
                     || ' запрошення', '«' || tname(new.team_id) || '», роль ' || new.role, '/teams/' || new.team_id);
  end if;
  return new;
end $$;
create trigger on_invite after insert or update on public.invites
  for each row execute function public.on_invite();

create or replace function public.on_member_change() returns trigger
language plpgsql security definer set search_path = public as $$
declare owner uuid;
begin
  if tg_op = 'INSERT' then
    select owner_id into owner from teams where id = new.team_id;
    if owner is distinct from new.profile_id and owner is distinct from auth.uid() then
      perform notify(owner, 'member_joined', pname(new.profile_id) || ' у команді «' || tname(new.team_id) || '»',
                     'Роль: ' || new.role, '/teams/' || new.team_id);
    end if;
  elsif tg_op = 'DELETE' then
    if auth.uid() is not null and auth.uid() <> old.profile_id then
      perform notify(old.profile_id, 'member_removed', 'Тебе видалили з «' || tname(old.team_id) || '»', '', '/teams');
    else
      select owner_id into owner from teams where id = old.team_id;
      perform notify(owner, 'member_left', pname(old.profile_id) || ' вийшов з «' || tname(old.team_id) || '»',
                     'Роль ' || old.role || ' знову відкрита', '/teams/' || old.team_id);
    end if;
  end if;
  return null;
end $$;
create trigger on_member_change after insert or delete on public.members
  for each row execute function public.on_member_change();

grant select, update, delete on public.notifications to authenticated;
grant select on public.invites to authenticated;
grant execute on function public.invite_member(bigint, uuid, text), public.respond_invite(bigint, boolean),
  public.cancel_invite(bigint), public.mark_notifications_read() to authenticated;

alter publication supabase_realtime add table public.notifications, public.invites;
