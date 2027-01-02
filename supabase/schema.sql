-- School of Ambassadors: cohort forum foundation
-- Run this in Supabase SQL Editor after creating a new project.
-- Admin/lecturer roles must be assigned in trusted app_metadata, never user-editable user_metadata.
create extension if not exists pgcrypto;

create table if not exists public.cohorts (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  status text not null default 'planned' check (status in ('planned','active','archived')),
  created_at timestamptz not null default now()
);

create table if not exists public.cohort_memberships (
  cohort_id uuid not null references public.cohorts(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  membership_status text not null default 'active' check (membership_status in ('pending','active','suspended')),
  created_at timestamptz not null default now(),
  primary key (cohort_id, user_id)
);

create table if not exists public.course_days (
  id uuid primary key default gen_random_uuid(),
  cohort_id uuid not null references public.cohorts(id) on delete cascade,
  day_number smallint not null check (day_number between 1 and 7),
  course_title text not null,
  lecturer_user_id uuid references auth.users(id) on delete set null,
  session_starts_at timestamptz,
  meeting_url text,
  unique (cohort_id, day_number)
);

create table if not exists public.forum_questions (
  id uuid primary key default gen_random_uuid(),
  cohort_id uuid not null references public.cohorts(id) on delete cascade,
  course_day_id uuid not null references public.course_days(id) on delete cascade,
  author_user_id uuid not null references auth.users(id) on delete cascade,
  question_text text not null check (char_length(question_text) between 5 and 3000),
  moderation_status text not null default 'pending' check (moderation_status in ('pending','approved','hidden')),
  created_at timestamptz not null default now()
);

create table if not exists public.forum_messages (
  id uuid primary key default gen_random_uuid(),
  cohort_id uuid not null references public.cohorts(id) on delete cascade,
  course_day_id uuid not null references public.course_days(id) on delete cascade,
  author_user_id uuid not null references auth.users(id) on delete cascade,
  message_text text not null check (char_length(message_text) between 1 and 3000),
  created_at timestamptz not null default now()
);

create or replace function public.is_forum_admin()
returns boolean language sql stable security definer set search_path = ''
as $$ select coalesce((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin', false); $$;

create or replace function public.is_cohort_member(target_cohort uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select public.is_forum_admin() or exists (
    select 1 from public.cohort_memberships m
    where m.cohort_id = target_cohort
      and m.user_id = auth.uid()
      and m.membership_status = 'active'
  );
$$;

create or replace function public.is_assigned_lecturer(target_course_day uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.course_days d
    where d.id = target_course_day and d.lecturer_user_id = auth.uid()
  );
$$;

alter table public.cohorts enable row level security;
alter table public.cohort_memberships enable row level security;
alter table public.course_days enable row level security;
alter table public.forum_questions enable row level security;
alter table public.forum_messages enable row level security;

drop policy if exists "Members view their cohorts" on public.cohorts;
create policy "Members view their cohorts" on public.cohorts for select to authenticated
using (public.is_cohort_member(id));

drop policy if exists "Admins manage cohorts" on public.cohorts;
create policy "Admins manage cohorts" on public.cohorts for all to authenticated
using (public.is_forum_admin()) with check (public.is_forum_admin());

drop policy if exists "Members view cohort membership" on public.cohort_memberships;
create policy "Members view cohort membership" on public.cohort_memberships for select to authenticated
using (user_id = auth.uid() or public.is_cohort_member(cohort_id) or public.is_forum_admin());

drop policy if exists "Admins manage memberships" on public.cohort_memberships;
create policy "Admins manage memberships" on public.cohort_memberships for all to authenticated
using (public.is_forum_admin()) with check (public.is_forum_admin());

drop policy if exists "Cohort members view course days" on public.course_days;
create policy "Cohort members view course days" on public.course_days for select to authenticated
using (public.is_cohort_member(cohort_id) or lecturer_user_id = auth.uid());

drop policy if exists "Admins manage course days" on public.course_days;
create policy "Admins manage course days" on public.course_days for all to authenticated
using (public.is_forum_admin()) with check (public.is_forum_admin());

drop policy if exists "Cohort members and lecturers read questions" on public.forum_questions;
create policy "Cohort members and lecturers read questions" on public.forum_questions for select to authenticated
using (
  (public.is_cohort_member(cohort_id) and moderation_status = 'approved')
  or author_user_id = auth.uid()
  or public.is_assigned_lecturer(course_day_id)
  or public.is_forum_admin()
);

drop policy if exists "Eligible members submit questions" on public.forum_questions;
create policy "Eligible members submit questions" on public.forum_questions for insert to authenticated
with check (
  author_user_id = auth.uid()
  and public.is_cohort_member(cohort_id)
  and exists (select 1 from public.course_days d where d.id = course_day_id and d.cohort_id = cohort_id)
);

drop policy if exists "Admins moderate questions" on public.forum_questions;
create policy "Admins moderate questions" on public.forum_questions for update to authenticated
using (public.is_forum_admin()) with check (public.is_forum_admin());

drop policy if exists "Cohort members read forum messages" on public.forum_messages;
create policy "Cohort members read forum messages" on public.forum_messages for select to authenticated
using (
  (public.is_cohort_member(cohort_id) or public.is_assigned_lecturer(course_day_id) or public.is_forum_admin())
  and exists (select 1 from public.course_days d where d.id = course_day_id and d.cohort_id = cohort_id)
);

drop policy if exists "Cohort members and assigned lecturers post messages" on public.forum_messages;
create policy "Cohort members and assigned lecturers post messages" on public.forum_messages for insert to authenticated
with check (
  author_user_id = auth.uid()
  and (
    public.is_cohort_member(cohort_id)
    or public.is_assigned_lecturer(course_day_id)
    or public.is_forum_admin()
  )
  and exists (select 1 from public.course_days d where d.id = course_day_id and d.cohort_id = cohort_id)
);

drop policy if exists "Admins moderate messages" on public.forum_messages;
create policy "Admins moderate messages" on public.forum_messages for delete to authenticated
using (public.is_forum_admin());

grant select, insert, update, delete on public.cohorts to authenticated;
grant select, insert, update, delete on public.cohort_memberships to authenticated;
grant select, insert, update, delete on public.course_days to authenticated;
grant select, insert, update on public.forum_questions to authenticated;
grant select, insert, delete on public.forum_messages to authenticated;

-- After creating the tables, enable Realtime for forum_messages in Database > Publications.
-- Assign trusted roles by setting app_metadata.role to 'admin' or 'lecturer' using a secure admin process.
-- Never place a Supabase secret/service-role key in website JavaScript.
