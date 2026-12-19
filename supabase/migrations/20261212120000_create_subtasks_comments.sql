-- Subtasks (UC-05), comments (UC-06) and atomic assignee changes (UC-02).

-- Steps of a task, each with its own completion state. Deleted with the task.
create table public.subtasks (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks (id) on delete cascade,
  title text not null check (length(trim(title)) > 0),
  is_done boolean not null default false,
  created_at timestamptz not null default now()
);

create index subtasks_task_id_idx on public.subtasks (task_id, created_at);

-- Timestamped notes on a task. The author is always the signed-in user.
create table public.comments (
  id uuid primary key default gen_random_uuid(),
  task_id uuid not null references public.tasks (id) on delete cascade,
  author_id uuid not null default auth.uid()
    references public.profiles (id) on delete cascade,
  text text not null check (length(trim(text)) > 0),
  created_at timestamptz not null default now()
);

create index comments_task_id_idx on public.comments (task_id, created_at);

alter table public.subtasks enable row level security;
alter table public.comments enable row level security;

-- Subtasks follow the permissions of their task.
create policy "Team members can read subtasks"
  on public.subtasks for select to authenticated using (true);
create policy "Editors can add subtasks"
  on public.subtasks for insert to authenticated
  with check (public.can_edit_task(task_id));
create policy "Editors can update subtasks"
  on public.subtasks for update to authenticated
  using (public.can_edit_task(task_id))
  with check (public.can_edit_task(task_id));
create policy "Editors can delete subtasks"
  on public.subtasks for delete to authenticated
  using (public.can_edit_task(task_id));

-- Any team member may comment on any task, but only as themselves; authors
-- and admins may delete comments.
create policy "Team members can read comments"
  on public.comments for select to authenticated using (true);
create policy "Team members can comment as themselves"
  on public.comments for insert to authenticated
  with check (author_id = auth.uid());
create policy "Authors and admins can delete comments"
  on public.comments for delete to authenticated
  using (author_id = auth.uid() or public.is_admin());

-- Replaces the assignees of [p_task_id] with [p_user_ids] in one
-- transaction, so that a task is never left half-assigned. Runs with the
-- caller's permissions, so only editors of the task succeed. Refuses an
-- empty list, because every task needs at least one assignee (REQ-F01.1).
create function public.set_task_assignees(p_task_id uuid, p_user_ids uuid[])
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if coalesce(array_length(p_user_ids, 1), 0) = 0 then
    raise exception 'A task needs at least one assignee'
      using errcode = '23514';
  end if;

  delete from public.task_assignees
  where task_id = p_task_id and user_id <> all (p_user_ids);

  insert into public.task_assignees (task_id, user_id)
  select p_task_id, user_id from unnest(p_user_ids) as user_id
  on conflict do nothing;
end;
$$;

alter publication supabase_realtime
  add table public.subtasks, public.comments, public.profiles;
