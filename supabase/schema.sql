-- Run this in the Supabase SQL Editor for your project.
create table if not exists public.eee_dashboard_state (
  user_id uuid primary key references auth.users (id) on delete cascade,
  data jsonb not null,
  updated_at timestamptz not null default now()
);

-- A private, short-lived activity log used by the scheduled Free-plan heartbeat.
create table if not exists public.eee_project_heartbeat (
  heartbeat_id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now()
);
alter table public.eee_project_heartbeat enable row level security;
revoke all on public.eee_project_heartbeat from anon, authenticated;
grant insert, delete on public.eee_project_heartbeat to service_role;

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

-- Public class portal and moderation queue. Visitors can read published content
-- and submit proposals without accounts. Only allowlisted admins can review them.
create table if not exists public.class_portal_content (
  id integer primary key check (id = 1),
  content jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.class_portal_admins (
  user_id uuid primary key references auth.users (id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.class_portal_submissions (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('assignment', 'resource', 'feedback')),
  payload jsonb not null check (jsonb_typeof(payload) = 'object' and octet_length(payload::text) <= 8000),
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  submitted_at timestamptz not null default now()
);

alter table public.class_portal_content enable row level security;
alter table public.class_portal_admins enable row level security;
alter table public.class_portal_submissions enable row level security;

revoke all on public.class_portal_content from anon, authenticated;
grant select on public.class_portal_content to anon, authenticated;
grant insert, update on public.class_portal_content to authenticated;

revoke all on public.class_portal_admins from anon, authenticated;
grant select on public.class_portal_admins to authenticated;

revoke all on public.class_portal_submissions from anon, authenticated;
grant insert on public.class_portal_submissions to anon, authenticated;
grant select, update on public.class_portal_submissions to authenticated;

drop policy if exists "Anyone can read published class portal" on public.class_portal_content;
create policy "Anyone can read published class portal"
  on public.class_portal_content for select to anon, authenticated using (true);

drop policy if exists "Portal admins can create published content" on public.class_portal_content;
create policy "Portal admins can create published content"
  on public.class_portal_content for insert to authenticated
  with check (id = 1 and exists (select 1 from public.class_portal_admins a where a.user_id = (select auth.uid())));

drop policy if exists "Portal admins can update published content" on public.class_portal_content;
create policy "Portal admins can update published content"
  on public.class_portal_content for update to authenticated
  using (exists (select 1 from public.class_portal_admins a where a.user_id = (select auth.uid())))
  with check (id = 1 and exists (select 1 from public.class_portal_admins a where a.user_id = (select auth.uid())));

drop policy if exists "Admins can read their own admin row" on public.class_portal_admins;
create policy "Admins can read their own admin row"
  on public.class_portal_admins for select to authenticated using (user_id = (select auth.uid()));

drop policy if exists "Visitors can submit pending class suggestions" on public.class_portal_submissions;
create policy "Visitors can submit pending class suggestions"
  on public.class_portal_submissions for insert to anon, authenticated
  with check (status = 'pending');

drop policy if exists "Portal admins can review class suggestions" on public.class_portal_submissions;
create policy "Portal admins can review class suggestions"
  on public.class_portal_submissions for select to authenticated
  using (exists (select 1 from public.class_portal_admins a where a.user_id = (select auth.uid())));

drop policy if exists "Portal admins can update class suggestions" on public.class_portal_submissions;
create policy "Portal admins can update class suggestions"
  on public.class_portal_submissions for update to authenticated
  using (exists (select 1 from public.class_portal_admins a where a.user_id = (select auth.uid())))
  with check (exists (select 1 from public.class_portal_admins a where a.user_id = (select auth.uid())));

do $$
begin
  if not exists (select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='class_portal_content') then
    alter publication supabase_realtime add table public.class_portal_content;
  end if;
end $$;

-- After creating your admin user in Supabase Auth, allowlist its user UUID:
-- insert into public.class_portal_admins (user_id) values ('YOUR-AUTH-USER-UUID');
