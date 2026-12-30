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

-- Public mini-game leaderboard. Social handles are optional and visible only
-- when a player explicitly provides one in the game form.
create table if not exists public.class_arcade_scores (
  id uuid primary key default gen_random_uuid(),
  player_id text not null,
  player_name text not null check (char_length(player_name) between 2 and 24),
  social_platform text check (social_platform in ('instagram', 'tiktok', 'x', 'linkedin')),
  social_handle text check (social_handle is null or (char_length(social_handle) between 1 and 40 and social_handle ~ '^[A-Za-z0-9._-]+$')),
  score integer not null check (score between 1 and 100),
  created_at timestamptz not null default now(),
  check ((social_handle is null and social_platform is null) or (social_handle is not null and social_platform is not null))
);

-- Add stable browser-player IDs to any rows created by an earlier schema.
alter table public.class_arcade_scores add column if not exists player_id text;
update public.class_arcade_scores set player_id = id::text where player_id is null;
alter table public.class_arcade_scores alter column player_id set not null;
do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'class_arcade_scores_player_id_check') then
    alter table public.class_arcade_scores
      add constraint class_arcade_scores_player_id_check check (player_id ~ '^[0-9a-f-]{36}$');
  end if;
end $$;
create unique index if not exists class_arcade_scores_player_id_idx
  on public.class_arcade_scores (player_id);

create index if not exists class_arcade_scores_top_idx
  on public.class_arcade_scores (score desc, created_at asc);
alter table public.class_arcade_scores enable row level security;
revoke all on public.class_arcade_scores from anon, authenticated;
grant select, insert, update on public.class_arcade_scores to anon, authenticated;

drop policy if exists "Anyone can view class arcade leaderboard" on public.class_arcade_scores;
create policy "Anyone can view class arcade leaderboard"
  on public.class_arcade_scores for select to anon, authenticated using (true);

drop policy if exists "Anyone can submit a class arcade score" on public.class_arcade_scores;
create policy "Anyone can submit a class arcade score"
  on public.class_arcade_scores for insert to anon, authenticated
  with check (
    char_length(player_name) between 2 and 24
    and score between 1 and 100
    and (
      (social_handle is null and social_platform is null)
      or (
        social_handle is not null
        and char_length(social_handle) between 1 and 40
        and social_handle ~ '^[A-Za-z0-9._-]+$'
        and social_platform in ('instagram', 'tiktok', 'x', 'linkedin')
      )
    )
  );

do $$
begin
  if not exists (
    select 1 from pg_policies
    where schemaname = 'public' and tablename = 'class_arcade_scores'
      and policyname = 'Players can update their arcade best score'
  ) then
    create policy "Players can update their arcade best score"
      on public.class_arcade_scores for update to anon, authenticated
      using (true)
      with check (
        player_id ~ '^[0-9a-f-]{36}$'
        and char_length(player_name) between 2 and 24
        and score between 1 and 100
      );
  end if;
end $$;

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
