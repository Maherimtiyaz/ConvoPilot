-- ConvoPilot — checks after running supabase-setup.sql (GO_LIVE.md, Option A).
-- Supabase dashboard → SQL Editor → New query → paste → Run. Every row should say PASS.
-- Read-only. The result contains no data or secrets, so you can send a screenshot of it to Claude.
with checks(n, name, ok) as (
  values
  (1, 'All 18 setup steps are recorded',
     (select count(*) = 18 from supabase_migrations.schema_migrations)),
  (2, 'Every table in the API (public schema) has row-level security on',
     not exists (select 1 from pg_class c join pg_namespace s on s.oid = c.relnamespace
                 where s.nspname = 'public' and c.relkind in ('r', 'p') and not c.relrowsecurity)),
  (3, 'The public schema has the 17 expected tables',
     (select count(*) = 17 from pg_class c join pg_namespace s on s.oid = c.relnamespace
      where s.nspname = 'public' and c.relkind = 'r')),
  (4, 'Visitors (anon) cannot read any table',
     not exists (select 1 from information_schema.role_table_grants
                 where grantee = 'anon' and table_schema in ('public', 'app_private'))),
  (5, 'Visitors (anon) can only join the waitlist and check an invitation',
     (select coalesce(array_agg(p.proname::text order by p.proname), '{}') = array['join_waitlist', 'verify_invitation']
        from pg_proc p where p.pronamespace in ('public'::regnamespace, 'app_private'::regnamespace)
         and has_function_privilege('anon', p.oid, 'execute'))),
  (6, 'No private table (invitations, waitlist, operators) is readable by users or visitors',
     not has_schema_privilege('anon', 'app_private', 'usage')
     and not exists (select 1 from information_schema.role_table_grants
                     where table_schema = 'app_private' and grantee in ('anon', 'authenticated', 'PUBLIC'))),
  (7, 'The invite-only sign-up hook exists and Auth may run it',
     exists (select 1 from pg_proc where proname = 'before_user_created_hook' and pronamespace = 'app_private'::regnamespace)
     and has_function_privilege('supabase_auth_admin', 'app_private.before_user_created_hook(jsonb)', 'execute')),
  (8, 'Sign-up without an invitation is blocked in the database too (trigger on auth.users)',
     exists (select 1 from pg_trigger t where t.tgrelid = 'auth.users'::regclass and not t.tgisinternal)),
  (9, 'The daily erasure job (30-day retention) is scheduled',
     exists (select 1 from cron.job where jobname = 'convopilot-purge-expired')),
  (10, 'The database is empty (no accounts or conversations yet)',
     (select count(*) = 0 from public.workspaces) and (select count(*) = 0 from public.conversations))
)
select n as "#", name as "check", case when ok then 'PASS' else 'FAIL' end as result from checks order by n;
