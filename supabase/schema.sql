-- Run this in the Supabase SQL Editor for your project.
create table if not exists public.eee_dashboard_state (
  user_id uuid primary key references auth.users (id) on delete cascade,
  data jsonb not null,
  updated_at timestamptz not null default now()
);

alter table public.eee_dashboard_state enable row level security;

grant select, insert, update on public.eee_dashboard_state to authenticated;

drop policy if exists "Users can read their own EEE dashboard" on public.eee_dashboard_state;
create policy "Users can read their own EEE dashboard"
  on public.eee_dashboard_state for select to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can create their own EEE dashboard" on public.eee_dashboard_state;
create policy "Users can create their own EEE dashboard"
  on public.eee_dashboard_state for insert to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update their own EEE dashboard" on public.eee_dashboard_state;
create policy "Users can update their own EEE dashboard"
  on public.eee_dashboard_state for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Enable live cross-device updates through Supabase Realtime.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'eee_dashboard_state'
  ) then
    alter publication supabase_realtime add table public.eee_dashboard_state;
  end if;
end $$;
