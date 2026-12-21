-- Solo Leveling — phần bổ sung Bạn bè + thách đấu
-- Dán toàn bộ file này vào Supabase Dashboard > SQL Editor > New query, rồi bấm Run.
-- Chạy lại nhiều lần vẫn an toàn (if not exists / drop policy if exists).
-- Cần chạy schema.sql (bảng profiles) trước.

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
