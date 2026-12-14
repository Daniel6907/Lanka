-- Accepting an invite already notifies the inviter ("X прийняв запрошення"); skip the extra "X у команді" notice.
create or replace function public.on_member_change() returns trigger
language plpgsql security definer set search_path = public as $$
declare owner uuid;
begin
  if tg_op = 'INSERT' then
    if current_setting('lanka.via_invite', true) = '1' then return null; end if;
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
  perform set_config('lanka.via_invite', '1', true);
  insert into members (team_id, profile_id, role) values (v.team_id, auth.uid(), v.role) on conflict do nothing;
  perform set_config('lanka.via_invite', '', true);
  update teams set open_roles = array_remove(open_roles, v.role), owner_id = coalesce(owner_id, auth.uid()) where id = v.team_id;
  update invites set status = 'accepted', decided_at = now() where id = inv;
  update applications set status = 'rejected', decided_at = now()
   where team_id = v.team_id and role = v.role and status = 'pending';
end $$;
