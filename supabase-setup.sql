-- Edzésnapló: tables for the Divona Supabase project
create table if not exists public.edzes_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  weight_profile text not null default 'f' check (weight_profile in ('f','m')),
  lang text not null default 'hu' check (lang in ('hu','en')),
  training_days int[] not null default '{0,3}',
  start_date date not null default current_date,
  created_at timestamptz not null default now()
);

create table if not exists public.edzes_set_logs (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  workout_date date not null,
  exercise_id text not null,
  set_no int not null,
  reps numeric,
  kg numeric,
  done boolean not null default false,
  updated_at timestamptz not null default now(),
  unique (user_id, workout_date, exercise_id, set_no)
);
create index if not exists edzes_set_logs_user_date on public.edzes_set_logs (user_id, workout_date desc);

alter table public.edzes_profiles enable row level security;
alter table public.edzes_set_logs enable row level security;

create policy "own profile read"   on public.edzes_profiles for select to authenticated using ((select auth.uid()) = id);
create policy "own profile insert" on public.edzes_profiles for insert to authenticated with check ((select auth.uid()) = id);
create policy "own profile update" on public.edzes_profiles for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

create policy "own logs read"   on public.edzes_set_logs for select to authenticated using ((select auth.uid()) = user_id);
create policy "own logs insert" on public.edzes_set_logs for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "own logs update" on public.edzes_set_logs for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "own logs delete" on public.edzes_set_logs for delete to authenticated using ((select auth.uid()) = user_id);

-- Managers (Lili) can see everyone's profile and logs. Added by hand, never from the app.
create table if not exists public.edzes_managers (
  user_id uuid primary key references auth.users(id) on delete cascade
);
alter table public.edzes_managers enable row level security;
create policy "see own manager row" on public.edzes_managers for select to authenticated using ((select auth.uid()) = user_id);

create or replace function public.edzes_is_manager() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.edzes_managers where user_id = (select auth.uid()));
$$;
revoke execute on function public.edzes_is_manager() from public, anon;
grant execute on function public.edzes_is_manager() to authenticated;

create policy "manager reads profiles" on public.edzes_profiles for select to authenticated using ((select public.edzes_is_manager()));
create policy "manager reads logs"     on public.edzes_set_logs for select to authenticated using ((select public.edzes_is_manager()));

-- After Lili registers in the app, run once (with her email):
-- insert into public.edzes_managers (user_id) select id from auth.users where email = 'LILI_EMAIL_HERE';

-- Family list: who is auto-confirmed at sign-up, and their starting-weight profile (m = heavier).
-- Applied 2026-12-14; see the live database for the current list.
