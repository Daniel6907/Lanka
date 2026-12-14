-- Lanka v2: auth-bound profiles, roles, teacher assignments, team tasks, chat, analytics.
-- Access is enforced by Row Level Security; multi-step changes go through security-definer RPCs.

create extension if not exists pgcrypto;

-- ───────────────────────── Tables ─────────────────────────

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  name text not null check (char_length(name) between 2 and 60),
  team_role text not null default 'Frontend'
    check (team_role in ('BA','PM','Frontend','Backend','DevOps','QA','Designer')),
  app_role text not null default 'student' check (app_role in ('student','teacher','admin')),
  course int check (course between 1 and 6),
  skills text[] not null default '{}' check (cardinality(skills) <= 20),
  bio text not null default '' check (char_length(bio) <= 500),
  telegram text check (char_length(telegram) <= 40),
  avatar_url text,
  onboarded boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.assignments (
  id bigint generated always as identity primary key,
  teacher_id uuid not null references public.profiles(id) on delete cascade,
  title text not null check (char_length(title) between 3 and 120),
  description text not null default '' check (char_length(description) <= 2000),
  discipline text not null default '' check (char_length(discipline) <= 120),
  group_name text not null default '' check (char_length(group_name) <= 60),
  team_count int not null check (team_count between 1 and 50),
  team_size int not null check (team_size between 2 and 10),
  roles text[] not null default '{}',
  deadline date,
  join_code text not null unique default upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 6)),
  created_at timestamptz not null default now()
);

create table public.assignment_students (
  assignment_id bigint not null references public.assignments(id) on delete cascade,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (assignment_id, profile_id)
);

create table public.teams (
  id bigint generated always as identity primary key,
  assignment_id bigint references public.assignments(id) on delete cascade,
  title text not null check (char_length(title) between 2 and 120),
  description text not null default '' check (char_length(description) <= 2000),
  discipline text not null default '' check (char_length(discipline) <= 120),
  stack text[] not null default '{}' check (cardinality(stack) <= 20),
  open_roles text[] not null default '{}',
  max_size int check (max_size between 2 and 10),
  deadline date,
  status text not null default 'recruiting' check (status in ('recruiting','closed')),
  owner_id uuid references public.profiles(id) on delete set null,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table public.team_secrets (
  team_id bigint primary key references public.teams(id) on delete cascade,
  call_room text not null default encode(gen_random_bytes(12), 'hex')
);

create table public.members (
  team_id bigint not null references public.teams(id) on delete cascade,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  role text not null,
  joined_at timestamptz not null default now(),
  primary key (team_id, profile_id)
);

create table public.applications (
  id bigint generated always as identity primary key,
  team_id bigint not null references public.teams(id) on delete cascade,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  role text not null,
  message text not null default '' check (char_length(message) <= 500),
  status text not null default 'pending' check (status in ('pending','accepted','rejected','withdrawn')),
  created_at timestamptz not null default now(),
  decided_at timestamptz
);
create unique index applications_one_active
  on public.applications (team_id, profile_id, role) where status in ('pending','accepted');

create table public.team_tasks (
  id bigint generated always as identity primary key,
  team_id bigint not null references public.teams(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 200),
  status text not null default 'todo' check (status in ('todo','doing','done')),
  assignee_id uuid references public.profiles(id) on delete set null,
  position double precision not null default extract(epoch from now()),
  created_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.messages (
  id bigint generated always as identity primary key,
  team_id bigint not null references public.teams(id) on delete cascade,
  author_id uuid references public.profiles(id) on delete set null,
  kind text not null default 'text' check (kind in ('text','image','video','voice','file','call')),
  body text not null default '' check (char_length(body) <= 4000),
  file_path text,
  file_name text,
  file_size bigint,
  created_at timestamptz not null default now()
);

create index on public.members (profile_id);
create index on public.applications (team_id, status);
create index on public.team_tasks (team_id);
create index on public.messages (team_id, created_at);
create index on public.teams (assignment_id);

-- ───────────────────────── Helpers ─────────────────────────

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and app_role = 'admin')
$$;

create or replace function public.is_teacher() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and app_role in ('teacher','admin'))
$$;

create or replace function public.is_member(t bigint) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from members where team_id = t and profile_id = auth.uid())
$$;

create or replace function public.is_captain(t bigint) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from teams where id = t and owner_id = auth.uid())
$$;

create or replace function public.teaches_team(t bigint) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from teams tm join assignments a on a.id = tm.assignment_id
                 where tm.id = t and a.teacher_id = auth.uid())
$$;

create or replace function public.in_assignment(a bigint) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from assignment_students where assignment_id = a and profile_id = auth.uid())
      or exists (select 1 from assignments where id = a and teacher_id = auth.uid())
$$;

