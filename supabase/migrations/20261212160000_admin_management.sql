-- Administration (UC-10, REQ-F07, REQ-NF01): member roles, projects and
-- custom statuses. Row-level security from the first migration already
-- limits these tables to admins; this adds the safety rules around them.

-- Keeps at least one administrator, so that the team can never lock itself
-- out of managing roles, projects and statuses.
create function public.keep_one_admin()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.role = 'admin' and new.role <> 'admin' and not exists (
    select 1 from public.profiles
    where role = 'admin' and id <> old.id
  ) then
    raise exception 'The team needs at least one admin.';
  end if;
  return new;
end;
$$;

create trigger keep_one_admin
  before update of role on public.profiles
  for each row execute function public.keep_one_admin();

-- Deletes the custom status [p_status_id] after moving every task in it
-- back to the first status, so that no task is left without a column.
-- Only admins may do this, and the default statuses can't be deleted.
create function public.delete_status(p_status_id text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_fallback text;
begin
  if not public.is_admin() then
    raise exception 'Only admins can delete statuses.';
  end if;
  if exists (
    select 1 from public.task_statuses
    where id = p_status_id and is_default
  ) then
    raise exception 'Default statuses can''t be deleted.';
  end if;

  select id into v_fallback
  from public.task_statuses
  where id <> p_status_id
  order by sort_order
  limit 1;

  update public.task_occurrences
  set status_id = v_fallback
  where status_id = p_status_id;

  delete from public.task_statuses where id = p_status_id;
end;
$$;

grant execute on function public.delete_status(text) to authenticated;

-- Project names are unique ignoring case, so that the project picker never
-- shows two that look the same.
create unique index projects_name_key on public.projects (lower(name));

-- Raise the "needs an assignee" error with a message the app can show as
-- is, instead of a generic check violation.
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

alter publication supabase_realtime add table public.projects;
