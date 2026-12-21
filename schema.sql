-- Solo Leveling — Supabase schema
-- Dán toàn bộ file này vào Supabase Dashboard > SQL Editor > New query, rồi bấm Run.
-- Chạy lại nhiều lần vẫn an toàn (if not exists / drop policy if exists).

create extension if not exists pgcrypto;

-- Hồ sơ thợ săn: 1 dòng cho mỗi người chơi
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default 'Thợ săn',
  total_xp integer not null default 0 check (total_xp >= 0),
  total_minutes integer not null default 0 check (total_minutes >= 0),
  current_streak integer not null default 0 check (current_streak >= 0),
  longest_streak integer not null default 0 check (longest_streak >= 0),
  last_study_date date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Mỗi trận / buổi học đã chốt giờ
create table if not exists public.study_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  subject text not null default 'Tự học',
  minutes integer not null check (minutes > 0 and minutes <= 600),
  xp integer not null default 0 check (xp >= 0),
  room_code text,
  opponent_name text,
  result text check (result in ('win', 'lose', 'draw', 'solo')),
  started_at timestamptz,
  ended_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create index if not exists study_sessions_user_ended_idx
  on public.study_sessions (user_id, ended_at desc);
create index if not exists profiles_total_xp_idx
  on public.profiles (total_xp desc);

alter table public.profiles enable row level security;
alter table public.study_sessions enable row level security;

-- profiles: ai đã vào app cũng coi được bảng xếp hạng (tên + XP + chuỗi ngày),
-- nhưng chỉ sửa được hồ sơ của chính mình.
drop policy if exists "profiles readable for leaderboard" on public.profiles;
create policy "profiles readable for leaderboard"
  on public.profiles for select
  to authenticated
  using (true);

drop policy if exists "profiles insert own" on public.profiles;
create policy "profiles insert own"
  on public.profiles for insert
  to authenticated
  with check (auth.uid() = id);

drop policy if exists "profiles update own" on public.profiles;
create policy "profiles update own"
  on public.profiles for update
  to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- study_sessions: chỉ coi và ghi buổi học của chính mình.
drop policy if exists "sessions select own" on public.study_sessions;
create policy "sessions select own"
  on public.study_sessions for select
  to authenticated
  using (auth.uid() = user_id);

drop policy if exists "sessions insert own" on public.study_sessions;
create policy "sessions insert own"
  on public.study_sessions for insert
  to authenticated
  with check (auth.uid() = user_id);