create or replace function public.can_see_team(t bigint) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from teams where id = t and (assignment_id is null or in_assignment(assignment_id)))
      or is_admin()
$$;

create or replace function public.team_insider(t bigint) returns boolean
language sql stable security definer set search_path = public as $$
  select is_member(t) or teaches_team(t) or is_admin()
$$;

create or replace function public.can_manage_team(t bigint) returns boolean
language sql stable security definer set search_path = public as $$
  select is_captain(t) or teaches_team(t) or is_admin()
$$;

-- ───────────────────────── Triggers ─────────────────────────

-- New Google user → profile; only @ukd.edu.ua may sign up.
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.email is null or lower(new.email) not like '%@ukd.edu.ua' then
    raise exception 'Lanka is only for @ukd.edu.ua accounts';
  end if;
  insert into profiles (id, email, name, avatar_url)
  values (new.id, lower(new.email),
          left(coalesce(nullif(new.raw_user_meta_data->>'full_name', ''), split_part(new.email, '@', 1)), 60),
          new.raw_user_meta_data->>'avatar_url');
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Users cannot promote themselves or change their email.
create or replace function public.guard_profile() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  -- auth.uid() is null for server-side work (SQL editor, service role): allowed.
  if auth.uid() is not null then
    if new.email <> old.email then raise exception 'email is read-only'; end if;
    if new.app_role <> old.app_role and not is_admin() then raise exception 'only admin can change app_role'; end if;
  end if;
  return new;
end $$;
create trigger guard_profile before update on public.profiles
  for each row execute function public.guard_profile();

-- Members edit the team together; captain-level fields stay with captain/teacher/admin.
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
  new.updated_at := now();
  return new;
end $$;
create trigger guard_team before update on public.teams
  for each row execute function public.guard_team();

create or replace function public.team_created() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into team_secrets (team_id) values (new.id);
  return new;
end $$;
create trigger team_created after insert on public.teams
  for each row execute function public.team_created();

create or replace function public.touch_task() returns trigger language plpgsql as $$
begin new.updated_at := now(); return new; end $$;
create trigger touch_task before update on public.team_tasks
  for each row execute function public.touch_task();

-- ───────────────────────── RPCs ─────────────────────────

create or replace function public.create_team(
  p_title text, p_description text, p_discipline text, p_stack text[],
  p_open_roles text[], p_deadline date, p_my_role text)
returns bigint language plpgsql security definer set search_path = public as $$
declare t bigint;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  insert into teams (title, description, discipline, stack, open_roles, deadline, owner_id)
  values (p_title, coalesce(p_description, ''), coalesce(p_discipline, ''), coalesce(p_stack, '{}'),
          coalesce(p_open_roles, '{}'), p_deadline, auth.uid())
  returning id into t;
  insert into members (team_id, profile_id, role) values (t, auth.uid(), p_my_role);
  return t;
end $$;

create or replace function public.decide_application(app_id bigint, accept boolean)
returns void language plpgsql security definer set search_path = public as $$
declare a applications; tm teams; cnt int;
begin
  select * into a from applications where id = app_id for update;
  if a.id is null or a.status <> 'pending' then return; end if;
  if not can_manage_team(a.team_id) then raise exception 'not allowed'; end if;
  if not accept then
    update applications set status = 'rejected', decided_at = now() where id = app_id;
    return;
  end if;
  select * into tm from teams where id = a.team_id for update;
  select count(*) into cnt from members where team_id = a.team_id;
  if tm.max_size is not null and cnt >= tm.max_size then raise exception 'team is full'; end if;
  perform set_config('lanka.internal', '1', true);
  update applications set status = 'accepted', decided_at = now() where id = app_id;
  insert into members (team_id, profile_id, role) values (a.team_id, a.profile_id, a.role) on conflict do nothing;
  update teams set open_roles = array_remove(open_roles, a.role),
                   owner_id = coalesce(owner_id, a.profile_id) where id = a.team_id;
  update applications set status = 'rejected', decided_at = now()
   where team_id = a.team_id and role = a.role and status = 'pending' and id <> app_id;
end $$;

create or replace function public.withdraw_application(app_id bigint)
returns void language sql security definer set search_path = public as $$
  update applications set status = 'withdrawn', decided_at = now()
   where id = app_id and profile_id = auth.uid() and status = 'pending'
$$;

-- Assignment teams: join an open role directly; the first to join becomes captain.
create or replace function public.join_team_role(t bigint, r text)
returns void language plpgsql security definer set search_path = public as $$
declare tm teams; cnt int;
begin
  select * into tm from teams where id = t for update;
  if tm.id is null or tm.assignment_id is null then raise exception 'not an assignment team'; end if;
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

