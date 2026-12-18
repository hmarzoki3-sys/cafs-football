-- نادي أجيال الفريحيين الرياضي C.A.F.S — Supabase schema
-- شغّل هاد الملف كامل في Supabase Dashboard > SQL Editor > New query > Run
-- الأمان: التسجيلات واللاعبون والأداء ما كيبانوش للعموم (anon).
-- العموم يقدرو غير: يصيفطو تسجيل جديد، ويشوفو الجدول المنشور.

create extension if not exists pgcrypto;

-- ============================================================
-- الإدارة: غير الحسابات المسجلة هنا هي admin
-- ============================================================
create table if not exists public.app_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  created_at timestamptz not null default now()
);

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.app_admins where user_id = auth.uid()
  );
$$;

revoke all on function public.is_admin() from public;
revoke all on function public.is_admin() from anon;
grant execute on function public.is_admin() to authenticated;

-- ============================================================
-- updated_at
-- ============================================================
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ============================================================
-- الإعدادات: الشهر 100 / الانخراط 50 / البدلة 220 / التندار الصغار 250 / الكبار 280
-- ============================================================
create table if not exists public.settings (
  id integer primary key check (id = 1),
  monthly_fee numeric(10,2) check (monthly_fee is null or monthly_fee >= 0),
  joining_fee numeric(10,2) check (joining_fee is null or joining_fee >= 0),
  insurance_fee numeric(10,2) check (insurance_fee is null or insurance_fee >= 0),
  kit_fee numeric(10,2) check (kit_fee is null or kit_fee >= 0),
  tracksuit_small_fee numeric(10,2) check (tracksuit_small_fee is null or tracksuit_small_fee >= 0),
  tracksuit_big_fee numeric(10,2) check (tracksuit_big_fee is null or tracksuit_big_fee >= 0),
  currency text not null default 'MAD',
  season text,
  monthly_due_day integer not null default 1 check (monthly_due_day between 1 and 28),
  updated_at timestamptz not null default now()
);

insert into public.settings (id, monthly_fee, joining_fee, kit_fee, tracksuit_small_fee, tracksuit_big_fee, season)
values (1, 100, 50, 220, 250, 280, '2026-2027')
on conflict (id) do update set monthly_fee=100, joining_fee=50, kit_fee=220,
  tracksuit_small_fee=250, tracksuit_big_fee=280, season=coalesce(public.settings.season,'2026-2027');

