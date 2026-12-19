-- Removing team members (UC-10, REQ-F07, REQ-NF01). A removed member is
-- deactivated rather than deleted: their comments and the tasks they
-- created stay readable under their name, and an admin can restore them.
-- Deleting their sign-in account would need the service role key, which
-- the app must never hold.

alter table public.profiles
  add column is_active boolean not null default true;

-- Whether the signed-in user is a member who hasn't been removed. Security
-- definer, so that the policies below can call it without recursing into
-- the profiles policies.
create function public.is_active_member()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and is_active
  );
$$;

-- A removed admin keeps no admin rights.
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin' and is_active
  );
$$;

-- Restrictive policies are combined with AND with the existing ones, so a
-- removed member loses access to all team data, whatever else they could
-- do before.
do $$
declare
  v_table text;
begin
  foreach v_table in array array[
    'tasks', 'task_assignees', 'task_occurrences', 'task_statuses',
    'task_types', 'projects', 'subtasks', 'comments'
  ] loop
    execute format(
      'create policy "Only active members" on public.%I as restrictive '
      'for all to authenticated '
      'using (public.is_active_member()) '
      'with check (public.is_active_member())',
      v_table
    );
  end loop;
end;
$$;

-- A removed member can still read their own profile, so that sign-in can
-- tell them why they no longer have access.
create policy "Only active members, or yourself" on public.profiles
  as restrictive for all to authenticated
  using (public.is_active_member() or id = auth.uid())
  with check (public.is_active_member());

-- Removes the member [p_user_id] from the team, or restores them when
-- [p_is_active] is true. Only admins may do this, and not to themselves,
-- so that the team always keeps an admin. A removed member stops being an
-- admin and is taken off every task; tasks that nobody else was assigned
-- to go to the admin who removed them, so that no work is left without
-- someone responsible.
create function public.set_member_active(
  p_user_id uuid,
  p_is_active boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'Only admins can remove or restore members.';
  end if;
  if p_user_id = auth.uid() then
    raise exception 'You can''t remove yourself from the team.';
  end if;

  if p_is_active then
    update public.profiles set is_active = true where id = p_user_id;
    return;
  end if;

  update public.profiles
  set is_active = false, role = 'member'
  where id = p_user_id;

  insert into public.task_assignees (task_id, user_id)
  select mine.task_id, auth.uid()
  from public.task_assignees as mine
  where mine.user_id = p_user_id
    and not exists (
      select 1 from public.task_assignees as other
      where other.task_id = mine.task_id and other.user_id <> p_user_id
    )
  on conflict do nothing;

  delete from public.task_assignees where user_id = p_user_id;
end;
$$;

grant execute on function public.set_member_active(uuid, boolean)
  to authenticated;
