-- Project membership and task visibility. Admins add people to projects;
-- members see only the tasks of their projects plus tasks without a
-- project, and only the projects they belong to. Only admins choose who is
-- assigned to a task: a member's new task is assigned to themselves, and
-- assignees of a project task must be members of that project. Admins see
-- and may be assigned to every task, because they oversee the whole team.

create table public.project_members (
  project_id uuid not null references public.projects (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (project_id, user_id)
);

create index project_members_user_id_idx on public.project_members (user_id);

-- Keeps the tasks people already work on visible to them: the creators and
-- assignees of every project task become members of that project.
insert into public.project_members (project_id, user_id)
select t.project_id, t.created_by
from public.tasks as t
where t.project_id is not null
union
select t.project_id, a.user_id
from public.tasks as t
join public.task_assignees as a on a.task_id = t.id
where t.project_id is not null
on conflict do nothing;

-- ---------------------------------------------------------------------------
-- Helper functions. Security definer, so that policies can call them
-- without recursing into the policies of the tables they read.
-- ---------------------------------------------------------------------------

-- Whether the current user belongs to the project with [p_project_id].
create function public.is_project_member(p_project_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.project_members
    where project_id = p_project_id and user_id = auth.uid()
  );
$$;

-- Whether [p_user_id] may be assigned to a task in [p_project_id]: anyone
-- for a task without a project, otherwise the project's members and admins.
create function public.can_be_assigned(p_user_id uuid, p_project_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_project_id is null
    or exists (
      select 1 from public.project_members
      where project_id = p_project_id and user_id = p_user_id
    )
    or exists (
      select 1 from public.profiles
      where id = p_user_id and role = 'admin' and is_active
    );
$$;

-- Whether the current user may see the task with [p_task_id]: admins
-- always, others when it has no project or they belong to its project.
create function public.can_see_task(p_task_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_admin()
    or exists (
      select 1 from public.tasks
      where id = p_task_id
        and (project_id is null or public.is_project_member(project_id))
    );
$$;

-- Editors must also be able to see the task, so that someone taken off a
-- project can no longer change the tasks they created there.
create or replace function public.can_edit_task(p_task_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.can_see_task(p_task_id)
    and (
      public.is_admin()
      or exists (
        select 1 from public.tasks
        where id = p_task_id and created_by = auth.uid()
      )
      or exists (
        select 1 from public.task_assignees
        where task_id = p_task_id and user_id = auth.uid()
      )
    );
$$;

-- ---------------------------------------------------------------------------
-- Row-level security
-- ---------------------------------------------------------------------------

alter table public.project_members enable row level security;

-- Members see who else is in their projects. Changes go through
-- set_project_member only, which also hands over the tasks of someone
-- leaving a project, so there are no insert or delete policies.
create policy "Admins and fellow members can read project members"
  on public.project_members for select to authenticated
  using (public.is_admin() or public.is_project_member(project_id));
create policy "Only active members" on public.project_members
  as restrictive for all to authenticated
  using (public.is_active_member())
  with check (public.is_active_member());

drop policy "Team members can read projects" on public.projects;
create policy "Admins and members can read projects"
  on public.projects for select to authenticated
  using (public.is_admin() or public.is_project_member(id));

-- Tasks: visible as described above. Members create and move tasks only
-- into projects they belong to.
drop policy "Team members can read tasks" on public.tasks;
create policy "Team members can read visible tasks"
  on public.tasks for select to authenticated
  using (
    public.is_admin()
    or project_id is null
    or public.is_project_member(project_id)
  );

drop policy "Team members can create tasks" on public.tasks;
create policy "Team members can create tasks in their projects"
  on public.tasks for insert to authenticated
  with check (
    created_by = auth.uid()
    and (
      project_id is null
      or public.is_admin()
      or public.is_project_member(project_id)
    )
  );

drop policy "Editors can update tasks" on public.tasks;
create policy "Editors can update tasks within their projects"
  on public.tasks for update to authenticated
  using (public.can_edit_task(id))
  with check (
    public.can_edit_task(id)
    and (
      project_id is null
      or public.is_admin()
      or public.is_project_member(project_id)
    )
  );

-- Assignees: only admins change them. A member may add only themselves to
-- a task they created, which is what create_task does for their new task.
drop policy "Team members can read assignees" on public.task_assignees;
create policy "Team members can read assignees of visible tasks"
  on public.task_assignees for select to authenticated
  using (public.can_see_task(task_id));

drop policy "Editors can add assignees" on public.task_assignees;
create policy "Admins, or creators assigning themselves, can add assignees"
  on public.task_assignees for insert to authenticated
  with check (
    public.is_admin()
    or (
      user_id = auth.uid()
      and exists (
        select 1 from public.tasks
        where id = task_id and created_by = auth.uid()
      )
    )
  );

drop policy "Editors can remove assignees" on public.task_assignees;
create policy "Admins can remove assignees"
  on public.task_assignees for delete to authenticated
  using (public.is_admin());

-- The rest of a task is visible to whoever can see the task.
drop policy "Team members can read occurrences" on public.task_occurrences;
create policy "Team members can read occurrences of visible tasks"
  on public.task_occurrences for select to authenticated
  using (public.can_see_task(task_id));

drop policy "Team members can read subtasks" on public.subtasks;
create policy "Team members can read subtasks of visible tasks"
  on public.subtasks for select to authenticated
  using (public.can_see_task(task_id));

drop policy "Team members can read comments" on public.comments;
create policy "Team members can read comments on visible tasks"
  on public.comments for select to authenticated
  using (public.can_see_task(task_id));

drop policy "Team members can comment as themselves" on public.comments;
create policy "Team members can comment on visible tasks as themselves"
  on public.comments for insert to authenticated
  with check (author_id = auth.uid() and public.can_see_task(task_id));

-- ---------------------------------------------------------------------------
-- Assignees must belong to the task's project
-- ---------------------------------------------------------------------------

-- Refuses an assignee who isn't a member of the task's project, so that
-- everyone assigned to a task can see it.
create function public.check_assignee_in_project()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_project_id uuid;
begin
  select project_id into v_project_id
  from public.tasks where id = new.task_id;
  if not public.can_be_assigned(new.user_id, v_project_id) then
    raise exception 'Only members of the task''s project can be assigned to it.';
  end if;
  return new;
end;
$$;

create trigger task_assignees_in_project
  before insert or update on public.task_assignees
  for each row execute function public.check_assignee_in_project();

-- Refuses moving a task into a project that one of its assignees doesn't
-- belong to.
create function public.check_assignees_in_new_project()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (
    select 1 from public.task_assignees
    where task_id = new.id
      and not public.can_be_assigned(user_id, new.project_id)
  ) then
    raise exception
      'Everyone assigned to the task must be a member of that project.';
  end if;
  return new;
end;
$$;

create trigger tasks_assignees_in_project
  before update of project_id on public.tasks
  for each row
  when (new.project_id is distinct from old.project_id)
  execute function public.check_assignees_in_new_project();

-- ---------------------------------------------------------------------------
-- Functions the app calls
-- ---------------------------------------------------------------------------

-- Only admins replace a task's assignees. Still refuses an empty list,
-- because every task needs at least one assignee.
create or replace function public.set_task_assignees(
  p_task_id uuid,
  p_user_ids uuid[]
)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'Only admins can choose who is assigned to a task.';
  end if;
  if coalesce(array_length(p_user_ids, 1), 0) = 0 then
    raise exception 'A task needs at least one assignee.';
  end if;

  delete from public.task_assignees
  where task_id = p_task_id and user_id <> all (p_user_ids);

  insert into public.task_assignees (task_id, user_id)
  select p_task_id, user_id from unnest(p_user_ids) as user_id
  on conflict do nothing;
end;
$$;

-- Same as before, but tells a member clearly that they can only assign
-- their new task to themselves, instead of failing on a policy.
create or replace function public.create_task(
  p_title text,
  p_description text,
  p_priority public.task_priority,
  p_estimated_minutes integer,
  p_type_id uuid,
  p_project_id uuid,
  p_recurrence public.recurrence_frequency,
  p_start_date date,
  p_assignee_ids uuid[],
  p_start_time time default null
)
returns public.tasks
language plpgsql
security invoker
set search_path = ''
as $$
declare
  v_task public.tasks;
begin
  if not public.is_admin()
    and coalesce(p_assignee_ids, '{}') <> array[auth.uid()] then
    raise exception 'You can only assign your own tasks to yourself.';
  end if;

  insert into public.tasks (
    title, description, priority, estimated_minutes, type_id, project_id,
    recurrence, start_date, start_time
  )
  values (
    p_title, coalesce(p_description, ''), p_priority, p_estimated_minutes,
    p_type_id, p_project_id, p_recurrence, p_start_date, p_start_time
  )
  returning * into v_task;

  insert into public.task_assignees (task_id, user_id)
  select v_task.id, assignee_id
  from unnest(coalesce(p_assignee_ids, '{}')) as assignee_id;

  if p_recurrence is null then
    insert into public.task_occurrences (task_id, date)
    values (v_task.id, p_start_date);
  end if;

  return v_task;
end;
$$;

-- Adds [p_user_id] to the project [p_project_id], or takes them off it
-- when [p_is_member] is false. Only admins may do this. Someone leaving a
-- project is taken off its tasks; tasks nobody else was assigned to go to
-- the admin who removed them, so that no work is left without someone
-- responsible.
create function public.set_project_member(
  p_project_id uuid,
  p_user_id uuid,
  p_is_member boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'Only admins can change who is in a project.';
  end if;

  if p_is_member then
    insert into public.project_members (project_id, user_id)
    values (p_project_id, p_user_id)
    on conflict do nothing;
    return;
  end if;

  insert into public.task_assignees (task_id, user_id)
  select mine.task_id, auth.uid()
  from public.task_assignees as mine
  join public.tasks as t on t.id = mine.task_id
  where t.project_id = p_project_id
    and mine.user_id = p_user_id
    and not exists (
      select 1 from public.task_assignees as other
      where other.task_id = mine.task_id and other.user_id <> p_user_id
    )
  on conflict do nothing;

  delete from public.task_assignees as a
  using public.tasks as t
  where t.id = a.task_id
    and t.project_id = p_project_id
    and a.user_id = p_user_id;

  delete from public.project_members
  where project_id = p_project_id and user_id = p_user_id;
end;
$$;

grant execute on function public.set_project_member(uuid, uuid, boolean)
  to authenticated;

alter publication supabase_realtime add table public.project_members;