-- ============================================================
-- التسجيلات العمومية
-- ============================================================
create table if not exists public.registrations (
  id uuid primary key default gen_random_uuid(),
  full_name text not null check (char_length(trim(full_name)) between 2 and 120),
  age integer not null check (age between 4 and 60),
  category text not null check (category in ('الصغار','الفتيان','الشباب','الكبار')),
  phone text not null check (char_length(trim(phone)) between 6 and 30),
  guardian_name text check (guardian_name is null or char_length(guardian_name) <= 120),
  position text check (position is null or char_length(position) <= 80),
  shirt_size text check (shirt_size is null or shirt_size in ('S','M','L','XL','XXL')),
  preferred_number integer check (preferred_number is null or preferred_number between 1 and 99),
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  notes text check (notes is null or char_length(notes) <= 1000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ============================================================
-- اللاعبون / الأعضاء
-- ============================================================
create table if not exists public.players (
  id uuid primary key default gen_random_uuid(),
  registration_id uuid unique references public.registrations(id) on delete set null,
  full_name text not null check (char_length(trim(full_name)) between 2 and 120),
  age integer check (age is null or age between 4 and 60),
  category text not null check (category in ('الصغار','الفتيان','الشباب','الكبار')),
  phone text check (phone is null or char_length(trim(phone)) between 6 and 30),
  guardian_name text check (guardian_name is null or char_length(guardian_name) <= 120),
  position text check (position is null or char_length(position) <= 80),
  shirt_size text check (shirt_size is null or shirt_size in ('S','M','L','XL','XXL')),
  shirt_number integer check (shirt_number is null or shirt_number between 1 and 99),
  photo_data text check (photo_data is null or char_length(photo_data) < 400000),
  joined_at date not null default current_date,
  active boolean not null default true,
  notes text check (notes is null or char_length(notes) <= 1000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ============================================================
-- الأداء: الشهري + الانخراط + البدلة + التندار الصغار/الكبار
-- period: للشهري YYYY-MM، وللباقي اسم الموسم مثلا 2026-2027
-- ============================================================
create table if not exists public.payments (
  id uuid primary key default gen_random_uuid(),
  player_id uuid not null references public.players(id) on delete cascade,
  type text not null check (type in ('monthly','joining','insurance','kit','tracksuit_small','tracksuit_big')),
  period text not null check (char_length(trim(period)) between 4 and 30),
  amount numeric(10,2) not null check (amount >= 0),
  paid_at date not null default current_date,
  due_date date,
  notes text check (notes is null or char_length(notes) <= 1000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (player_id, type, period)
);

-- ============================================================
-- جدول التدريب والمباريات
-- ============================================================
create table if not exists public.schedule_events (
  id uuid primary key default gen_random_uuid(),
  type text not null check (type in ('training','match')),
  title text check (title is null or char_length(title) <= 160),
  category text not null default 'جميع الفئات',
  starts_at timestamptz not null,
  location text check (location is null or char_length(location) <= 200),
  notes text check (notes is null or char_length(notes) <= 1000),
  published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- فهارس للبحث والتصفية مع بزاف ديال اللاعبين
create index if not exists registrations_status_created_idx
  on public.registrations (status, created_at desc);
create index if not exists players_category_active_idx
  on public.players (category, active);
create index if not exists players_full_name_idx
  on public.players (lower(full_name));
create index if not exists payments_player_type_period_idx
  on public.payments (player_id, type, period);
create index if not exists payments_due_date_idx
  on public.payments (due_date);
create index if not exists schedule_published_starts_idx
  on public.schedule_events (published, starts_at);

-- triggers
drop trigger if exists settings_updated_at on public.settings;
create trigger settings_updated_at before update on public.settings
  for each row execute function public.set_updated_at();
drop trigger if exists registrations_updated_at on public.registrations;
create trigger registrations_updated_at before update on public.registrations
  for each row execute function public.set_updated_at();
drop trigger if exists players_updated_at on public.players;
create trigger players_updated_at before update on public.players
  for each row execute function public.set_updated_at();
drop trigger if exists payments_updated_at on public.payments;
create trigger payments_updated_at before update on public.payments
  for each row execute function public.set_updated_at();
drop trigger if exists schedule_events_updated_at on public.schedule_events;
create trigger schedule_events_updated_at before update on public.schedule_events
  for each row execute function public.set_updated_at();

-- ============================================================
-- Row Level Security
-- ============================================================
alter table public.app_admins enable row level security;
alter table public.settings enable row level security;
alter table public.registrations enable row level security;
alter table public.players enable row level security;
alter table public.payments enable row level security;
alter table public.schedule_events enable row level security;

-- صلاحيات الجداول: RLS هو الحارس، وهنا كنضيّقو حتى المنح
revoke all on public.app_admins, public.settings, public.registrations,
  public.players, public.payments, public.schedule_events from anon;
revoke all on public.app_admins, public.settings, public.registrations,
  public.players, public.payments, public.schedule_events from authenticated;

grant insert on public.registrations to anon;
grant select on public.schedule_events to anon;

grant select, insert, update, delete on public.settings to authenticated;
grant select, insert, update, delete on public.registrations to authenticated;
grant select, insert, update, delete on public.players to authenticated;
grant select, insert, update, delete on public.payments to authenticated;
grant select, insert, update, delete on public.schedule_events to authenticated;
grant select, insert, update, delete on public.app_admins to authenticated;

-- سياسات الإدارة: غير app_admins
drop policy if exists "admins manage app_admins" on public.app_admins;
create policy "admins manage app_admins" on public.app_admins
  for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admins manage settings" on public.settings;
create policy "admins manage settings" on public.settings
  for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admins manage registrations" on public.registrations;
create policy "admins manage registrations" on public.registrations
  for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admins manage players" on public.players;
create policy "admins manage players" on public.players
  for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admins manage payments" on public.payments;
create policy "admins manage payments" on public.payments
  for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admins manage schedule" on public.schedule_events;
create policy "admins manage schedule" on public.schedule_events
  for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- العموم: إرسال تسجيل جديد فقط، وضروري يكون pending
-- ملاحظة: ما كاينة حتى سياسة select للعموم على registrations
drop policy if exists "anyone can submit registration" on public.registrations;
create policy "anyone can submit registration" on public.registrations
  for insert to anon
  with check (status = 'pending');

-- العموم / الأعضاء: قراءة الجدول المنشور فقط
drop policy if exists "anyone can read published schedule" on public.schedule_events;
create policy "anyone can read published schedule" on public.schedule_events
  for select to anon
  using (published = true);


-- ============================================================
-- المصاريف (الأمور المالية)
-- ============================================================
create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(trim(title)) between 1 and 200),
  amount numeric(10,2) not null check (amount >= 0),
  spent_at date not null default current_date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists expenses_spent_at_idx
  on public.expenses (spent_at desc);

drop trigger if exists expenses_updated_at on public.expenses;
create trigger expenses_updated_at before update on public.expenses
  for each row execute function public.set_updated_at();

alter table public.expenses enable row level security;

revoke all on public.expenses from anon;
revoke all on public.expenses from authenticated;
grant select, insert, update, delete on public.expenses to authenticated;

drop policy if exists "admins manage expenses" on public.expenses;
create policy "admins manage expenses" on public.expenses
  for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- ============================================================
-- أنواع الأداء ديال C.A.F.S + الأثمنة (آمن يتشغّل على قاعدة خدامة)
-- ============================================================
alter table public.settings add column if not exists kit_fee numeric(10,2) check (kit_fee is null or kit_fee >= 0);
alter table public.settings add column if not exists tracksuit_small_fee numeric(10,2) check (tracksuit_small_fee is null or tracksuit_small_fee >= 0);
alter table public.settings add column if not exists tracksuit_big_fee numeric(10,2) check (tracksuit_big_fee is null or tracksuit_big_fee >= 0);
do $$
declare c record;
begin
  for c in select conname from pg_constraint
    where conrelid='public.payments'::regclass and contype='c'
      and pg_get_constraintdef(oid) ilike '%type%'
  loop execute format('alter table public.payments drop constraint %I', c.conname); end loop;
end $$;
alter table public.payments add constraint payments_type_check
  check (type in ('monthly','joining','insurance','kit','tracksuit_small','tracksuit_big'));
insert into public.settings (id, monthly_fee, joining_fee, kit_fee, tracksuit_small_fee, tracksuit_big_fee, season)
values (1,100,50,220,250,280,'2026-2027')
on conflict (id) do update set monthly_fee=100, joining_fee=50, kit_fee=220,
  tracksuit_small_fee=250, tracksuit_big_fee=280, season=coalesce(public.settings.season,'2026-2027');

-- حصة الأحد 9:00-12:00 ملعب الريزو (الأحد الجاي إلا فات هاد الأحد)
insert into public.schedule_events (type,title,category,starts_at,location,notes,published)
select 'training','حصة تدريب','جميع الفئات',
  ((case when (date_trunc('week', now() at time zone 'Africa/Casablanca') + interval '6 days 9 hours')
        <= (now() at time zone 'Africa/Casablanca')
        then date_trunc('week', now() at time zone 'Africa/Casablanca') + interval '13 days 9 hours'
        else date_trunc('week', now() at time zone 'Africa/Casablanca') + interval '6 days 9 hours' end)
   at time zone 'Africa/Casablanca'),
  'ملعب الريزو','يوم الأحد من 9:00 صباحاً إلى 12:00', true
where not exists (select 1 from public.schedule_events where title='حصة تدريب' and location='ملعب الريزو');

-- ============================================================
-- صورة اللاعب + حضور التدريب
-- هاد البلوك آمن يتشغّل على قاعدة خدامة ديجا (migration)
-- شغّلو قبل ما ترفع admin.html الجديد
-- ============================================================
alter table public.players
  add column if not exists photo_data text
  check (photo_data is null or char_length(photo_data) < 400000);

create table if not exists public.attendance (
  id uuid primary key default gen_random_uuid(),
  player_id uuid not null references public.players(id) on delete cascade,
  session_date date not null,
  present boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (player_id, session_date)
);

create index if not exists attendance_session_date_idx
  on public.attendance (session_date);

drop trigger if exists attendance_updated_at on public.attendance;
create trigger attendance_updated_at before update on public.attendance
  for each row execute function public.set_updated_at();

alter table public.attendance enable row level security;

revoke all on public.attendance from anon;
revoke all on public.attendance from authenticated;
grant select, insert, update, delete on public.attendance to authenticated;

drop policy if exists "admins manage attendance" on public.attendance;
create policy "admins manage attendance" on public.attendance
  for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- ============================================================
-- خطوة يدوية بعد إنشاء مستخدم الإدارة في Authentication > Users
-- بالإيميل الداخلي 0669731459@cafs-football.local (الدخول فالموقع بالنمرة):
-- insert into public.app_admins (user_id, email)
-- select id, email from auth.users where email='0669731459@cafs-football.local'
-- on conflict (user_id) do nothing;
-- ============================================================
-- ============================================================
-- لصورنص (migration آمنة على قاعدة خدامة)
-- ============================================================
alter table public.settings
  add column if not exists insurance_fee numeric(10,2)
  check (insurance_fee is null or insurance_fee >= 0);
-- المبلغ كيبقى خاوي (null) حتى يحددو المسؤول من الإعدادات
update public.settings set insurance_fee=null where id=1 and insurance_fee is null;
do $$
declare c record;
begin
  for c in select conname from pg_constraint
    where conrelid='public.payments'::regclass and contype='c'
      and pg_get_constraintdef(oid) ilike '%type%'
  loop execute format('alter table public.payments drop constraint %I', c.conname); end loop;
end $$;
alter table public.payments add constraint payments_type_check
  check (type in ('monthly','joining','insurance','kit','tracksuit_small','tracksuit_big'));
-- العموم يشوفو غير مبلغ لصورنص (إلا تحدد)، بلا ما يقراو الإعدادات كاملة
create or replace function public.public_insurance_fee()
returns numeric language sql stable security definer set search_path=public
as $$ select insurance_fee from public.settings where id=1 $$;
revoke all on function public.public_insurance_fee() from public;
grant execute on function public.public_insurance_fee() to anon, authenticated;
