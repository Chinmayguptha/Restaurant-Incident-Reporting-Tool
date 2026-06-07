-- Run this if schema.sql failed partway through (fixes the uuid/uuid[] error)
-- Supabase Dashboard → SQL Editor → paste all → Run

-- Fix the broken function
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

-- Enable RLS (safe to re-run)
alter table public.stores enable row level security;
alter table public.profiles enable row level security;
alter table public.incidents enable row level security;
alter table public.notifications enable row level security;

-- Drop old policies if re-running, then recreate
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

-- Trigger for new users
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

-- Realtime (ignore error if already added)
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
