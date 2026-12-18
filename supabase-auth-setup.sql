-- 纪念墙 · 注册登录 + 严格 ownership 权限
-- Supabase SQL Editor → New query → 粘贴全部 → Run

-- 1) 管理员表
create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade
);
insert into public.admin_users (user_id)
  select id from auth.users where email = 'eason111222333444@outlook.com'
  on conflict do nothing;

-- 2) 便利贴加作者字段
alter table public.wall_notes
  add column if not exists user_id uuid references auth.users(id) on delete cascade,
  add column if not exists author text not null default '';

-- 3) 清理无主的旧测试数据
delete from public.wall_notes where user_id is null;

-- 4) 管理员判断函数（security definer，避免 RLS 递归）
create or replace function public.is_admin()
returns boolean language sql security definer stable set search_path = public
as $$ select exists(select 1 from public.admin_users where user_id = auth.uid()); $$;

-- 5) 重建 RLS
alter table public.wall_notes enable row level security;
drop policy if exists "public read ok" on public.wall_notes;
drop policy if exists "anon insert wait" on public.wall_notes;
drop policy if exists "admin all" on public.wall_notes;
drop policy if exists "owner read own" on public.wall_notes;
drop policy if exists "owner insert" on public.wall_notes;
drop policy if exists "owner update own" on public.wall_notes;
drop policy if exists "owner delete own" on public.wall_notes;
drop policy if exists "admin all v2" on public.wall_notes;

-- 所有人可读已发布
create policy "public read ok" on public.wall_notes
  for select using (status = 'ok');
-- 登录用户可读自己的（含待审/被拒）
create policy "owner read own" on public.wall_notes
  for select to authenticated using (user_id = auth.uid());
-- 只有登录用户能写，且只能写自己的、状态必须是待审
create policy "owner insert" on public.wall_notes
  for insert to authenticated with check (user_id = auth.uid() and status = 'wait');
-- 只能改自己的；改后必须仍是待审（编辑已发布的会自动退回待审重新审核）
create policy "owner update own" on public.wall_notes
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid() and status = 'wait');
-- 只能删自己的
create policy "owner delete own" on public.wall_notes
  for delete to authenticated using (user_id = auth.uid());
-- 管理员全部权限
create policy "admin all v2" on public.wall_notes
  for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- 管理员表本身：只有管理员能读
alter table public.admin_users enable row level security;
drop policy if exists "admin read self" on public.admin_users;
create policy "admin read self" on public.admin_users
  for select to authenticated using (user_id = auth.uid());
