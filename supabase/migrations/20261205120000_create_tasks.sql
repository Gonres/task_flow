-- TaskFlow task schema: profiles with roles, statuses, types, projects,
-- tasks, assignees and occurrences, protected by row-level security.
--
-- The whole Supabase project is one team workspace: every signed-in user sees
-- all tasks (REQ-F05/F06), regular members edit the tasks they created or are
-- assigned to, and administrators manage everything (REQ-F07, REQ-NF01).

-- ---------------------------------------------------------------------------
-- Profiles and roles
-- ---------------------------------------------------------------------------

create type public.user_role as enum ('member', 'admin');

-- Public data of each auth user. Created automatically on sign-up.
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null,
  email text not null,
  role public.user_role not null default 'member',
  created_at timestamptz not null default now()
);

-- Copies the name from the sign-up metadata into a new profile. The first
-- user of the workspace becomes its administrator, so that someone can manage
-- roles without editing the database by hand.
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, full_name, email, role)
  values (
    new.id,
    coalesce(
      nullif(new.raw_user_meta_data ->> 'full_name', ''),
      nullif(new.raw_user_meta_data ->> 'name', ''),
      split_part(new.email, '@', 1)
    ),
    coalesce(new.email, ''),
    case
      when exists (select 1 from public.profiles) then 'member'
      else 'admin'
    end::public.user_role
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Profiles for users who signed up before this migration. The earliest one
-- becomes the administrator.
insert into public.profiles (id, full_name, email, role)
select
  u.id,
  coalesce(
    nullif(u.raw_user_meta_data ->> 'full_name', ''),
    nullif(u.raw_user_meta_data ->> 'name', ''),
    split_part(u.email, '@', 1)
  ),
  coalesce(u.email, ''),
  case
    when row_number() over (order by u.created_at) = 1 then 'admin'
    else 'member'
  end::public.user_role
from auth.users u
on conflict (id) do nothing;

-- Whether the current user is an administrator. Security definer so that
-- policies on profiles can call it without recursing into themselves.
create function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

-- ---------------------------------------------------------------------------
-- Statuses, types and projects
-- ---------------------------------------------------------------------------

-- Workflow columns. Ids of the defaults match `defaultTaskStatuses` in the
-- app; custom statuses get generated ids.
create table public.task_statuses (
  id text primary key default gen_random_uuid()::text,
  name text not null check (length(trim(name)) > 0),
  sort_order integer not null,
  is_done boolean not null default false,
  is_default boolean not null default false
);

insert into public.task_statuses (id, name, sort_order, is_done, is_default)
values
  ('to-do', 'To Do', 10, false, true),
  ('in-progress', 'In Progress', 20, false, true),
  ('completed', 'Completed', 30, true, true);

-- Kinds of work, such as "Bug" or "Feature".
create table public.task_types (
  id uuid primary key default gen_random_uuid(),
  name text not null unique check (length(trim(name)) > 0),
  color_hex text not null default '#667085'
    check (color_hex ~ '^#[0-9A-Fa-f]{6}$')
);

insert into public.task_types (name, color_hex)
values
  ('Feature', '#2B4BEE'),
  ('Bug', '#C9353A'),
  ('Research', '#7A5AF8'),
  ('Operations', '#23855A');

create table public.projects (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) > 0),
  description text not null default '',
  is_archived boolean not null default false,
  created_at timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- Tasks
-- ---------------------------------------------------------------------------

-- Values match the Dart enums `Priority` and `RecurrenceFrequency`.
create type public.task_priority as enum ('low', 'medium', 'high');
create type public.recurrence_frequency as enum ('daily', 'weekly', 'monthly');

create table public.tasks (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(trim(title)) > 0),
  description text not null default '',
  priority public.task_priority not null default 'medium',
  estimated_minutes integer not null check (estimated_minutes > 0),
  type_id uuid references public.task_types (id) on delete set null,
  project_id uuid references public.projects (id) on delete set null,
  -- Null for one-time tasks.
  recurrence public.recurrence_frequency,
  start_date date not null,
  created_by uuid not null default auth.uid()
    references public.profiles (id) on delete restrict,
  created_at timestamptz not null default now()
);

