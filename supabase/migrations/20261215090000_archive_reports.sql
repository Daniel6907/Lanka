-- Lanka P2: finished projects (archive + portfolio), reports and moderation.

-- ───────── Finished projects ─────────
alter table public.teams drop constraint if exists teams_status_check;
alter table public.teams add constraint teams_status_check check (status in ('recruiting','closed','done'));
alter table public.teams
  add column completed_at timestamptz,
  add column summary text not null default '' check (char_length(summary) <= 1000),
  add column result_url text check (result_url is null or (char_length(result_url) <= 300 and result_url ~* '^https?://'));

create or replace function public.guard_team() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if (new.owner_id is distinct from old.owner_id
      or new.open_roles is distinct from old.open_roles
      or new.status is distinct from old.status
      or new.max_size is distinct from old.max_size
      or new.assignment_id is distinct from old.assignment_id)
     and auth.uid() is not null
     and not can_manage_team(old.id)
     and current_setting('lanka.internal', true) is distinct from '1' then
    raise exception 'only the captain can change roles, status or ownership';
  end if;
  if new.status = 'done' and old.status <> 'done' then
    new.completed_at := now();
    new.open_roles := '{}';
  elsif new.status <> 'done' then
    new.completed_at := null;
  end if;
  new.updated_at := now();
  return new;
end $$;

-- Joining an assignment team now also requires the team to be recruiting.
create or replace function public.join_team_role(t bigint, r text)
returns void language plpgsql security definer set search_path = public as $$
declare tm teams; cnt int;
begin
  select * into tm from teams where id = t for update;
  if tm.id is null or tm.assignment_id is null then raise exception 'not an assignment team'; end if;
  if tm.status <> 'recruiting' then raise exception 'recruiting is closed'; end if;
  if not in_assignment(tm.assignment_id) then raise exception 'join the assignment first'; end if;
  if exists (select 1 from members m join teams x on x.id = m.team_id
             where m.profile_id = auth.uid() and x.assignment_id = tm.assignment_id) then
    raise exception 'already in a team for this assignment';
  end if;
  if not (r = any(tm.open_roles)) then raise exception 'role is not open'; end if;
  select count(*) into cnt from members where team_id = t;
  if tm.max_size is not null and cnt >= tm.max_size then raise exception 'team is full'; end if;
  perform set_config('lanka.internal', '1', true);
  insert into members (team_id, profile_id, role) values (t, auth.uid(), r);
  update teams set open_roles = array_remove(open_roles, r), owner_id = coalesce(owner_id, auth.uid()) where id = t;
end $$;

-- ───────── Bans ─────────
create table public.banned_emails (
  email text primary key,
  reason text not null default '',
  banned_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);
alter table public.banned_emails enable row level security;
create policy banned_admin on public.banned_emails for select to authenticated using (is_admin());

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.email is null or lower(new.email) not like '%@ukd.edu.ua' then
    raise exception 'Lanka is only for @ukd.edu.ua accounts';
  end if;
  if exists (select 1 from banned_emails where email = lower(new.email)) then
    raise exception 'This account is blocked in Lanka';
  end if;
  insert into profiles (id, email, name, avatar_url)
  values (new.id, lower(new.email),
          left(coalesce(nullif(new.raw_user_meta_data->>'full_name', ''), split_part(new.email, '@', 1)), 60),
          new.raw_user_meta_data->>'avatar_url');
  return new;
end $$;

-- ───────── Reports ─────────
create table public.reports (
  id bigint generated always as identity primary key,
  reporter_id uuid references public.profiles(id) on delete set null default auth.uid(),
  target_type text not null check (target_type in ('team','profile','message')),
  target_id text not null check (char_length(target_id) <= 64),
  reason text not null check (reason in ('spam','offensive','fake','other')),
  details text not null default '' check (char_length(details) <= 1000),
  status text not null default 'open' check (status in ('open','resolved','dismissed')),
  resolution text not null default '' check (char_length(resolution) <= 300),
  resolved_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  resolved_at timestamptz
);
create index on public.reports (status, created_at desc);
create unique index reports_one_open_per_reporter on public.reports (reporter_id, target_type, target_id) where status = 'open';

alter table public.reports enable row level security;
create policy reports_insert on public.reports for insert to authenticated
  with check (reporter_id = auth.uid() and status = 'open' and resolved_by is null);
create policy reports_read on public.reports for select to authenticated using (reporter_id = auth.uid() or is_admin());

-- Admin moderation: read any message for a report, delete it.
create policy msgs_admin_read on public.messages for select to authenticated using (is_admin());
create policy msgs_admin_delete on public.messages for delete to authenticated using (is_admin());

create or replace function public.resolve_report(r bigint, s text, note text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  if s not in ('resolved','dismissed') then raise exception 'bad status'; end if;
  update reports set status = s, resolution = coalesce(note, ''), resolved_by = auth.uid(), resolved_at = now()
   where id = r and status = 'open';
end $$;

-- Ban: remember the email (so they cannot sign up again) and delete the account with its data.
create or replace function public.ban_user(p uuid, why text)
returns void language plpgsql security definer set search_path = public as $$
declare e text;
begin
  if not is_admin() then raise exception 'admin only'; end if;
  if p = auth.uid() then raise exception 'cannot ban yourself'; end if;
  select email into e from profiles where id = p;
  if e is null then return; end if;
  insert into banned_emails (email, reason, banned_by) values (e, coalesce(why, ''), auth.uid())
    on conflict (email) do update set reason = excluded.reason;
  update reports set status = 'resolved', resolution = 'Користувача заблоковано', resolved_by = auth.uid(), resolved_at = now()
   where status = 'open' and target_type = 'profile' and target_id = p::text;
  delete from auth.users where id = p;
end $$;

create or replace function public.unban_email(e text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  delete from banned_emails where email = lower(e);
end $$;

create or replace function public.on_report() returns trigger
language plpgsql security definer set search_path = public as $$
declare a uuid;
begin
  for a in select id from profiles where app_role = 'admin' loop
    perform notify(a, 'report_new', 'Нова скарга: ' ||
      case new.target_type when 'team' then 'команда' when 'profile' then 'профіль' else 'повідомлення' end,
      case new.reason when 'spam' then 'Спам' when 'offensive' then 'Образливий вміст' when 'fake' then 'Фейк' else 'Інше' end
        || case when new.details <> '' then ': ' || left(new.details, 120) else '' end, '/admin#reports');
  end loop;
  return new;
end $$;
create trigger on_report after insert on public.reports for each row execute function public.on_report();

grant select, insert on public.reports to authenticated;
grant select on public.banned_emails to authenticated;
grant execute on function public.resolve_report(bigint, text, text), public.ban_user(uuid, text),
  public.unban_email(text) to authenticated;
revoke execute on function public.resolve_report(bigint, text, text), public.ban_user(uuid, text), public.unban_email(text) from anon, public;

alter publication supabase_realtime add table public.reports;
