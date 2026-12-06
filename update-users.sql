-- ACCESSPATH LITE: user management update. Run ONCE in Supabase > SQL Editor > New query > Run.
-- (Already included at the bottom of setup.sql for fresh installs. Do not run both.)

alter table public.profiles add column if not exists suspended boolean not null default false;

create or replace function public.is_suspended() returns boolean
language sql security definer stable set search_path = public as $$
  select coalesce((select suspended from public.profiles where id = auth.uid()), false)
$$;

-- Suspended users cannot submit reports.
drop policy if exists "insert own pending" on public.reports;
create policy "insert own pending" on public.reports for insert to authenticated
  with check (user_id = auth.uid() and status = 'Pending' and not public.is_suspended());

-- Only admins can change other users (role, suspended). Nobody can edit their own row.
grant update on public.profiles to authenticated;
create policy "admin manage users" on public.profiles for update to authenticated
  using (public.is_admin() and id <> auth.uid())
  with check (public.is_admin() and id <> auth.uid());
