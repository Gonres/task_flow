-- Push task type changes to open screens, like statuses and projects, so
-- that the type choices in forms and filters stay current.
alter publication supabase_realtime add table public.task_types;
