-- ============================================================
-- RUN THIS IN SUPABASE → SQL EDITOR (safe to run multiple times)
-- Fixes: "policy already exists" + RLS blocking submit
-- ============================================================

-- 1) Drop ALL existing policies (fixes error 42710)
drop policy if exists "stores_read" on public.stores;
drop policy if exists "stores_insert" on public.stores;
drop policy if exists "stores_update" on public.stores;
drop policy if exists "profiles_read_own" on public.profiles;
drop policy if exists "profiles_read_managers" on public.profiles;
drop policy if exists "profiles_insert_own" on public.profiles;
drop policy if exists "profiles_update_own" on public.profiles;
drop policy if exists "incidents_read" on public.incidents;
drop policy if exists "incidents_insert" on public.incidents;
drop policy if exists "incidents_update" on public.incidents;
drop policy if exists "incidents_delete" on public.incidents;
drop policy if exists "notifications_read" on public.notifications;
drop policy if exists "notifications_insert" on public.notifications;
drop policy if exists "notifications_update" on public.notifications;

-- 2) Ensure tables exist + seed stores
create table if not exists public.stores (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  address text not null,
  city text not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

insert into public.stores (name, address, city)
select * from (values
  ('California Burrito — Downtown', '123 Main St', 'Los Angeles'),
  ('California Burrito — Westside', '456 Ocean Ave', 'Santa Monica'),
  ('California Burrito — Valley', '789 Ventura Blvd', 'Burbank')
) as v(name, address, city)
where not exists (select 1 from public.stores limit 1);

-- 3) Auto-create profile on signup (bypasses RLS)
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, email, display_name, role, store_ids)
  values (
    new.id,
    coalesce(new.email, 'user@internal.local'),
    coalesce(new.raw_user_meta_data->>'display_name', 'Staff User'),
    coalesce(new.raw_user_meta_data->>'role', 'staff'),
    '{}'::uuid[]
  )
  on conflict (id) do update set
    display_name = excluded.display_name,
    role = excluded.role;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 4) Demo-friendly RLS (authenticated users can use the app)
alter table public.stores enable row level security;
alter table public.profiles enable row level security;
alter table public.incidents enable row level security;
alter table public.notifications enable row level security;

-- Stores: everyone signed in can read
create policy "stores_read" on public.stores
  for select to authenticated using (true);

create policy "stores_insert" on public.stores
  for insert to authenticated with check (true);

create policy "stores_update" on public.stores
  for update to authenticated using (true);

-- Profiles
create policy "profiles_read_own" on public.profiles
  for select to authenticated using (true);

create policy "profiles_insert_own" on public.profiles
  for insert to authenticated with check (id = auth.uid());

create policy "profiles_update_own" on public.profiles
  for update to authenticated using (id = auth.uid());

-- Incidents: any signed-in user can create + read all (for dashboard/analytics)
create policy "incidents_read" on public.incidents
  for select to authenticated using (true);

create policy "incidents_insert" on public.incidents
  for insert to authenticated
  with check (reported_by = auth.uid() and status = 'Open');

create policy "incidents_update" on public.incidents
  for update to authenticated using (true);

create policy "incidents_delete" on public.incidents
  for delete to authenticated using (true);

-- Notifications
create policy "notifications_read" on public.notifications
  for select to authenticated using (user_id = auth.uid());

create policy "notifications_insert" on public.notifications
  for insert to authenticated with check (true);

create policy "notifications_update" on public.notifications
  for update to authenticated using (user_id = auth.uid());

-- 5) Storage policies (run only if bucket "incident-images" exists)
drop policy if exists "incident_images_read" on storage.objects;
drop policy if exists "incident_images_upload" on storage.objects;

create policy "incident_images_read" on storage.objects
  for select using (bucket_id = 'incident-images');

create policy "incident_images_upload" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'incident-images');