create or replace function public.leave_team(t bigint)
returns void language plpgsql security definer set search_path = public as $$
declare m members; nxt uuid;
begin
  select * into m from members where team_id = t and profile_id = auth.uid();
  if m.team_id is null then return; end if;
  perform set_config('lanka.internal', '1', true);
  delete from members where team_id = t and profile_id = auth.uid();
  update teams set open_roles = array_append(open_roles, m.role) where id = t and not (m.role = any(open_roles));
  if exists (select 1 from teams where id = t and owner_id = auth.uid()) then
    select profile_id into nxt from members where team_id = t order by joined_at limit 1;
    update teams set owner_id = nxt where id = t;
  end if;
end $$;

create or replace function public.remove_member(t bigint, p uuid)
returns void language plpgsql security definer set search_path = public as $$
declare m members;
begin
  if not can_manage_team(t) then raise exception 'not allowed'; end if;
  select * into m from members where team_id = t and profile_id = p;
  if m.team_id is null then return; end if;
  perform set_config('lanka.internal', '1', true);
  delete from members where team_id = t and profile_id = p;
  update teams set open_roles = array_append(open_roles, m.role) where id = t and not (m.role = any(open_roles));
  update teams set owner_id = (select profile_id from members where team_id = t order by joined_at limit 1)
   where id = t and owner_id = p;
end $$;

