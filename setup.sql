-- ACCESSPATH LITE: run this whole file once in Supabase > SQL Editor > New query > Run.

-- ========== 1. TABLES ==========
create domain public.fstatus as text not null default 'Unknown'
  check (value in ('Available','Unavailable','Unknown'));

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  email text,
  role text not null default 'user' check (role in ('user','admin')),
  created_at timestamptz not null default now()
);

-- Note: accessibility facilities are columns of this table (simpler than a separate table).
create table public.establishments (
  id bigint generated always as identity primary key,
  name text not null,
  category text not null check (category in ('Hospitals and Clinics','Educational Institutions','Shopping Centers','Government Offices','Restaurants','Public Facilities')),
  address text, description text, opening_hours text, contact_information text,
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  ramp public.fstatus, elevator public.fstatus, restroom public.fstatus,
  entrance public.fstatus, parking public.fstatus, pathway public.fstatus,
  notes text,
  verified boolean not null default false,
  is_demo boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.reports (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  establishment_id bigint references public.establishments(id) on delete set null,
  ptype text not null,
  spec text, place_name text not null, location text not null, plate text,
  issues text[] not null check (cardinality(issues) > 0),
  description text not null check (length(description) >= 10),
  seen_on date,
  status text not null default 'Pending' check (status in ('Pending','Approved','Rejected','Resolved')),
  submitted_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index on public.establishments (category);
create index on public.reports (user_id);
create index on public.reports (status);

-- ========== 2. FUNCTIONS AND TRIGGERS ==========
-- Every new sign-up gets a profile with role 'user'. The role can never come from the browser.
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, full_name, email, role)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name',''), new.email, 'user');
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

create function public.is_admin() returns boolean
language sql security definer stable set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin')
$$;

create function public.touch_updated_at() returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end $$;
create trigger t_est before update on public.establishments for each row execute function public.touch_updated_at();
create trigger t_rep before update on public.reports for each row execute function public.touch_updated_at();

-- ========== 2b. API PERMISSIONS (works even if "grant access automatically" is OFF) ==========
grant usage on schema public to anon, authenticated;
grant select on public.establishments to anon, authenticated;
grant insert, update, delete on public.establishments to authenticated;
grant select on public.profiles to authenticated;
grant select, insert, update, delete on public.reports to authenticated;

-- ========== 3. ROW LEVEL SECURITY ==========
alter table public.profiles enable row level security;
alter table public.establishments enable row level security;
alter table public.reports enable row level security;

-- profiles: read your own (admins read all). No insert/update/delete policy exists,
-- so nobody can change a role through the website.
create policy "read own profile or admin" on public.profiles for select
  using (id = auth.uid() or public.is_admin());

-- establishments: everyone can read, only admins can change.
create policy "public read" on public.establishments for select to anon, authenticated using (true);
create policy "admin insert" on public.establishments for insert to authenticated with check (public.is_admin());
create policy "admin update" on public.establishments for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "admin delete" on public.establishments for delete to authenticated using (public.is_admin());

-- reports: logged-in users create their own (always Pending) and read their own.
-- Only admins can read all, change status, or delete.
create policy "read own or admin" on public.reports for select to authenticated
  using (user_id = auth.uid() or public.is_admin());
create policy "insert own pending" on public.reports for insert to authenticated
  with check (user_id = auth.uid() and status = 'Pending');
create policy "admin update" on public.reports for update to authenticated
  using (public.is_admin()) with check (public.is_admin());
create policy "admin delete" on public.reports for delete to authenticated using (public.is_admin());

-- ========== 4. SAMPLE DATA (demonstration only, all accessibility = Unknown) ==========
insert into public.establishments (name, category, address, description, latitude, longitude, is_demo) values
('Demo Clinic (Sample)','Hospitals and Clinics','Cagayan de Oro City (approximate)','Sample record for demonstration only. Not affiliated with any real establishment.',8.4780,124.6470,true),
('Demo General Hospital (Sample)','Hospitals and Clinics','Cagayan de Oro City (approximate)','Sample record for demonstration only. Not affiliated with any real establishment.',8.4890,124.6520,true),
('Demo University Campus (Sample)','Educational Institutions','Cagayan de Oro City (approximate)','Sample record for demonstration only. Not affiliated with any real establishment.',8.4865,124.6410,true),
('Demo Mall (Sample)','Shopping Centers','Cagayan de Oro City (approximate)','Sample record for demonstration only. Not affiliated with any real establishment.',8.4855,124.6565,true),
('Demo City Hall Annex (Sample)','Government Offices','Cagayan de Oro City (approximate)','Sample record for demonstration only. Not affiliated with any real establishment.',8.4775,124.6455,true),
('Demo Provincial Office (Sample)','Government Offices','Cagayan de Oro City (approximate)','Sample record for demonstration only. Not affiliated with any real establishment.',8.4760,124.6430,true),
('Demo Cafe (Sample)','Restaurants','Cagayan de Oro City (approximate)','Sample record for demonstration only. Not affiliated with any real establishment.',8.4790,124.6485,true),
('Demo Public Park (Sample)','Public Facilities','Cagayan de Oro City (approximate)','Sample record for demonstration only. Not affiliated with any real establishment.',8.4773,124.6459,true);

-- ========== 5. MAKE AN ADMIN (run LATER, as a separate query) ==========
-- First sign up admin@accesspath.demo on the website, then run ONLY this line:
-- update public.profiles set role = 'admin' where email = 'admin@accesspath.demo';

-- ========== 6. USER MANAGEMENT (admin can change roles and suspend users) ==========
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