create index tasks_project_id_idx on public.tasks (project_id);
create index tasks_created_by_idx on public.tasks (created_by);

-- Who is responsible for a task (1..* per task, enforced by the app).
create table public.task_assignees (
  task_id uuid not null references public.tasks (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  primary key (task_id, user_id)
);

create index task_assignees_user_id_idx on public.task_assignees (user_id);

-- One scheduled day of a task. The unique (task_id, date) pair keeps
-- occurrence generation and the end-of-day job from creating duplicates
-- (REQ-NF02).
create table public.task_occurrences (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks (id) on delete cascade,
  date date not null,
  status_id text not null default 'to-do'
    references public.task_statuses (id) on delete restrict,
  unique (task_id, date)
);

create index task_occurrences_date_idx on public.task_occurrences (date);

-- Whether the current user may change the task with [p_task_id]: admins
-- always, members when they created it or are assigned to it.
create function public.can_edit_task(p_task_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_admin()
    or exists (
      select 1 from public.tasks
      where id = p_task_id and created_by = auth.uid()
    )
    or exists (
      select 1 from public.task_assignees
      where task_id = p_task_id and user_id = auth.uid()
    );
$$;

-- ---------------------------------------------------------------------------
-- Row-level security
-- ---------------------------------------------------------------------------

alter table public.profiles enable row level security;
alter table public.task_statuses enable row level security;
alter table public.task_types enable row level security;
alter table public.projects enable row level security;
alter table public.tasks enable row level security;
alter table public.task_assignees enable row level security;
alter table public.task_occurrences enable row level security;

-- Profiles: everyone sees the team; only admins change names and roles.
create policy "Team members can read profiles"
  on public.profiles for select to authenticated using (true);
create policy "Admins can update profiles"
  on public.profiles for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Statuses: anyone may add a custom status (REQ-F02); only admins rename or
-- delete them, and the defaults can't be deleted.
create policy "Team members can read statuses"
  on public.task_statuses for select to authenticated using (true);
create policy "Team members can add custom statuses"
  on public.task_statuses for insert to authenticated
  with check (not is_default);
create policy "Admins can update statuses"
  on public.task_statuses for update to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy "Admins can delete custom statuses"
  on public.task_statuses for delete to authenticated
  using (public.is_admin() and not is_default);

-- Types and projects: readable by everyone, managed by admins.
create policy "Team members can read task types"
  on public.task_types for select to authenticated using (true);
create policy "Admins can manage task types"
  on public.task_types for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

create policy "Team members can read projects"
  on public.projects for select to authenticated using (true);
create policy "Admins can manage projects"
  on public.projects for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Tasks: everyone sees all tasks; members create their own and edit the
-- ones they created or are assigned to.
create policy "Team members can read tasks"
  on public.tasks for select to authenticated using (true);
create policy "Team members can create tasks"
  on public.tasks for insert to authenticated
  with check (created_by = auth.uid());
create policy "Editors can update tasks"
  on public.tasks for update to authenticated
  using (public.can_edit_task(id))
  with check (public.can_edit_task(id));
create policy "Creators and admins can delete tasks"
  on public.tasks for delete to authenticated
  using (created_by = auth.uid() or public.is_admin());

-- Assignees and occurrences follow the permissions of their task.
create policy "Team members can read assignees"
  on public.task_assignees for select to authenticated using (true);
create policy "Editors can add assignees"
  on public.task_assignees for insert to authenticated
  with check (public.can_edit_task(task_id));
create policy "Editors can remove assignees"
  on public.task_assignees for delete to authenticated
  using (public.can_edit_task(task_id));

create policy "Team members can read occurrences"
  on public.task_occurrences for select to authenticated using (true);
create policy "Editors can add occurrences"
  on public.task_occurrences for insert to authenticated
  with check (public.can_edit_task(task_id));
create policy "Editors can update occurrences"
  on public.task_occurrences for update to authenticated
  using (public.can_edit_task(task_id))
  with check (public.can_edit_task(task_id));
create policy "Editors can delete occurrences"
  on public.task_occurrences for delete to authenticated
  using (public.can_edit_task(task_id));

-- Push changes to open Kanban and calendar screens (REQ-NF03).
alter publication supabase_realtime
  add table public.tasks, public.task_occurrences, public.task_statuses;
