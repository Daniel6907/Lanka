-- Access-control and workflow tests. Any failed expectation raises and stops the run (ON_ERROR_STOP).
\set ON_ERROR_STOP 1

create or replace function pg_temp.as_user(u text) returns void language sql as $$
  select set_config('request.jwt.sub', u, false)
$$;
-- Runs sql and requires it to fail with an error whose message matches pattern.
create or replace function pg_temp.expect_error(sql text, pattern text) returns void language plpgsql as $$
begin
  execute sql;
  raise exception 'EXPECTED ERROR matching "%" but statement succeeded: %', pattern, sql;
exception when others then
  if sqlerrm like 'EXPECTED ERROR%' then raise; end if;
  if sqlerrm !~* pattern then raise exception 'wrong error for %: got "%", want /%/', sql, sqlerrm, pattern; end if;
end $$;
create or replace function pg_temp.expect(cond boolean, what text) returns void language plpgsql as $$
begin if not coalesce(cond, false) then raise exception 'FAILED: %', what; end if; end $$;

-- users
insert into auth.users (id, email, raw_user_meta_data) values
 ('11111111-1111-1111-1111-111111111111', 'admin@ukd.edu.ua',   '{"full_name":"Адмін"}'),
 ('22222222-2222-2222-2222-222222222222', 'olena@ukd.edu.ua',   '{"full_name":"Олена"}'),
 ('33333333-3333-3333-3333-333333333333', 'teacher@ukd.edu.ua', '{"full_name":"Викладач"}'),
 ('44444444-4444-4444-4444-444444444444', 'petro@ukd.edu.ua',   '{"full_name":"Петро"}');
select pg_temp.expect_error($$insert into auth.users (email) values ('x@gmail.com')$$, 'ukd\.edu\.ua');
select pg_temp.expect((select count(*) from profiles) = 4, 'profiles auto-created for UKD users');
update profiles set app_role = 'admin' where email = 'admin@ukd.edu.ua';  -- server-side, allowed

set role authenticated;

-- privilege escalation is blocked
select pg_temp.as_user('33333333-3333-3333-3333-333333333333');
select pg_temp.expect_error($$update profiles set app_role = 'admin' where id = auth.uid()$$, 'only admin');
select pg_temp.expect_error($$select set_app_role('33333333-3333-3333-3333-333333333333', 'teacher')$$, 'admin only');
select pg_temp.expect_error($$select create_assignment('X','','','',1,2,'{PM}',null)$$, 'teachers only');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select set_app_role('33333333-3333-3333-3333-333333333333', 'teacher');

-- public team + application flow
select create_team('Lanka', '', '', '{Nuxt}', '{Backend,QA}', null, 'PM');
select pg_temp.as_user('22222222-2222-2222-2222-222222222222');
select pg_temp.expect_error($$insert into applications (team_id, profile_id, role) values (1, auth.uid(), 'PM')$$, 'row-level security');
insert into applications (team_id, profile_id, role, message) values (1, auth.uid(), 'Backend', 'hi');
select pg_temp.expect_error($$select decide_application((select max(id) from applications), true)$$, 'not allowed');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.expect((select count(*) from notifications where kind = 'application_new') = 1, 'captain notified about application');
select decide_application((select max(id) from applications), true);
select pg_temp.as_user('22222222-2222-2222-2222-222222222222');
select pg_temp.expect((select count(*) from notifications where kind = 'application_accepted') = 1, 'applicant notified about acceptance');
select pg_temp.expect((select open_roles from teams where id = 1) = '{QA}', 'accepted role closed');
update teams set description = 'edited by member' where id = 1;
select pg_temp.expect((select description from teams where id = 1) = 'edited by member', 'member can edit description');
select pg_temp.expect_error($$update teams set owner_id = auth.uid() where id = 1$$, 'only the captain');

-- team privacy
insert into team_tasks (team_id, title) values (1, 'API');
insert into messages (team_id, author_id, body) values (1, auth.uid(), 'Привіт');
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select pg_temp.expect((select count(*) from messages) = 0, 'outsider cannot read chat');
select pg_temp.expect((select count(*) from team_tasks) = 0, 'outsider cannot read tasks');
select pg_temp.expect((select count(*) from team_secrets) = 0, 'outsider cannot read call room');
select pg_temp.expect((select count(*) from notifications) = 0, 'outsider sees no foreign notifications');
select pg_temp.expect_error($$insert into messages (team_id, author_id, body) values (1, auth.uid(), 'spam')$$, 'row-level security');

-- invites
select pg_temp.expect_error($$select invite_member(1, '44444444-4444-4444-4444-444444444444', 'QA')$$, 'not allowed');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select invite_member(1, '44444444-4444-4444-4444-444444444444', 'QA');
select pg_temp.expect_error($$select invite_member(1, '22222222-2222-2222-2222-222222222222', 'QA')$$, 'already a member');
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select pg_temp.expect((select count(*) from invites where status = 'pending') = 1, 'invitee sees invite');
select pg_temp.expect((select count(*) from notifications where kind = 'invite_new') = 1, 'invitee notified');
select respond_invite((select id from invites limit 1), true);
select pg_temp.expect(is_member(1), 'invite accepted -> member');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.expect((select count(*) from notifications where kind = 'invite_accepted') = 1, 'inviter notified about acceptance');
select pg_temp.expect((select count(*) from notifications where kind = 'member_joined') = 0, 'no duplicate join notice after invite');
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select pg_temp.expect((select open_roles from teams where id = 1) = '{}', 'invited role closed');
select mark_notifications_read();
select pg_temp.expect((select count(*) from notifications where read_at is null) = 0, 'notifications marked read');

