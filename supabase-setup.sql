-- 娜娜老师纪念墙 · Supabase 建表脚本
-- 用法：Supabase 控制台 → SQL Editor → New query → 粘贴全部 → Run

create table if not exists public.wall_notes (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  name text not null,
  cls text default '',
  rel text default '',
  body text not null,
  color text default '#ffe9a8',
  rot text default '0',
  status text not null default 'wait' check (status in ('wait','ok','rejected'))
);

create index if not exists wall_notes_status_created on public.wall_notes (status, created_at desc);

alter table public.wall_notes enable row level security;

-- 游客：只能读已发布（ok）
drop policy if exists "public read ok" on public.wall_notes;
create policy "public read ok" on public.wall_notes
  for select using (status = 'ok');

-- 游客：只能插入待审（wait）
drop policy if exists "anon insert wait" on public.wall_notes;
create policy "anon insert wait" on public.wall_notes
  for insert with check (status = 'wait');

-- 管理员（authenticated）：全部读写
drop policy if exists "admin all" on public.wall_notes;
create policy "admin all" on public.wall_notes
  for all to authenticated using (true) with check (true);

-- 创建管理员账号：Authentication → Users → Add user → 邮箱+密码
-- 把该邮箱填进 config.js 的 ADMIN_EMAIL
