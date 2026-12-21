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


-- ===== Phần bổ sung Bạn bè + thách đấu (giống schema-friends.sql) =====

create extension if not exists pgcrypto;

-- Mã bạn bè ngắn (BAN-XXXXXX) gắn với hồ sơ, duy nhất toàn hệ thống.
alter table public.profiles add column if not exists friend_code text;
create unique index if not exists profiles_friend_code_uidx
  on public.profiles (friend_code) where friend_code is not null;

-- Lời mời kết bạn: requester gửi, addressee chấp nhận/từ chối.
create table if not exists public.friendships (
  id uuid primary key default gen_random_uuid(),
  requester_id uuid not null references public.profiles (id) on delete cascade,
  addressee_id uuid not null references public.profiles (id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted','declined')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (requester_id <> addressee_id),
  unique (requester_id, addressee_id)
);
create index if not exists friendships_addressee_idx
  on public.friendships (addressee_id, status);
create index if not exists friendships_requester_idx
  on public.friendships (requester_id, status);

-- Lời mời thách đấu trong app, kèm mã phòng để bấm vào là vào đúng phòng.
create table if not exists public.challenge_invites (
  id uuid primary key default gen_random_uuid(),
  from_id uuid not null references public.profiles (id) on delete cascade,
  to_id uuid not null references public.profiles (id) on delete cascade,
  from_name text not null default 'Một thợ săn',
  room_code text not null,
  subject text not null default 'Tự học',
  duration_min integer not null default 0 check (duration_min >= 0 and duration_min <= 240),
  start_at timestamptz not null,
  status text not null default 'pending' check (status in ('pending','accepted','declined')),
  created_at timestamptz not null default now(),
  check (from_id <> to_id)
);
create index if not exists challenge_invites_to_idx
  on public.challenge_invites (to_id, status, created_at desc);

alter table public.friendships enable row level security;
alter table public.challenge_invites enable row level security;

-- friendships: chỉ hai người liên quan mới đọc/sửa/xóa được;
-- chỉ người gửi mới tạo được lời mời mang tên mình.
drop policy if exists "friendships select involved" on public.friendships;
create policy "friendships select involved"
  on public.friendships for select
  to authenticated
  using (auth.uid() = requester_id or auth.uid() = addressee_id);

drop policy if exists "friendships insert own" on public.friendships;
create policy "friendships insert own"
  on public.friendships for insert
  to authenticated
  with check (auth.uid() = requester_id);

drop policy if exists "friendships update involved" on public.friendships;
create policy "friendships update involved"
  on public.friendships for update
  to authenticated
  using (auth.uid() = requester_id or auth.uid() = addressee_id)
  with check (auth.uid() = requester_id or auth.uid() = addressee_id);

drop policy if exists "friendships delete involved" on public.friendships;
create policy "friendships delete involved"
  on public.friendships for delete
  to authenticated
  using (auth.uid() = requester_id or auth.uid() = addressee_id);

-- challenge_invites: chỉ người gửi/người nhận mới đọc được;
-- chỉ người gửi tạo được, người nhận cập nhật trạng thái.
drop policy if exists "invites select involved" on public.challenge_invites;
create policy "invites select involved"
  on public.challenge_invites for select
  to authenticated
  using (auth.uid() = from_id or auth.uid() = to_id);

drop policy if exists "invites insert own" on public.challenge_invites;
create policy "invites insert own"
  on public.challenge_invites for insert
  to authenticated
  with check (auth.uid() = from_id);

drop policy if exists "invites update involved" on public.challenge_invites;
create policy "invites update involved"
  on public.challenge_invites for update
  to authenticated
  using (auth.uid() = from_id or auth.uid() = to_id)
  with check (auth.uid() = from_id or auth.uid() = to_id);

drop policy if exists "invites delete involved" on public.challenge_invites;
create policy "invites delete involved"
  on public.challenge_invites for delete
  to authenticated
  using (auth.uid() = from_id or auth.uid() = to_id);