-- leave / remove reopen roles and notify
select leave_team(1);
select pg_temp.expect((select 'QA' = any(open_roles) from teams where id = 1), 'role reopened after leave');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.expect((select count(*) from notifications where kind = 'member_left') = 1, 'captain notified when member leaves');
select remove_member(1, '22222222-2222-2222-2222-222222222222');
select pg_temp.as_user('22222222-2222-2222-2222-222222222222');
select pg_temp.expect((select count(*) from notifications where kind = 'member_removed') = 1, 'removed member notified');

-- teacher assignment flow
select pg_temp.as_user('33333333-3333-3333-3333-333333333333');
select create_assignment('Курсова', '', 'МПЗ', 'ІПЗ-1', 2, 2, '{PM,Backend}', null) as asg \gset
select join_code from assignments where id = :asg \gset
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select pg_temp.expect((select count(*) from teams where assignment_id = :asg) = 0, 'assignment teams hidden before joining');
select pg_temp.expect_error($$select join_assignment('NOPE00')$$, 'code not found');
select join_assignment(:'join_code');
select pg_temp.expect((select count(*) from teams where assignment_id = :asg) = 2, 'assignment teams visible after joining');
select min(id) as at1, max(id) as at2 from teams where assignment_id = :asg \gset
select join_team_role(:at1, 'Backend');
select pg_temp.expect((select owner_id = auth.uid() from teams where id = :at1), 'first to join becomes captain');
select pg_temp.expect_error($$select join_team_role($$ || :at2 || $$, 'PM')$$, 'already in a team');
insert into messages (team_id, author_id, body) values (:at1, auth.uid(), 'старт');
select pg_temp.as_user('33333333-3333-3333-3333-333333333333');
select pg_temp.expect((select count(*) from messages where team_id = :at1) = 1, 'teacher reads assignment team chat');
select pg_temp.expect((assignment_analytics(:asg)->>'students')::int = 1, 'analytics counts joined students');
select pg_temp.expect_error($$select platform_analytics()$$, 'admin only');
select pg_temp.as_user('22222222-2222-2222-2222-222222222222');
select pg_temp.expect_error($$select assignment_analytics($$ || :asg || $$)$$, 'not allowed');

-- finished projects
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
update teams set status = 'done', summary = 'MVP готовий', result_url = 'https://github.com/x/y' where id = 1;
select pg_temp.expect((select completed_at is not null and open_roles = '{}' from teams where id = 1), 'done sets completed_at and closes roles');
select pg_temp.expect_error($$update teams set result_url = 'javascript:alert(1)' where id = 1$$, 'check constraint');
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select pg_temp.expect_error($$select invite_member(1, '44444444-4444-4444-4444-444444444444', 'QA')$$, 'not allowed');

-- reports and moderation
insert into reports (target_type, target_id, reason, details) values ('profile', '22222222-2222-2222-2222-222222222222', 'spam', 'реклама');
select pg_temp.expect_error($$insert into reports (target_type, target_id, reason) values ('profile', '22222222-2222-2222-2222-222222222222', 'spam')$$, 'duplicate key');
select pg_temp.expect_error($$insert into reports (reporter_id, target_type, target_id, reason) values ('22222222-2222-2222-2222-222222222222', 'team', '1', 'spam')$$, 'row-level security');
select pg_temp.expect_error($$select resolve_report(1, 'resolved', '')$$, 'admin only');
select pg_temp.expect_error($$select ban_user('22222222-2222-2222-2222-222222222222', 'x')$$, 'admin only');
select pg_temp.as_user('33333333-3333-3333-3333-333333333333');
select pg_temp.expect((select count(*) from reports) = 0, 'reports are private to reporter and admins');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.expect((select count(*) from notifications where kind = 'report_new') = 1, 'admin notified about report');
select pg_temp.expect((select count(*) from messages where team_id = :at1) = 1, 'admin can read reported chat');
select pg_temp.expect_error($$select ban_user(auth.uid(), 'x')$$, 'cannot ban yourself');
select ban_user('22222222-2222-2222-2222-222222222222', 'spam');
select pg_temp.expect((select status from reports limit 1) = 'resolved', 'ban resolves the profile report');
reset role;
select pg_temp.expect((select count(*) from profiles where email = 'olena@ukd.edu.ua') = 0, 'banned user deleted');
select pg_temp.expect_error($$insert into auth.users (email) values ('olena@ukd.edu.ua')$$, 'blocked');
set role authenticated;
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select unban_email('olena@ukd.edu.ua');
reset role;
insert into auth.users (email) values ('olena@ukd.edu.ua');
select pg_temp.expect((select count(*) from profiles where email = 'olena@ukd.edu.ua') = 1, 'unbanned user can sign up again');
set role authenticated;

-- account deletion cascades
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
select delete_my_account();
reset role;
select pg_temp.expect((select count(*) from profiles where email = 'petro@ukd.edu.ua') = 0, 'account deleted with profile');

select 'ALL ACCESS TESTS PASSED' as result;
