-- ONE-TIME RESET of the shared database. Deletes every table, function,
-- type and policy in the public schema, with all their data, then restores
-- the grants Supabase sets on a new project. Sign-in accounts (auth.users)
-- are kept; the migrations recreate everyone's profile from them.
--
-- Run it only when the team has agreed to start the schema from scratch,
-- then run every file in supabase/migrations in name order.

drop trigger if exists on_auth_user_created on auth.users;

drop schema public cascade;
create schema public;

grant usage on schema public to postgres, anon, authenticated, service_role;
grant all privileges on all tables in schema public
  to postgres, anon, authenticated, service_role;
grant all privileges on all functions in schema public
  to postgres, anon, authenticated, service_role;
grant all privileges on all sequences in schema public
  to postgres, anon, authenticated, service_role;
alter default privileges in schema public
  grant all on tables to postgres, anon, authenticated, service_role;
alter default privileges in schema public
  grant all on functions to postgres, anon, authenticated, service_role;
alter default privileges in schema public
  grant all on sequences to postgres, anon, authenticated, service_role;
