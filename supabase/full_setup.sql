-- ============================================================
-- FULL SETUP — run this ONE file in Supabase SQL Editor
-- Creates tables + functions + policies (100% free)
-- ============================================================

-- 1. TABLES
create table if not exists public.stores (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  address text not null,
  city text not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  display_name text not null,
  role text not null check (role in ('staff', 'manager', 'admin')),
  store_ids uuid[] not null default '{}',
  created_at timestamptz not null default now()
);

create table if not exists public.incidents (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null,
  category text not null,
  store_id uuid not null references public.stores(id),
  store_name text not null,
  severity text not null,
  occurred_at timestamptz not null,
  status text not null default 'Open',
  reported_by uuid not null references auth.users(id),
  reported_by_name text not null,
  image_urls text[] not null default '{}',
  ai_summary text,
  ai_suggested_category text,
  ai_suggested_severity text,
  search_terms text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  body text not null,
  incident_id uuid references public.incidents(id) on delete set null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

-- 2. SEED STORES (only if empty)
insert into public.stores (name, address, city)
select v.name, v.address, v.city
from (values
  ('California Burrito — Downtown', '123 Main St', 'Los Angeles'),
  ('California Burrito — Westside', '456 Ocean Ave', 'Santa Monica'),
  ('California Burrito — Valley', '789 Ventura Blvd', 'Burbank')
) as v(name, address, city)
where not exists (select 1 from public.stores limit 1);

-- 3. HELPER FUNCTIONS
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.profiles where id = auth.uid() and role = 'admin'
  );
$$;

create or replace function public.can_access_store(target_store_id uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select public.is_admin() or exists (
    select 1 from public.profiles
    where id = auth.uid()
      and target_store_id = any(store_ids)
  );
$$;

create or replace function public.is_manager_or_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.profiles where id = auth.uid() and role in ('manager', 'admin')
  );
$$;

-- 4. ROW LEVEL SECURITY
alter table public.stores enable row level security;
alter table public.profiles enable row level security;
alter table public.incidents enable row level security;
alter table public.notifications enable row level security;

-- 5. POLICIES (drop old ones first so re-run is safe)
drop policy if exists "stores_read" on public.stores;
drop policy if exists "stores_insert" on public.stores;
drop policy if exists "stores_update" on public.stores;
drop policy if exists "profiles_read_own" on public.profiles;
drop policy if exists "profiles_insert_own" on public.profiles;
drop policy if exists "profiles_update_own" on public.profiles;
drop policy if exists "incidents_read" on public.incidents;
drop policy if exists "incidents_insert" on public.incidents;
drop policy if exists "incidents_update" on public.incidents;
drop policy if exists "incidents_delete" on public.incidents;
drop policy if exists "notifications_read" on public.notifications;
drop policy if exists "notifications_insert" on public.notifications;
drop policy if exists "notifications_update" on public.notifications;

create policy "stores_read" on public.stores for select to authenticated using (true);
create policy "stores_insert" on public.stores for insert to authenticated with check (public.is_admin());
create policy "stores_update" on public.stores for update to authenticated using (public.is_admin());

create policy "profiles_read_own" on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_admin());
create policy "profiles_insert_own" on public.profiles for insert to authenticated
  with check (id = auth.uid());
create policy "profiles_update_own" on public.profiles for update to authenticated
  using (id = auth.uid() or public.is_admin());

create policy "incidents_read" on public.incidents for select to authenticated
  using (public.can_access_store(store_id));
create policy "incidents_insert" on public.incidents for insert to authenticated
  with check (
    public.can_access_store(store_id) and reported_by = auth.uid() and status = 'Open'
  );
create policy "incidents_update" on public.incidents for update to authenticated
  using (public.is_manager_or_admin() or reported_by = auth.uid());
create policy "incidents_delete" on public.incidents for delete to authenticated
  using (public.is_admin());

create policy "notifications_read" on public.notifications for select to authenticated
  using (user_id = auth.uid());
create policy "notifications_insert" on public.notifications for insert to authenticated
  with check (true);
create policy "notifications_update" on public.notifications for update to authenticated
  using (user_id = auth.uid());

-- 6. AUTO-CREATE PROFILE ON SIGNUP
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, email, display_name, role)
  values (new.id, new.email, coalesce(new.raw_user_meta_data->>'display_name', 'User'), 'staff')
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 7. REALTIME (skip if already added)
do $$ begin
  alter publication supabase_realtime add table public.incidents;
exception when duplicate_object then null;
end $$;

do $$ begin
  alter publication supabase_realtime add table public.notifications;
exception when duplicate_object then null;
end $$;

do $$ begin
  alter publication supabase_realtime add table public.stores;
exception when duplicate_object then null;
end $$;

-- Done! Check Table Editor → you should see stores, profiles, incidents, notifications
