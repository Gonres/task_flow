-- Atomic task creation for the app's `SupabaseTaskRepository.createTask`, and
-- realtime updates for assignee changes.

-- Stores a task authored by the current user with its assignees, and
-- schedules a one-time task on its start date. Runs with the caller's
-- permissions, so row-level security still applies, and in one transaction,
-- so a failure never leaves a task without its assignees or its day.
-- Recurring tasks get no occurrence here: the app calculates their days from
-- the pattern and stores a day only once its status changes.
create function public.create_task(
  p_title text,
  p_description text,
  p_priority public.task_priority,
  p_estimated_minutes integer,
  p_type_id uuid,
  p_project_id uuid,
  p_recurrence public.recurrence_frequency,
  p_start_date date,
  p_assignee_ids uuid[]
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
    recurrence, start_date
  )
  values (
    p_title, coalesce(p_description, ''), p_priority, p_estimated_minutes,
    p_type_id, p_project_id, p_recurrence, p_start_date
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

alter publication supabase_realtime add table public.task_assignees;
