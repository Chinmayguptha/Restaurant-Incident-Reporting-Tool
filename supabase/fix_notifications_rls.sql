-- Run this in Supabase SQL Editor if incident submit works but notifications fail,
-- or if you already applied schema.sql before this policy was added.

create policy "profiles_read_managers" on public.profiles for select to authenticated
  using (role in ('manager', 'admin'));
