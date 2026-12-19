-- End-of-day rescheduling and priority escalation (UC-09, REQ-F04, REQ-NF02).
--
-- Instead of one job at 23:59 that moves tasks forward by exactly one day,
-- process_overdue_tasks catches up: every unfinished one-time task from an
-- earlier day moves to "today" and rises one priority level per missed day.
-- That gives the same result as a nightly job, and it stays correct when a
-- run is skipped or runs twice, because tasks already on today are left
-- alone. pg_cron runs it every hour, and the apps run it when they open, so
-- the board is never stale. Recurring tasks are not touched: their days are
-- calculated from the pattern, so a missed day simply stays incomplete.

-- Where an escalated task came from, so that cards can say "Moved from
-- yesterday · was Medium". All null until the task is first escalated.
alter table public.tasks
  add column escalated_on date,
  add column escalated_from_date date,
  add column escalated_from_priority public.task_priority;

-- Returns [p_priority] raised by [p_levels] levels, stopping at high.
create function public.escalate_priority(
  p_priority public.task_priority,
  p_levels integer
)
returns public.task_priority
language sql
immutable
set search_path = ''
as $$
  select (enum_range(null::public.task_priority))[
    least(
      array_position(enum_range(null::public.task_priority), p_priority)
        + greatest(p_levels, 0),
      array_length(enum_range(null::public.task_priority), 1)
    )
  ];
$$;

-- Moves every unfinished one-time task scheduled before [p_today] to
-- [p_today] and raises its priority by the number of days it missed.
-- Returns how many tasks were moved. Runs with owner rights, because any
-- member opening the app may trigger it for everyone's tasks; [p_today] is
-- clamped to one day around the server's date, so a wrong client clock
-- can't push tasks into the future.
create function public.process_overdue_tasks(p_today date)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_server_today date := (now() at time zone 'utc')::date;
  v_today date := least(greatest(p_today, v_server_today - 1), v_server_today + 1);
  v_moved integer;
begin
  with overdue as (
    select o.id as occurrence_id, o.task_id, o.date
    from public.task_occurrences o
    join public.tasks t on t.id = o.task_id
    join public.task_statuses s on s.id = o.status_id
    where t.recurrence is null
      and o.date < v_today
      and not s.is_done
    for update of o, t
  ),
  moved_tasks as (
    update public.tasks t
    set escalated_from_priority = t.priority,
        priority = public.escalate_priority(t.priority, v_today - overdue.date),
        escalated_from_date = overdue.date,
        escalated_on = v_today
    from overdue
    where t.id = overdue.task_id
    returning t.id
  )
  update public.task_occurrences o
  set date = v_today
  from overdue
  where o.id = overdue.occurrence_id;

  get diagnostics v_moved = row_count;
  return v_moved;
end;
$$;

grant execute on function public.process_overdue_tasks(date) to authenticated;

-- Hourly run in the team's time zone, so that tasks move shortly after
-- local midnight even when nobody opens the app. Change the zone to the
-- team's own.
create extension if not exists pg_cron;

select cron.schedule(
  'taskflow-process-overdue-tasks',
  '0 * * * *',
  $$select public.process_overdue_tasks((now() at time zone 'Europe/Athens')::date)$$
);
