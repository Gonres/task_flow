-- Display extras kept from the team's first schema, for the web and desktop
-- clients: a short task number for references such as "TF-104", an
-- optional start time for calendar day views, and a colour per project.
-- None of them affects the domain rules; the mobile app ignores them.

alter table public.tasks
  add column task_number bigint generated always as identity,
  add column start_time time;

create unique index tasks_task_number_key on public.tasks (task_number);

alter table public.projects
  add column color text not null default '#667085'
    check (color ~ '^#[0-9A-Fa-f]{6}$');

-- create_task gains an optional start time. Dropped and created again,
-- because a different parameter list would otherwise add a second function
-- next to the old one.
drop function public.create_task(
  text, text, public.task_priority, integer, uuid, uuid,
  public.recurrence_frequency, date, uuid[]
);

-- Stores a task authored by the current user with its assignees, and
-- schedules a one-time task on its start date. Runs with the caller's
-- permissions, so row-level security still applies, and in one transaction,
-- so a failure never leaves a task without its assignees or its day.
-- Recurring tasks get no occurrence here: their days follow from the
-- pattern and a day is stored only once its status changes.
create function public.create_task(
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
