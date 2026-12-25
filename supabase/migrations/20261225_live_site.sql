-- Awelen Community: live site setup (run after 20261120_phase2_public_side.sql).
-- Paste into Supabase > SQL Editor and press Run. Safe to run again.

-- 1. Each member's own courses, eBooks, bookings and profile extras
create table if not exists public.member_state (
  user_id uuid primary key references auth.users(id) on delete cascade,
  data jsonb not null check (pg_column_size(data) < 200000),
  updated_at timestamptz not null default now()
);
drop trigger if exists member_state_touch on public.member_state;
create trigger member_state_touch before update on public.member_state for each row execute function public.touch_updated_at();
alter table public.member_state enable row level security;
drop policy if exists "people read own state" on public.member_state;
create policy "people read own state" on public.member_state for select to authenticated using (user_id = auth.uid());
drop policy if exists "people add own state" on public.member_state;
create policy "people add own state" on public.member_state for insert to authenticated with check (user_id = auth.uid());
drop policy if exists "people update own state" on public.member_state;
create policy "people update own state" on public.member_state for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "admins read member state" on public.member_state;
create policy "admins read member state" on public.member_state for select to authenticated using (public.is_app_admin('admin'));
grant select, insert, update on public.member_state to authenticated;

-- 2. The published site: what the Admin portal saves for every visitor
create table if not exists public.site_content (
  id text primary key,
  data jsonb not null,
  updated_at timestamptz not null default now(),
  updated_by text
);
drop trigger if exists site_content_touch on public.site_content;
create trigger site_content_touch before update on public.site_content for each row execute function public.touch_updated_at();
alter table public.site_content enable row level security;
drop policy if exists "anyone reads the site" on public.site_content;
create policy "anyone reads the site" on public.site_content for select to anon, authenticated using (true);
drop policy if exists "team publishes the site" on public.site_content;
create policy "team publishes the site" on public.site_content for all to authenticated
  using (public.is_app_admin('editor')) with check (public.is_app_admin('editor'));
grant select on public.site_content to anon, authenticated;
grant insert, update, delete on public.site_content to authenticated;

-- 3. Columns the Admin portal's member list uses
alter table public.profiles add column if not exists local_id text;
alter table public.profiles add column if not exists courses text[] not null default '{}';
alter table public.profiles add column if not exists affiliate jsonb;
update public.profiles set local_id = id::text where local_id is null;
alter table public.profiles alter column local_id set default gen_random_uuid()::text;
create unique index if not exists profiles_local_id_key on public.profiles (local_id);

notify pgrst, 'reload schema';