create or replace function public.transfer_captain(t bigint, p uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not can_manage_team(t) then raise exception 'not allowed'; end if;
  if not exists (select 1 from members where team_id = t and profile_id = p) then raise exception 'not a member'; end if;
  perform set_config('lanka.internal', '1', true);
  update teams set owner_id = p where id = t;
end $$;

create or replace function public.create_assignment(
  p_title text, p_description text, p_discipline text, p_group text,
  p_team_count int, p_team_size int, p_roles text[], p_deadline date)
returns bigint language plpgsql security definer set search_path = public as $$
declare a bigint; i int;
begin
  if not is_teacher() then raise exception 'teachers only'; end if;
  insert into assignments (teacher_id, title, description, discipline, group_name, team_count, team_size, roles, deadline)
  values (auth.uid(), p_title, coalesce(p_description, ''), coalesce(p_discipline, ''), coalesce(p_group, ''),
          p_team_count, p_team_size, coalesce(p_roles, '{}'), p_deadline)
  returning id into a;
  for i in 1..p_team_count loop
    insert into teams (assignment_id, title, discipline, open_roles, max_size, deadline)
    values (a, 'Команда ' || i, coalesce(p_discipline, ''), coalesce(p_roles, '{}'), p_team_size, p_deadline);
  end loop;
  return a;
end $$;

create or replace function public.join_assignment(code text)
returns bigint language plpgsql security definer set search_path = public as $$
declare a bigint;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  select id into a from assignments where join_code = upper(trim(code));
  if a is null then raise exception 'code not found'; end if;
  insert into assignment_students (assignment_id, profile_id) values (a, auth.uid()) on conflict do nothing;
  return a;
end $$;

create or replace function public.delete_my_account()
returns void language plpgsql security definer set search_path = public as $$
begin
  delete from auth.users where id = auth.uid();
end $$;

create or replace function public.set_app_role(p uuid, r text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  update profiles set app_role = r where id = p;
end $$;

-- Analytics for one assignment (its teacher or admin).
create or replace function public.assignment_analytics(a bigint)
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare r jsonb;
begin
  if not (exists (select 1 from assignments where id = a and teacher_id = auth.uid()) or is_admin()) then
    raise exception 'not allowed';
  end if;
  select jsonb_build_object(
    'students', (select count(*) from assignment_students where assignment_id = a),
    'without_team', (select count(*) from assignment_students s where s.assignment_id = a and not exists (
        select 1 from members m join teams t on t.id = m.team_id where t.assignment_id = a and m.profile_id = s.profile_id)),
    'teams', (select coalesce(jsonb_agg(x order by x->>'title'), '[]') from (
        select jsonb_build_object('id', t.id, 'title', t.title, 'max', t.max_size,
          'members', (select count(*) from members where team_id = t.id),
          'tasks_total', (select count(*) from team_tasks where team_id = t.id),
          'tasks_done', (select count(*) from team_tasks where team_id = t.id and status = 'done'),
          'messages', (select count(*) from messages where team_id = t.id),
          'last_activity', greatest(t.updated_at,
              (select max(updated_at) from team_tasks where team_id = t.id),
              (select max(created_at) from messages where team_id = t.id))) x
        from teams t where t.assignment_id = a) q),
    'activity', (select coalesce(jsonb_agg(jsonb_build_object('day', d, 'messages', mc, 'tasks', tc) order by d), '[]') from (
        select g::date d,
          (select count(*) from messages m join teams t on t.id = m.team_id where t.assignment_id = a and m.created_at::date = g::date) mc,
          (select count(*) from team_tasks k join teams t on t.id = k.team_id where t.assignment_id = a and k.status = 'done' and k.updated_at::date = g::date) tc
        from generate_series((current_date - 13)::timestamp, current_date::timestamp, interval '1 day') g) z)
  ) into r;
  return r;
end $$;

-- Platform analytics (admin).
create or replace function public.platform_analytics()
returns jsonb language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin() then raise exception 'admin only'; end if;
  return jsonb_build_object(
    'users', (select count(*) from profiles),
    'teachers', (select count(*) from profiles where app_role = 'teacher'),
    'teams', (select count(*) from teams),
    'assignments', (select count(*) from assignments),
    'applications', (select jsonb_object_agg(status, c) from (select status, count(*) c from applications group by status) s),
    'median_hours_to_decision', (select round((percentile_cont(0.5) within group (order by extract(epoch from decided_at - created_at) / 3600))::numeric, 1)
                                 from applications where decided_at is not null and status in ('accepted','rejected')),
    'signups', (select coalesce(jsonb_agg(jsonb_build_object('day', d, 'count', c) order by d), '[]') from (
        select g::date d, (select count(*) from profiles where created_at::date = g::date) c
        from generate_series((current_date - 29)::timestamp, current_date::timestamp, interval '1 day') g) z)
  );
end $$;

-- ───────────────────────── RLS ─────────────────────────

alter table public.profiles enable row level security;
alter table public.assignments enable row level security;
alter table public.assignment_students enable row level security;
alter table public.teams enable row level security;
alter table public.team_secrets enable row level security;
alter table public.members enable row level security;
alter table public.applications enable row level security;
alter table public.team_tasks enable row level security;
alter table public.messages enable row level security;

create policy profiles_read on public.profiles for select to authenticated using (true);
create policy profiles_update on public.profiles for update to authenticated
  using (id = auth.uid() or is_admin()) with check (id = auth.uid() or is_admin());

create policy assignments_read on public.assignments for select to authenticated
  using (teacher_id = auth.uid() or in_assignment(id) or is_admin());
create policy assignments_update on public.assignments for update to authenticated
  using (teacher_id = auth.uid() or is_admin());
create policy assignments_delete on public.assignments for delete to authenticated
  using (teacher_id = auth.uid() or is_admin());

create policy as_read on public.assignment_students for select to authenticated
  using (profile_id = auth.uid() or in_assignment(assignment_id) or is_admin());
create policy as_leave on public.assignment_students for delete to authenticated
  using (profile_id = auth.uid() or exists (select 1 from assignments where id = assignment_id and teacher_id = auth.uid()) or is_admin());

create policy teams_read on public.teams for select to authenticated using (can_see_team(id));
create policy teams_update on public.teams for update to authenticated
  using (is_member(id) or can_manage_team(id)) with check (is_member(id) or can_manage_team(id));
create policy teams_delete on public.teams for delete to authenticated using (can_manage_team(id));

create policy secrets_read on public.team_secrets for select to authenticated using (team_insider(team_id));

create policy members_read on public.members for select to authenticated using (can_see_team(team_id));

create policy apps_read on public.applications for select to authenticated
  using (profile_id = auth.uid() or can_manage_team(team_id));
create policy apps_insert on public.applications for insert to authenticated
  with check (profile_id = auth.uid() and status = 'pending' and not is_member(team_id)
              and exists (select 1 from teams t where t.id = team_id and t.status = 'recruiting'
                          and t.assignment_id is null and role = any(t.open_roles)));

create policy tasks_rw on public.team_tasks for all to authenticated
  using (team_insider(team_id)) with check (team_insider(team_id));

create policy msgs_read on public.messages for select to authenticated using (team_insider(team_id));
create policy msgs_insert on public.messages for insert to authenticated
  with check (author_id = auth.uid() and team_insider(team_id));
create policy msgs_delete on public.messages for delete to authenticated using (author_id = auth.uid());

-- Grants: only signed-in users; nothing for anon.
revoke all on all tables in schema public from anon;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant usage, select on all sequences in schema public to authenticated;
revoke execute on all functions in schema public from anon, public;
grant execute on all functions in schema public to authenticated;

-- ───────────────────────── Storage (chat files) ─────────────────────────

insert into storage.buckets (id, name, public, file_size_limit)
values ('team-files', 'team-files', false, 52428800)
on conflict (id) do nothing;

create policy team_files_read on storage.objects for select to authenticated
  using (bucket_id = 'team-files' and public.team_insider(((storage.foldername(name))[1])::bigint));
create policy team_files_write on storage.objects for insert to authenticated
  with check (bucket_id = 'team-files' and public.team_insider(((storage.foldername(name))[1])::bigint));

-- ───────────────────────── Realtime ─────────────────────────

alter publication supabase_realtime add table
  public.profiles, public.assignments, public.assignment_students, public.teams,
  public.members, public.applications, public.team_tasks, public.messages;
