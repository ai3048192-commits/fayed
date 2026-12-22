-- =============================================================================
-- FAYED | فايض — Supabase database (Postgres + RLS + Storage)
-- =============================================================================
-- ملف واحد ينشئ قاعدة البيانات كاملة بكل طبقات الحماية. يُشغَّل مرة واحدة على
-- مشروع Supabase جديد:
--   * إما من SQL Editor في لوحة Supabase (الصق الملف كله واضغط Run)
--   * أو:  supabase link --project-ref <ref>  ثم  supabase db push
--
-- Firebase يبقى للإشعارات فقط (FCM). كل البيانات والملفات والحسابات هنا.
--
-- طبقات الحماية (Defense in depth):
--   1. RLS مفعّل على كل جدول، والافتراضي "رفض". لا يوجد أي وصول لدور anon.
--   2. صلاحيات أعمدة (column-level GRANT): العميل لا يستطيع حتى محاولة كتابة
--      الحقول الحساسة (role, account_status, status, verified, ...).
--   3. كل تغيير حالة (طلب/تبرع/حساب/منشأة/بلاغ/إعدادات) يتم عبر دوال RPC على
--      الخادم فقط (SECURITY DEFINER, search_path فارغ) تتحقق من الدور
--      والانتقال المسموح وتكتب سجل تدقيق في نفس المعاملة.
--   4. CHECK constraints لكل الحقول (أطوال، أنماط، نطاقات).
--   5. سجل تدقيق وخط زمني وملاحظات append-only: لا تعديل ولا حذف حتى للمدير.
--   6. Rate limiting على إنشاء الطلبات والتبرعات والبلاغات.
--   7. كشف تكرار الروشتات (نفس الـ hash) بين المستخدمين → riskFlags.
--   8. بيانات التواصل للمستفيد في جدول منفصل لا يقرؤه الطبيب.
--   9. الصرف (fulfilled / dispensed) مقفول حتى يفعّله المدير.
--  10. MFA اختياري للمديرين (aal2) عبر platform_settings.require_admin_mfa.
--  11. Storage: buckets خاصة، حدود حجم وأنواع ملفات، ومسارات مربوطة بالمالك.
--  12. الدوال المساعدة في schema "private" غير المكشوفة عبر الـ API.
-- =============================================================================

begin;

-- -----------------------------------------------------------------------------
-- 0. Schemas & base hardening
-- -----------------------------------------------------------------------------
create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

-- Future objects created by "postgres" in public must be granted explicitly.
alter default privileges for role postgres in schema public revoke all on tables from anon;
alter default privileges for role postgres in schema public revoke all on sequences from anon;
alter default privileges for role postgres in schema public revoke execute on functions from public, anon;
alter default privileges for role postgres in schema private revoke execute on functions from public, anon;

-- -----------------------------------------------------------------------------
-- 1. Enums
-- -----------------------------------------------------------------------------
create type public.user_role       as enum ('donor', 'beneficiary', 'pharmacist', 'doctor', 'charity', 'admin');
create type public.account_status  as enum ('active', 'pending', 'suspended', 'rejected');
create type public.facility_type   as enum ('pharmacy', 'charity');
create type public.facility_status as enum ('pending', 'approved', 'suspended', 'rejected');
create type public.donation_status as enum ('submitted', 'under_review', 'accepted', 'received', 'available',
                                            'dispensed', 'rejected', 'withdrawn', 'withdrawn_by_facility');
create type public.request_status  as enum ('submitted', 'under_review', 'needs_info', 'medical_review',
                                            'pharmacy_review', 'approved', 'fulfilled', 'rejected',
                                            'appealed', 'cancelled');
create type public.report_status   as enum ('open', 'investigating', 'resolved', 'dismissed');
create type public.report_target   as enum ('medicine', 'facility', 'request', 'donation', 'user', 'app');
create type public.audit_target    as enum ('request', 'donation', 'user', 'professional', 'facility',
                                            'report', 'settings', 'catalog');
create type public.ref_type        as enum ('request', 'donation', 'account', 'facility', 'report');

-- -----------------------------------------------------------------------------
-- 2. Tables
-- -----------------------------------------------------------------------------

-- 2.1 facilities (pharmacy / charity) ----------------------------------------
create table public.facilities (
  id             uuid primary key default gen_random_uuid(),
  name           text not null check (char_length(name) between 2 and 120),
  type           public.facility_type not null,
  governorate    text not null check (char_length(governorate) between 2 and 40),
  address        text not null check (char_length(address) between 5 and 200),
  phone          text check (phone is null or phone ~ '^\+?[0-9 ]{6,20}$'),
  license_number text check (license_number is null or char_length(license_number) between 1 and 40),
  owner_id       uuid not null default auth.uid() references auth.users (id) on delete restrict,
  status         public.facility_status not null default 'pending',
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

-- 2.2 profiles (1:1 with auth.users) -----------------------------------------
create table public.profiles (
  id                    uuid primary key references auth.users (id) on delete cascade,
  display_name          text not null check (char_length(btrim(display_name)) between 2 and 80),
  role                  public.user_role not null default 'beneficiary',
  account_status        public.account_status not null default 'active',
  governorate           text check (governorate is null or char_length(governorate) between 2 and 40),
  locale                text not null default 'ar' check (locale in ('ar', 'en')),
  notification_prefs    jsonb not null default '{}'::jsonb
                        check (jsonb_typeof(notification_prefs) = 'object'
                               and pg_column_size(notification_prefs) < 2048),
  facility_id           uuid references public.facilities (id) on delete set null,
  last_request_at       timestamptz,
  deletion_requested_at timestamptz,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  -- staff of a facility must be pharmacist/charity
  constraint facility_only_for_facility_staff
    check (facility_id is null or role in ('pharmacist', 'charity'))
);

-- 2.3 professionals (doctor / pharmacist / charity license profile) ----------
create table public.professionals (
  user_id          uuid primary key default auth.uid() references public.profiles (id) on delete cascade,
  full_name        text not null check (char_length(full_name) between 3 and 100),
  specialty        text not null check (char_length(specialty) between 2 and 80),
  license_number   text not null check (char_length(license_number) between 3 and 40),
  workplace        text not null check (char_length(workplace) between 2 and 120),
  years_experience int  not null check (years_experience between 0 and 70),
  bio              text check (bio is null or char_length(bio) <= 600),
  links            text check (links is null or char_length(links) <= 300),
  license_files    int  not null default 0 check (license_files between 0 and 3),
  verified         boolean not null default false,
  verified_at      timestamptz,
  verified_by      uuid references public.profiles (id),
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

-- 2.4 donations --------------------------------------------------------------
create table public.donations (
  id                  uuid primary key default gen_random_uuid(),
  donor_id            uuid not null references public.profiles (id) on delete restrict,
  medicine_name       text not null check (char_length(medicine_name) between 2 and 120),
  active_ingredient   text check (active_ingredient is null or char_length(active_ingredient) <= 120),
  strength            text check (strength is null or char_length(strength) <= 40),
  dosage_form         text not null check (char_length(dosage_form) between 2 and 40),
  quantity            int  not null check (quantity between 1 and 100),
  category            text check (category is null or char_length(category) <= 80),
  expiry_year         int  not null check (expiry_year between 2024 and 2100),
  expiry_month        int  not null check (expiry_month between 1 and 12),
  storage_note        text check (storage_note is null or char_length(storage_note) <= 300),
  governorate         text not null check (char_length(governorate) between 2 and 40),
  dropoff_facility_id uuid not null references public.facilities (id) on delete restrict,
  photo_count         int  not null check (photo_count between 1 and 4),
  search_name         text not null check (char_length(search_name) between 2 and 120),
  status              public.donation_status not null default 'submitted',
  checks              jsonb check (checks is null or jsonb_typeof(checks) = 'object'),
  batch_number        text check (batch_number is null or char_length(batch_number) <= 40),
  rejection_reason    text check (rejection_reason is null or char_length(rejection_reason) between 5 and 500),
  reviewer_id         uuid references public.profiles (id),
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now(),
  -- acceptance requires the pharmacist's physical checks
  constraint accepted_requires_checks check (
    status not in ('accepted', 'received', 'available', 'dispensed')
    or (checks ->> 'expiryOk' = 'true' and checks ->> 'packagingOk' = 'true'
        and checks ->> 'storageOk' = 'true' and checks ->> 'notRestricted' = 'true')),
  constraint rejected_requires_reason check (status <> 'rejected' or rejection_reason is not null)
);

-- 2.5 catalog: public projection of AVAILABLE donations, never any donor data.
--     Maintained only by a trigger; clients can only read it.
create table public.catalog (
  donation_id       uuid primary key references public.donations (id) on delete cascade,
  medicine_name     text not null,
  active_ingredient text,
  strength          text,
  dosage_form       text not null,
  category          text,
  expiry_year       int  not null,
  expiry_month      int  not null,
  facility_id       uuid not null references public.facilities (id) on delete cascade,
  facility_name     text not null,
  governorate       text not null,
  search_name       text not null,
  listed_at         timestamptz not null default now()
);

-- 2.6 medicine requests ------------------------------------------------------
create table public.requests (
  id                    uuid primary key default gen_random_uuid(),
  beneficiary_id        uuid not null references public.profiles (id) on delete restrict,
  medicine_name         text not null check (char_length(medicine_name) between 2 and 120),
  active_ingredient     text check (active_ingredient is null or char_length(active_ingredient) <= 120),
  strength              text check (strength is null or char_length(strength) <= 40),
  dosage_form           text not null check (char_length(dosage_form) between 2 and 40),
  quantity              int  not null check (quantity between 1 and 100),
  notes                 text check (notes is null or char_length(notes) <= 500),
  governorate           text not null check (char_length(governorate) between 2 and 40),
  facility_id           uuid not null references public.facilities (id) on delete restrict,
  catalog_item_id       uuid references public.donations (id) on delete set null,
  for_someone_else      boolean not null default false,
  requires_prescription boolean not null default true,
  prescription_files    int  not null default 0 check (prescription_files between 0 and 3),
  prescription_hashes   text[] not null default '{}',
  status                public.request_status not null default 'submitted',
  assigned_doctor_id    uuid references public.profiles (id),
  risk_flags            text[] not null default '{}' check (cardinality(risk_flags) <= 20),
  appeal_count          int  not null default 0 check (appeal_count between 0 and 1),
  appeal_reason         text check (appeal_reason is null or char_length(appeal_reason) between 10 and 800),
  info_request          text check (info_request is null or char_length(info_request) between 5 and 500),
  info_response         text check (info_response is null or char_length(info_response) between 2 and 500),
  rejection_reason      text check (rejection_reason is null or char_length(rejection_reason) between 5 and 500),
  last_actor_role       public.user_role,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  constraint hashes_match_files  check (cardinality(prescription_hashes) = prescription_files),
  constraint rx_required         check (not requires_prescription or prescription_files >= 1),
  constraint rejected_has_reason check (status <> 'rejected' or rejection_reason is not null),
  constraint needs_info_has_text check (status <> 'needs_info' or info_request is not null)
);

-- 2.7 beneficiary contact details: never visible to doctors ------------------
create table public.request_contacts (
  request_id   uuid primary key references public.requests (id) on delete cascade,
  full_name    text not null check (char_length(full_name) between 2 and 80),
  phone        text not null check (phone ~ '^\+?[0-9]{8,15}$'),
  address      text not null default '' check (char_length(address) <= 200),
  patient_name text check (patient_name is null or char_length(patient_name) <= 80),
  relation     text check (relation is null or char_length(relation) <= 40),
  updated_at   timestamptz not null default now()
);

-- 2.8 internal staff notes (append-only) -------------------------------------
create table public.request_notes (
  id          uuid primary key default gen_random_uuid(),
  request_id  uuid not null references public.requests (id) on delete cascade,
  author_id   uuid not null default auth.uid() references public.profiles (id),
  author_role public.user_role not null,
  body        text not null check (char_length(body) between 1 and 2000),
  created_at  timestamptz not null default now()
);

-- 2.9 user-visible status timeline (append-only, written by the server) ------
create table public.request_events (
  id         uuid primary key default gen_random_uuid(),
  request_id uuid not null references public.requests (id) on delete cascade,
  status     public.request_status not null,
  message    text check (message is null or char_length(message) <= 500),
  actor_id   uuid,
  actor_role public.user_role,
  created_at timestamptz not null default now()
);

-- 2.10 in-app notifications (also the outbox for FCM push via Firebase) ------
create table public.notifications (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references public.profiles (id) on delete cascade,
  type         text not null check (char_length(type) between 2 and 40),
  title        text not null check (char_length(title) between 1 and 120),
  body         text not null default '' check (char_length(body) <= 500),
  ref_type     public.ref_type,
  ref_id       uuid,
  read         boolean not null default false,
  push_sent_at timestamptz,
  created_at   timestamptz not null default now()
);

-- 2.11 FCM device tokens (Firebase Cloud Messaging) --------------------------
create table public.device_tokens (
  token      text primary key check (char_length(token) between 20 and 4096),
  user_id    uuid not null references public.profiles (id) on delete cascade,
  platform   text not null check (platform in ('android', 'ios', 'web')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 2.12 user reports ----------------------------------------------------------
create table public.reports (
  id          uuid primary key default gen_random_uuid(),
  reporter_id uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  target_type public.report_target not null,
  target_id   text not null default '' check (char_length(target_id) <= 64),
  reason      text not null check (char_length(reason) between 3 and 60),
  details     text not null default '' check (char_length(details) <= 1000),
  status      public.report_status not null default 'open',
  resolution  text check (resolution is null or char_length(resolution) <= 1000),
  resolved_by uuid references public.profiles (id),
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- 2.13 audit log (append-only, nobody can edit or delete) --------------------
create table public.audit_logs (
  id          bigint generated always as identity primary key,
  actor_id    uuid,
  actor_role  public.user_role,
  action      text not null check (char_length(action) between 2 and 60),
  target_type public.audit_target not null,
  target_id   text not null check (char_length(target_id) between 1 and 64),
  reason      text check (reason is null or char_length(reason) <= 500),
  details     jsonb,
  created_at  timestamptz not null default now()
);

-- 2.14 platform settings (single row) ----------------------------------------
create table public.platform_settings (
  id                 boolean primary key default true check (id),
  dispensing_enabled boolean not null default false,
  require_admin_mfa  boolean not null default false,
  updated_at         timestamptz not null default now(),
  updated_by         uuid
);
insert into public.platform_settings (id) values (true);

-- -----------------------------------------------------------------------------
-- 3. Indexes
-- -----------------------------------------------------------------------------
create index on public.profiles (role, account_status);
create index on public.profiles (facility_id);
create index on public.facilities (status, governorate);
create index on public.facilities (owner_id);
create index on public.donations (donor_id, created_at desc);
create index on public.donations (dropoff_facility_id, status, created_at desc);
create index on public.catalog (governorate, search_name);
create index on public.catalog (facility_id);
create index on public.catalog (search_name text_pattern_ops);
create index on public.requests (beneficiary_id, created_at desc);
create index on public.requests (facility_id, status, created_at desc);
create index on public.requests (assigned_doctor_id, status);
create index on public.requests using gin (prescription_hashes);
create index on public.request_notes (request_id, created_at);
create index on public.request_events (request_id, created_at);
create index on public.notifications (user_id, created_at desc);
create index on public.notifications (created_at) where push_sent_at is null;
create index on public.device_tokens (user_id);
create index on public.reports (reporter_id, created_at desc);
create index on public.reports (status, created_at desc);
create index on public.audit_logs (target_type, target_id, created_at desc);
create index on public.audit_logs (actor_id, created_at desc);

-- -----------------------------------------------------------------------------
-- 4. Private helper functions (used by RLS, triggers and RPCs)
--    SECURITY DEFINER + empty search_path; they bypass RLS safely and avoid
--    recursive policy evaluation.
-- -----------------------------------------------------------------------------
create function private.my_role() returns public.user_role
language sql stable security definer set search_path = '' as $$
  select p.role from public.profiles p
  where p.id = auth.uid() and p.account_status = 'active'
$$;

create function private.is_active() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles p
                 where p.id = auth.uid() and p.account_status = 'active')
$$;

create function private.has_role(r public.user_role) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce(private.my_role() = r, false)
$$;

create function private.my_facility() returns uuid
language sql stable security definer set search_path = '' as $$
  select p.facility_id from public.profiles p
  where p.id = auth.uid() and p.account_status = 'active'
$$;

create function private.dispensing_enabled() returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce((select s.dispensing_enabled from public.platform_settings s where s.id), false)
$$;

-- Admin; once require_admin_mfa is on, the session must be aal2 (MFA verified).
create function private.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select private.has_role('admin')
     and (not coalesce((select s.require_admin_mfa from public.platform_settings s where s.id), false)
          or coalesce(auth.jwt() ->> 'aal', '') = 'aal2')
$$;

create function private.phone_verified() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from auth.users u
                 where u.id = auth.uid() and coalesce(u.phone, '') <> ''
                   and u.phone_confirmed_at is not null)
$$;

create function private.my_phone() returns text
language sql stable security definer set search_path = '' as $$
  select u.phone from auth.users u where u.id = auth.uid()
$$;

create function private.try_uuid(t text) returns uuid
language plpgsql immutable set search_path = '' as $$
begin
  return t::uuid;
exception when others then
  return null;
end $$;

-- Trimmed text validated against a length range. Raises a readable error.
create function private.check_text(p text, p_min int, p_max int, p_field text, p_required boolean default true)
returns text language plpgsql immutable set search_path = '' as $$
declare v text := nullif(btrim(coalesce(p, '')), '');
begin
  if v is null then
    if p_required then
      raise exception 'الحقل "%" مطلوب', p_field using errcode = '22023';
    end if;
    return null;
  end if;
  if char_length(v) < p_min or char_length(v) > p_max then
    raise exception 'طول الحقل "%" يجب أن يكون بين % و % حرفًا', p_field, p_min, p_max using errcode = '22023';
  end if;
  return v;
end $$;

-- Expiry at least 2 whole months after the current month (Cairo time).
create function private.expiry_ok(y int, m int) returns boolean
language sql stable set search_path = '' as $$
  select y * 12 + m >= extract(year from (now() at time zone 'Africa/Cairo'))::int * 12
                     + extract(month from (now() at time zone 'Africa/Cairo'))::int + 2
$$;

create function private.approved_facility(fid uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.facilities f where f.id = fid and f.status = 'approved')
$$;

-- All files <prefix>0 .. <prefix>(n-1) were uploaded to the bucket.
create function private.files_uploaded(p_bucket text, p_prefix text, n int) returns boolean
language sql stable security definer set search_path = '' as $$
  select n = 0 or (
    select count(*) from storage.objects o
    where o.bucket_id = p_bucket
      and o.name = any (array(select p_prefix || g::text from generate_series(0, n - 1) g))
  ) = n
$$;

-- Staff access to a request ---------------------------------------------------
create function private.staff_on(p_facility uuid, p_doctor uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select private.is_admin()
      or (private.has_role('doctor') and p_doctor = auth.uid())
      or (private.my_role() in ('pharmacist', 'charity') and p_facility = private.my_facility())
$$;

create function private.can_staff_request(rid uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.requests r
                 where r.id = rid and private.staff_on(r.facility_id, r.assigned_doctor_id))
$$;

create function private.is_request_owner(rid uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.requests r where r.id = rid and r.beneficiary_id = auth.uid())
$$;

-- Contact details: owner, admin and the facility's pharmacist — NOT doctors.
create function private.can_read_contact(rid uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select 1 from public.requests r
    where r.id = rid
      and (r.beneficiary_id = auth.uid()
           or private.is_admin()
           or (private.has_role('pharmacist') and r.facility_id = private.my_facility())))
$$;

create function private.is_facility_pharmacist(fid uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select private.has_role('pharmacist') and private.my_facility() = fid
$$;

-- Storage helpers -------------------------------------------------------------
create function private.prescription_upload_ok(owner_folder text, rid uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select auth.uid() is not null
     and owner_folder = auth.uid()::text
     and rid is not null
     and (not exists (select 1 from public.requests r where r.id = rid)
          or exists (select 1 from public.requests r
                     where r.id = rid and r.beneficiary_id = auth.uid() and r.status = 'needs_info'))
$$;

create function private.can_read_prescription(owner_folder text, rid uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select owner_folder = auth.uid()::text
      or exists (select 1 from public.requests r
                 where r.id = rid and r.beneficiary_id::text = owner_folder
                   and private.staff_on(r.facility_id, r.assigned_doctor_id))
$$;

create function private.donation_upload_ok(owner_folder text, did uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select auth.uid() is not null
     and owner_folder = auth.uid()::text
     and did is not null
     and not exists (select 1 from public.donations d where d.id = did)
$$;

create function private.can_read_donation_photo(owner_folder text, did uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select owner_folder = auth.uid()::text
      or private.is_admin()
      or exists (select 1 from public.donations d
                 where d.id = did and d.donor_id::text = owner_folder
                   and private.is_facility_pharmacist(d.dropoff_facility_id))
$$;

create function private.license_upload_ok(owner_folder text) returns boolean
language sql stable security definer set search_path = '' as $$
  select auth.uid() is not null
     and owner_folder = auth.uid()::text
     and not exists (select 1 from public.professionals p where p.user_id = auth.uid() and p.verified)
$$;

-- Writers (called only from RPCs/triggers) -------------------------------------
create function private.audit(p_action text, p_target public.audit_target, p_target_id text,
                              p_reason text, p_details jsonb default null)
returns void language plpgsql security definer set search_path = '' as $$
begin
  insert into public.audit_logs (actor_id, actor_role, action, target_type, target_id, reason, details)
  values (auth.uid(),
          (select p.role from public.profiles p where p.id = auth.uid()),
          p_action, p_target, p_target_id,
          left(nullif(btrim(coalesce(p_reason, '')), ''), 500),
          p_details);
end $$;

create function private.notify(p_user uuid, p_type text, p_title text, p_body text,
                               p_ref_type public.ref_type, p_ref_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if p_user is null then return; end if;
  insert into public.notifications (user_id, type, title, body, ref_type, ref_id)
  values (p_user, p_type, left(p_title, 120), left(coalesce(p_body, ''), 500), p_ref_type, p_ref_id);
end $$;

-- Notify every active staff member of a facility (optionally one role only).
create function private.notify_facility(p_facility uuid, p_role public.user_role, p_type text,
                                        p_title text, p_body text, p_ref_type public.ref_type, p_ref_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  insert into public.notifications (user_id, type, title, body, ref_type, ref_id)
  select p.id, p_type, left(p_title, 120), left(coalesce(p_body, ''), 500), p_ref_type, p_ref_id
  from public.profiles p
  where p.facility_id = p_facility and p.account_status = 'active'
    and (p_role is null or p.role = p_role);
end $$;

create function private.notify_admins(p_type text, p_title text, p_body text,
                                      p_ref_type public.ref_type, p_ref_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
begin
  insert into public.notifications (user_id, type, title, body, ref_type, ref_id)
  select p.id, p_type, left(p_title, 120), left(coalesce(p_body, ''), 500), p_ref_type, p_ref_id
  from public.profiles p where p.role = 'admin' and p.account_status = 'active';
end $$;

create function private.add_event(p_request uuid, p_status public.request_status,
                                  p_message text, p_role public.user_role)
returns void language plpgsql security definer set search_path = '' as $$
begin
  insert into public.request_events (request_id, status, message, actor_id, actor_role)
  values (p_request, p_status, left(nullif(btrim(coalesce(p_message, '')), ''), 500), auth.uid(), p_role);
end $$;

create function private.request_status_title(s public.request_status) returns text
language sql immutable set search_path = '' as $$
  select case s
    when 'submitted'       then 'تم استلام طلبك'
    when 'under_review'    then 'طلبك قيد المراجعة'
    when 'needs_info'      then 'مطلوب معلومات إضافية لطلبك'
    when 'medical_review'  then 'طلبك قيد المراجعة الطبية'
    when 'pharmacy_review' then 'طلبك قيد مراجعة الصيدلية'
    when 'approved'        then 'تمت الموافقة على طلبك'
    when 'fulfilled'       then 'تم صرف طلبك'
    when 'rejected'        then 'تم رفض طلبك'
    when 'appealed'        then 'تم استلام تظلمك'
    when 'cancelled'       then 'تم إلغاء طلبك'
  end
$$;

create function private.donation_status_title(s public.donation_status) returns text
language sql immutable set search_path = '' as $$
  select case s
    when 'submitted'             then 'تم تسجيل تبرعك'
    when 'under_review'          then 'تبرعك قيد المراجعة'
    when 'accepted'              then 'تم قبول تبرعك، يرجى تسليمه للصيدلية'
    when 'received'              then 'استلمت الصيدلية تبرعك'
    when 'available'             then 'تبرعك متاح الآن للمحتاجين'
    when 'dispensed'             then 'تم صرف تبرعك لمستفيد'
    when 'rejected'              then 'تعذّر قبول تبرعك'
    when 'withdrawn'             then 'تم سحب تبرعك'
    when 'withdrawn_by_facility' then 'سحبت الصيدلية تبرعك من القائمة'
  end
$$;

-- Allowed request transitions per staff role (same matrix as firestore.rules).
create function private.request_role_transition(r public.user_role, f public.request_status,
                                                t public.request_status)
returns boolean language sql immutable set search_path = '' as $$
  select case r
    when 'pharmacist' then
         (f = 'submitted'       and t = 'under_review')
      or (f = 'under_review'    and t in ('needs_info', 'medical_review', 'approved', 'rejected'))
      or (f = 'pharmacy_review' and t in ('approved', 'rejected', 'needs_info'))
      or (f = 'approved'        and t = 'fulfilled')
    when 'charity' then
         (f = 'submitted'       and t = 'under_review')
      or (f = 'under_review'    and t in ('needs_info', 'medical_review'))
    when 'doctor' then
         (f = 'medical_review'  and t in ('pharmacy_review', 'needs_info', 'rejected'))
    else false
  end
$$;

create function private.donation_transition(f public.donation_status, t public.donation_status)
returns boolean language sql immutable set search_path = '' as $$
  select (f = 'submitted'    and t in ('under_review', 'rejected'))
      or (f = 'under_review' and t in ('accepted', 'rejected'))
      or (f = 'accepted'     and t in ('received', 'rejected'))
      or (f = 'received'     and t in ('available', 'rejected'))
      or (f = 'available'    and t in ('withdrawn_by_facility', 'dispensed'))
$$;

create function private.valid_hashes(h text[]) returns boolean
language sql immutable set search_path = '' as $$
  select h is not null
     and cardinality(h) <= 3
     and not exists (select 1 from unnest(h) x where x is null or x !~ '^[a-f0-9]{64}$')
     and cardinality(h) = (select count(distinct x) from unnest(h) x)
$$;

-- -----------------------------------------------------------------------------
-- 5. Triggers
-- -----------------------------------------------------------------------------
create function private.touch_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;

create trigger touch before update on public.profiles          for each row execute function private.touch_updated_at();
create trigger touch before update on public.professionals     for each row execute function private.touch_updated_at();
create trigger touch before update on public.facilities        for each row execute function private.touch_updated_at();
create trigger touch before update on public.donations         for each row execute function private.touch_updated_at();
create trigger touch before update on public.requests          for each row execute function private.touch_updated_at();
create trigger touch before update on public.request_contacts  for each row execute function private.touch_updated_at();
create trigger touch before update on public.reports           for each row execute function private.touch_updated_at();
create trigger touch before update on public.device_tokens     for each row execute function private.touch_updated_at();
create trigger touch before update on public.platform_settings for each row execute function private.touch_updated_at();

-- Append-only tables: no UPDATE / DELETE / TRUNCATE for anyone.
create function private.forbid_change() returns trigger
language plpgsql set search_path = '' as $$
begin
  raise exception 'السجل "%" غير قابل للتعديل أو الحذف', tg_table_name using errcode = '42501';
end $$;

create trigger immutable before update or delete on public.audit_logs     for each row execute function private.forbid_change();
create trigger immutable before update or delete on public.request_events for each row execute function private.forbid_change();
create trigger immutable before update or delete on public.request_notes  for each row execute function private.forbid_change();
create trigger no_truncate before truncate on public.audit_logs     for each statement execute function private.forbid_change();
create trigger no_truncate before truncate on public.request_events for each statement execute function private.forbid_change();
create trigger no_truncate before truncate on public.request_notes  for each statement execute function private.forbid_change();

-- New auth user → profile. Metadata is user-controlled, so: admin is never
-- accepted, and professional roles always start "pending".
create function private.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  v_meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  v_name text  := left(btrim(coalesce(v_meta ->> 'display_name', v_meta ->> 'full_name', '')), 80);
  v_role public.user_role;
begin
  if char_length(v_name) < 2 then v_name := 'مستخدم'; end if;
  v_role := case when v_meta ->> 'role' in ('donor', 'pharmacist', 'doctor', 'charity')
                 then (v_meta ->> 'role')::public.user_role
                 else 'beneficiary' end;
  insert into public.profiles (id, display_name, role, account_status, locale)
  values (new.id, v_name, v_role,
          case when v_role in ('pharmacist', 'doctor', 'charity') then 'pending'::public.account_status else 'active'::public.account_status end,
          case when v_meta ->> 'locale' = 'en' then 'en' else 'ar' end)
  on conflict (id) do nothing;
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function private.handle_new_user();

-- professionals: only professional accounts; never self-verified; license
-- data frozen after verification.
create function private.guard_professional() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    if auth.uid() is not null then
      new.user_id := auth.uid();
      new.verified := false;
      new.verified_at := null;
      new.verified_by := null;
    end if;
    if not exists (select 1 from public.profiles p
                   where p.id = new.user_id and p.role in ('doctor', 'pharmacist', 'charity')
                     and p.account_status in ('pending', 'active')) then
      raise exception 'هذا الحساب ليس حسابًا مهنيًا' using errcode = '42501';
    end if;
  else
    if new.user_id <> old.user_id then
      raise exception 'لا يمكن تغيير صاحب الملف' using errcode = '42501';
    end if;
    if old.verified and (new.full_name, new.license_number, new.license_files)
                        is distinct from (old.full_name, old.license_number, old.license_files) then
      raise exception 'بيانات الترخيص مقفلة بعد التوثيق' using errcode = '42501';
    end if;
  end if;
  return new;
end $$;

create trigger guard before insert or update on public.professionals
  for each row execute function private.guard_professional();

-- facilities: registered by pharmacist/charity accounts, always "pending".
create function private.guard_facility_insert() returns trigger
language plpgsql security definer set search_path = '' as $$
declare v_role public.user_role;
begin
  if auth.uid() is null then return new; end if;   -- service role / SQL editor
  select p.role into v_role from public.profiles p
  where p.id = auth.uid() and p.account_status in ('pending', 'active');
  if v_role is null or v_role not in ('pharmacist', 'charity') then
    raise exception 'تسجيل المنشآت متاح للصيادلة والجمعيات فقط' using errcode = '42501';
  end if;
  if (v_role = 'pharmacist' and new.type <> 'pharmacy') or (v_role = 'charity' and new.type <> 'charity') then
    raise exception 'نوع المنشأة لا يطابق نوع الحساب' using errcode = '22023';
  end if;
  if (select count(*) from public.facilities f where f.owner_id = auth.uid()) >= 3 then
    raise exception 'تم الوصول للحد الأقصى من المنشآت' using errcode = '54000';
  end if;
  new.owner_id := auth.uid();
  new.status := 'pending';
  new.created_at := now();
  new.updated_at := now();
  return new;
end $$;

create trigger guard before insert on public.facilities
  for each row execute function private.guard_facility_insert();

-- reports: forced fields + rate limit (10 / 24h).
create function private.guard_report_insert() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then return new; end if;
  if not private.is_active() then
    raise exception 'الحساب غير مفعّل' using errcode = '42501';
  end if;
  if (select count(*) from public.reports r
      where r.reporter_id = auth.uid() and r.created_at > now() - interval '24 hours') >= 10 then
    raise exception 'لقد تجاوزت الحد المسموح من البلاغات اليوم' using errcode = '54000';
  end if;
  new.reporter_id := auth.uid();
  new.status := 'open';
  new.resolution := null;
  new.resolved_by := null;
  new.created_at := now();
  new.updated_at := now();
  return new;
end $$;

create trigger guard before insert on public.reports
  for each row execute function private.guard_report_insert();

-- notes: author forced to the caller.
create function private.guard_note_insert() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then return new; end if;
  new.author_id := auth.uid();
  new.author_role := private.my_role();
  new.created_at := now();
  if new.author_role is null then
    raise exception 'الحساب غير مفعّل' using errcode = '42501';
  end if;
  return new;
end $$;

create trigger guard before insert on public.request_notes
  for each row execute function private.guard_note_insert();

-- catalog follows the donation status.
create function private.sync_catalog() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.status = 'available' and old.status is distinct from 'available' then
    insert into public.catalog (donation_id, medicine_name, active_ingredient, strength, dosage_form,
                                category, expiry_year, expiry_month, facility_id, facility_name,
                                governorate, search_name)
    select new.id, new.medicine_name, new.active_ingredient, new.strength, new.dosage_form,
           new.category, new.expiry_year, new.expiry_month, f.id, f.name, f.governorate, new.search_name
    from public.facilities f where f.id = new.dropoff_facility_id
    on conflict (donation_id) do nothing;
  elsif old.status = 'available' and new.status <> 'available' then
    delete from public.catalog c where c.donation_id = new.id;
  end if;
  return new;
end $$;

create trigger sync_catalog after update of status on public.donations
  for each row execute function private.sync_catalog();

-- -----------------------------------------------------------------------------
-- 6. Row Level Security
-- -----------------------------------------------------------------------------
alter table public.profiles          enable row level security;
alter table public.professionals     enable row level security;
alter table public.facilities        enable row level security;
alter table public.donations         enable row level security;
alter table public.catalog           enable row level security;
alter table public.requests          enable row level security;
alter table public.request_contacts  enable row level security;
alter table public.request_notes     enable row level security;
alter table public.request_events    enable row level security;
alter table public.notifications     enable row level security;
alter table public.device_tokens     enable row level security;
alter table public.reports           enable row level security;
alter table public.audit_logs        enable row level security;
alter table public.platform_settings enable row level security;

-- profiles
create policy profiles_select on public.profiles for select to authenticated
  using (id = (select auth.uid()) or (select private.is_admin()));
create policy profiles_update_self on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- professionals
create policy professionals_select on public.professionals for select to authenticated
  using (user_id = (select auth.uid()) or (select private.is_admin()));
create policy professionals_insert on public.professionals for insert to authenticated
  with check (user_id = (select auth.uid()));
create policy professionals_update on public.professionals for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- facilities
create policy facilities_select on public.facilities for select to authenticated
  using ((status = 'approved' and (select private.is_active()))
         or owner_id = (select auth.uid())
         or (select private.is_admin()));
create policy facilities_insert on public.facilities for insert to authenticated
  with check (owner_id = (select auth.uid()));

-- donations (writes only through RPCs)
create policy donations_select on public.donations for select to authenticated
  using (donor_id = (select auth.uid())
         or (select private.is_admin())
         or private.is_facility_pharmacist(dropoff_facility_id));

-- catalog: active users, unexpired items of approved facilities
create policy catalog_select on public.catalog for select to authenticated
  using ((select private.is_active())
         and private.approved_facility(facility_id)
         and expiry_year * 12 + expiry_month
             >= extract(year from now())::int * 12 + extract(month from now())::int);

-- requests (writes only through RPCs)
create policy requests_select on public.requests for select to authenticated
  using (beneficiary_id = (select auth.uid())
         or private.staff_on(facility_id, assigned_doctor_id));

-- contacts: never doctors
create policy contacts_select on public.request_contacts for select to authenticated
  using (private.can_read_contact(request_id));

-- notes: staff of the request only
create policy notes_select on public.request_notes for select to authenticated
  using (private.can_staff_request(request_id));
create policy notes_insert on public.request_notes for insert to authenticated
  with check (author_id = (select auth.uid()) and private.can_staff_request(request_id));

-- events: owner + staff
create policy events_select on public.request_events for select to authenticated
  using (private.is_request_owner(request_id) or private.can_staff_request(request_id));

-- notifications: recipient only
create policy notifications_select on public.notifications for select to authenticated
  using (user_id = (select auth.uid()));
create policy notifications_update on public.notifications for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy notifications_delete on public.notifications for delete to authenticated
  using (user_id = (select auth.uid()));

-- device tokens: owner only (insert via register_device_token RPC)
create policy device_tokens_select on public.device_tokens for select to authenticated
  using (user_id = (select auth.uid()));
create policy device_tokens_delete on public.device_tokens for delete to authenticated
  using (user_id = (select auth.uid()));

-- reports
create policy reports_select on public.reports for select to authenticated
  using (reporter_id = (select auth.uid()) or (select private.is_admin()));
create policy reports_insert on public.reports for insert to authenticated
  with check (reporter_id = (select auth.uid()));

-- audit logs: admins read; nobody writes directly
create policy audit_select on public.audit_logs for select to authenticated
  using ((select private.is_admin()));

-- settings: any signed-in user reads
create policy settings_select on public.platform_settings for select to authenticated
  using (true);

-- -----------------------------------------------------------------------------
-- 7. Table & column privileges (second wall behind RLS)
-- -----------------------------------------------------------------------------
revoke all on all tables    in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;

grant select on public.profiles to authenticated;
grant update (display_name, governorate, locale, notification_prefs) on public.profiles to authenticated;

grant select on public.professionals to authenticated;
grant insert (user_id, full_name, specialty, license_number, workplace, years_experience, bio, links, license_files)
  on public.professionals to authenticated;
grant update (full_name, specialty, license_number, workplace, years_experience, bio, links, license_files)
  on public.professionals to authenticated;

grant select on public.facilities to authenticated;
grant insert (name, type, governorate, address, phone, license_number) on public.facilities to authenticated;

grant select on public.donations        to authenticated;
grant select on public.catalog          to authenticated;
grant select on public.requests         to authenticated;
grant select on public.request_contacts to authenticated;
grant select on public.request_events   to authenticated;
grant select on public.platform_settings to authenticated;
grant select on public.audit_logs       to authenticated;

grant select on public.request_notes to authenticated;
grant insert (request_id, body) on public.request_notes to authenticated;

grant select, delete on public.notifications to authenticated;
grant update (read) on public.notifications to authenticated;

grant select, delete on public.device_tokens to authenticated;

grant select on public.reports to authenticated;
grant insert (target_type, target_id, reason, details) on public.reports to authenticated;

-- -----------------------------------------------------------------------------
-- 8. RPC functions (the only way to change states)
-- -----------------------------------------------------------------------------

-- 8.1 account ------------------------------------------------------------------
create function public.switch_my_role(p_role public.user_role) returns void
language plpgsql security definer set search_path = '' as $$
declare v_old public.user_role;
begin
  select p.role into v_old from public.profiles p
  where p.id = auth.uid() and p.account_status = 'active' for update;
  if v_old is null or v_old not in ('donor', 'beneficiary') or p_role not in ('donor', 'beneficiary') then
    raise exception 'يمكن التبديل بين متبرع ومستفيد فقط' using errcode = '42501';
  end if;
  update public.profiles set role = p_role where id = auth.uid();
end $$;

create function public.request_account_deletion() returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'غير مسجل' using errcode = '42501'; end if;
  update public.profiles set deletion_requested_at = now()
  where id = auth.uid() and deletion_requested_at is null;
  perform private.audit('user.deletion_requested', 'user', auth.uid()::text, null);
  perform private.notify_admins('deletion_request', 'طلب حذف حساب', auth.uid()::text, 'account', auth.uid());
end $$;

create function public.register_device_token(p_token text, p_platform text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'غير مسجل' using errcode = '42501'; end if;
  if p_token is null or char_length(p_token) not between 20 and 4096 or p_token !~ '^[A-Za-z0-9_:\-\.]+$' then
    raise exception 'رمز الجهاز غير صالح' using errcode = '22023';
  end if;
  if p_platform not in ('android', 'ios', 'web') then
    raise exception 'نوع الجهاز غير صالح' using errcode = '22023';
  end if;
  insert into public.device_tokens (token, user_id, platform)
  values (p_token, auth.uid(), p_platform)
  on conflict (token) do update set user_id = excluded.user_id, platform = excluded.platform, updated_at = now();
  -- keep at most 10 devices per user
  delete from public.device_tokens d
  where d.user_id = auth.uid()
    and d.token not in (select t.token from public.device_tokens t where t.user_id = auth.uid()
                        order by t.updated_at desc limit 10);
end $$;

create function public.mark_all_notifications_read() returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.notifications set read = true where user_id = auth.uid() and not read;
end $$;

-- 8.2 donations ------------------------------------------------------------------
-- Photos must be uploaded first to donation-photos/<uid>/<p_id>/<0..n-1>.
create function public.create_donation(
  p_id uuid, p_medicine_name text, p_active_ingredient text, p_strength text, p_dosage_form text,
  p_quantity int, p_category text, p_expiry_year int, p_expiry_month int, p_storage_note text,
  p_governorate text, p_dropoff_facility_id uuid, p_photo_count int)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_name text;
begin
  if not private.has_role('donor') then
    raise exception 'التبرع متاح لحسابات المتبرعين فقط' using errcode = '42501';
  end if;
  if not private.phone_verified() then
    raise exception 'يجب توثيق رقم الهاتف أولًا' using errcode = '42501';
  end if;
  if p_id is null or exists (select 1 from public.donations d where d.id = p_id) then
    raise exception 'معرّف التبرع غير صالح' using errcode = '22023';
  end if;
  if (select count(*) from public.donations d
      where d.donor_id = auth.uid() and d.created_at > now() - interval '24 hours') >= 10 then
    raise exception 'لقد تجاوزت الحد المسموح من التبرعات اليوم' using errcode = '54000';
  end if;
  if not private.approved_facility(p_dropoff_facility_id) then
    raise exception 'الصيدلية غير معتمدة' using errcode = '22023';
  end if;
  if not exists (select 1 from public.facilities f where f.id = p_dropoff_facility_id and f.type = 'pharmacy') then
    raise exception 'التسليم يكون لصيدلية معتمدة فقط' using errcode = '22023';
  end if;
  if p_expiry_year is null or p_expiry_month is null or p_expiry_month not between 1 and 12
     or not private.expiry_ok(p_expiry_year, p_expiry_month) then
    raise exception 'تاريخ الانتهاء يجب أن يكون بعد شهرين على الأقل' using errcode = '22023';
  end if;
  if p_quantity is null or p_quantity not between 1 and 100 then
    raise exception 'الكمية غير صالحة' using errcode = '22023';
  end if;
  if p_photo_count is null or p_photo_count not between 1 and 4 then
    raise exception 'عدد الصور يجب أن يكون من 1 إلى 4' using errcode = '22023';
  end if;
  if not private.files_uploaded('donation-photos', auth.uid()::text || '/' || p_id::text || '/', p_photo_count) then
    raise exception 'لم يتم رفع صور الدواء' using errcode = '22023';
  end if;

  v_name := private.check_text(p_medicine_name, 2, 120, 'اسم الدواء');

  insert into public.donations (id, donor_id, medicine_name, active_ingredient, strength, dosage_form,
                                quantity, category, expiry_year, expiry_month, storage_note, governorate,
                                dropoff_facility_id, photo_count, search_name)
  values (p_id, auth.uid(), v_name,
          private.check_text(p_active_ingredient, 1, 120, 'المادة الفعالة', false),
          private.check_text(p_strength, 1, 40, 'التركيز', false),
          private.check_text(p_dosage_form, 2, 40, 'الشكل الدوائي'),
          p_quantity,
          private.check_text(p_category, 1, 80, 'التصنيف', false),
          p_expiry_year, p_expiry_month,
          private.check_text(p_storage_note, 1, 300, 'ملاحظات التخزين', false),
          private.check_text(p_governorate, 2, 40, 'المحافظة'),
          p_dropoff_facility_id, p_photo_count, lower(v_name));

  perform private.notify_facility(p_dropoff_facility_id, 'pharmacist', 'donation_new',
                                  'تبرع جديد بانتظار المراجعة', v_name, 'donation', p_id);
  return p_id;
end $$;

create function public.withdraw_donation(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.donations set status = 'withdrawn'
  where id = p_id and donor_id = auth.uid() and status = 'submitted';
  if not found then
    raise exception 'لا يمكن سحب هذا التبرع' using errcode = '42501';
  end if;
end $$;

-- Pharmacist of the drop-off facility (or admin) reviews a donation.
create function public.review_donation(p_id uuid, p_to public.donation_status, p_reason text default null,
                                       p_checks jsonb default null, p_batch_number text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare d public.donations%rowtype;
begin
  select * into d from public.donations where id = p_id for update;
  if not found then raise exception 'التبرع غير موجود' using errcode = 'P0002'; end if;
  if not (private.is_admin() or private.is_facility_pharmacist(d.dropoff_facility_id)) then
    raise exception 'غير مصرح' using errcode = '42501';
  end if;
  if not private.donation_transition(d.status, p_to) then
    raise exception 'انتقال غير مسموح من % إلى %', d.status, p_to using errcode = '22023';
  end if;
  if p_to = 'dispensed' and not private.dispensing_enabled() then
    raise exception 'الصرف غير مفعّل على المنصة بعد' using errcode = '42501';
  end if;
  if p_to = 'accepted' and not (p_checks is not null and jsonb_typeof(p_checks) = 'object'
        and p_checks ->> 'expiryOk' = 'true' and p_checks ->> 'packagingOk' = 'true'
        and p_checks ->> 'storageOk' = 'true' and p_checks ->> 'notRestricted' = 'true') then
    raise exception 'يجب إكمال قائمة الفحص قبل القبول' using errcode = '22023';
  end if;
  if p_checks is not null and pg_column_size(p_checks) > 1024 then
    raise exception 'قائمة الفحص كبيرة جدًا' using errcode = '22023';
  end if;

  update public.donations set
    status           = p_to,
    reviewer_id      = auth.uid(),
    checks           = case when p_to = 'accepted' then p_checks else checks end,
    rejection_reason = case when p_to = 'rejected' then private.check_text(p_reason, 5, 500, 'سبب الرفض')
                            else rejection_reason end,
    batch_number     = coalesce(private.check_text(p_batch_number, 1, 40, 'رقم التشغيلة', false), batch_number)
  where id = p_id;

  perform private.audit('donation.' || p_to::text, 'donation', p_id::text, p_reason,
                        jsonb_build_object('from', d.status, 'to', p_to));
  perform private.notify(d.donor_id, 'donation_status', private.donation_status_title(p_to),
                         coalesce(p_reason, ''), 'donation', p_id);
end $$;

-- 8.3 requests ------------------------------------------------------------------
-- Prescriptions must be uploaded first to prescriptions/<uid>/<p_id>/<0..n-1>.
create function public.create_request(
  p_id uuid, p_medicine_name text, p_active_ingredient text, p_strength text, p_dosage_form text,
  p_quantity int, p_notes text, p_governorate text, p_facility_id uuid, p_catalog_item_id uuid,
  p_for_someone_else boolean, p_requires_prescription boolean, p_prescription_files int,
  p_prescription_hashes text[],
  p_contact_full_name text, p_contact_address text, p_patient_name text default null, p_relation text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_last  timestamptz;
  v_flags text[] := '{}';
  v_name  text;
  v_phone text;
begin
  if not private.has_role('beneficiary') then
    raise exception 'الطلب متاح لحسابات المستفيدين فقط' using errcode = '42501';
  end if;
  if not private.phone_verified() then
    raise exception 'يجب توثيق رقم الهاتف أولًا' using errcode = '42501';
  end if;
  if p_id is null or exists (select 1 from public.requests r where r.id = p_id) then
    raise exception 'معرّف الطلب غير صالح' using errcode = '22023';
  end if;

  -- rate limit: 1 request / 10 minutes, max 5 open requests
  select p.last_request_at into v_last from public.profiles p where p.id = auth.uid() for update;
  if v_last is not null and v_last > now() - interval '10 minutes' then
    raise exception 'يرجى الانتظار 10 دقائق بين الطلبات' using errcode = '54000';
  end if;
  if (select count(*) from public.requests r
      where r.beneficiary_id = auth.uid()
        and r.status not in ('fulfilled', 'rejected', 'cancelled')) >= 5 then
    raise exception 'لديك 5 طلبات مفتوحة بالفعل' using errcode = '54000';
  end if;

  if not private.approved_facility(p_facility_id) then
    raise exception 'المنشأة غير معتمدة' using errcode = '22023';
  end if;
  if p_catalog_item_id is not null
     and not exists (select 1 from public.catalog c
                     where c.donation_id = p_catalog_item_id and c.facility_id = p_facility_id) then
    raise exception 'الدواء غير متاح في هذه المنشأة' using errcode = '22023';
  end if;
  if p_quantity is null or p_quantity not between 1 and 100 then
    raise exception 'الكمية غير صالحة' using errcode = '22023';
  end if;
  if p_prescription_files is null or p_prescription_files not between 0 and 3
     or coalesce(p_requires_prescription, true) and p_prescription_files < 1 then
    raise exception 'الروشتة مطلوبة' using errcode = '22023';
  end if;
  p_prescription_hashes := coalesce(p_prescription_hashes, '{}');
  if not private.valid_hashes(p_prescription_hashes)
     or cardinality(p_prescription_hashes) <> p_prescription_files then
    raise exception 'بصمات الروشتة غير صالحة' using errcode = '22023';
  end if;
  if not private.files_uploaded('prescriptions', auth.uid()::text || '/' || p_id::text || '/', p_prescription_files) then
    raise exception 'لم يتم رفع ملفات الروشتة' using errcode = '22023';
  end if;

  -- fraud signals: same prescription used by another account / reused
  if cardinality(p_prescription_hashes) > 0 then
    if exists (select 1 from public.requests r
               where r.prescription_hashes && p_prescription_hashes and r.beneficiary_id <> auth.uid()) then
      v_flags := array_append(v_flags, 'duplicate_prescription_other_account');
    end if;
    if exists (select 1 from public.requests r
               where r.prescription_hashes && p_prescription_hashes and r.beneficiary_id = auth.uid()
                 and r.status not in ('rejected', 'cancelled')) then
      v_flags := array_append(v_flags, 'prescription_reused');
    end if;
  end if;

  v_phone := private.my_phone();
  if v_phone is not null and v_phone !~ '^\+' then v_phone := '+' || v_phone; end if;
  v_name := private.check_text(p_medicine_name, 2, 120, 'اسم الدواء');

  insert into public.requests (id, beneficiary_id, medicine_name, active_ingredient, strength, dosage_form,
                               quantity, notes, governorate, facility_id, catalog_item_id, for_someone_else,
                               requires_prescription, prescription_files, prescription_hashes, risk_flags)
  values (p_id, auth.uid(), v_name,
          private.check_text(p_active_ingredient, 1, 120, 'المادة الفعالة', false),
          private.check_text(p_strength, 1, 40, 'التركيز', false),
          private.check_text(p_dosage_form, 2, 40, 'الشكل الدوائي'),
          p_quantity,
          private.check_text(p_notes, 1, 500, 'ملاحظات', false),
          private.check_text(p_governorate, 2, 40, 'المحافظة'),
          p_facility_id, p_catalog_item_id, coalesce(p_for_someone_else, false),
          coalesce(p_requires_prescription, true), p_prescription_files, p_prescription_hashes, v_flags);

  -- contact: phone always comes from the verified auth phone, never the client
  insert into public.request_contacts (request_id, full_name, phone, address, patient_name, relation)
  values (p_id,
          private.check_text(p_contact_full_name, 2, 80, 'الاسم'),
          v_phone,
          coalesce(private.check_text(p_contact_address, 1, 200, 'العنوان', false), ''),
          private.check_text(p_patient_name, 1, 80, 'اسم المريض', false),
          private.check_text(p_relation, 1, 40, 'صلة القرابة', false));

  update public.profiles set last_request_at = now() where id = auth.uid();

  perform private.add_event(p_id, 'submitted', null, 'beneficiary');
  perform private.notify_facility(p_facility_id, null, 'request_new', 'طلب دواء جديد', v_name, 'request', p_id);
  if cardinality(v_flags) > 0 then
    perform private.notify_admins('risk_flag', 'طلب عليه مؤشر خطر', array_to_string(v_flags, ', '), 'request', p_id);
  end if;
  return p_id;
end $$;

create function public.update_request_contact(p_id uuid, p_full_name text, p_address text,
                                              p_patient_name text default null, p_relation text default null)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.requests r where r.id = p_id and r.beneficiary_id = auth.uid()
                 and r.status in ('submitted', 'needs_info')) then
    raise exception 'لا يمكن تعديل بيانات التواصل الآن' using errcode = '42501';
  end if;
  update public.request_contacts set
    full_name    = private.check_text(p_full_name, 2, 80, 'الاسم'),
    address      = coalesce(private.check_text(p_address, 1, 200, 'العنوان', false), ''),
    patient_name = private.check_text(p_patient_name, 1, 80, 'اسم المريض', false),
    relation     = private.check_text(p_relation, 1, 40, 'صلة القرابة', false)
  where request_id = p_id;
end $$;

create function public.cancel_request(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare r public.requests%rowtype;
begin
  select * into r from public.requests where id = p_id and beneficiary_id = auth.uid() for update;
  if not found or r.status not in ('submitted', 'needs_info') then
    raise exception 'لا يمكن إلغاء هذا الطلب' using errcode = '42501';
  end if;
  update public.requests set status = 'cancelled', last_actor_role = 'beneficiary' where id = p_id;
  perform private.add_event(p_id, 'cancelled', null, 'beneficiary');
end $$;

-- Answer "needs info" (optionally with new prescription files).
create function public.answer_request_info(p_id uuid, p_response text, p_prescription_files int,
                                           p_prescription_hashes text[])
returns void language plpgsql security definer set search_path = '' as $$
declare r public.requests%rowtype;
begin
  select * into r from public.requests where id = p_id and beneficiary_id = auth.uid() for update;
  if not found or r.status <> 'needs_info' then
    raise exception 'الطلب لا ينتظر معلومات' using errcode = '42501';
  end if;
  p_prescription_hashes := coalesce(p_prescription_hashes, '{}');
  if p_prescription_files is null or p_prescription_files not between 0 and 3
     or not private.valid_hashes(p_prescription_hashes)
     or cardinality(p_prescription_hashes) <> p_prescription_files
     or (r.requires_prescription and p_prescription_files < 1) then
    raise exception 'ملفات الروشتة غير صالحة' using errcode = '22023';
  end if;
  if not private.files_uploaded('prescriptions', auth.uid()::text || '/' || p_id::text || '/', p_prescription_files) then
    raise exception 'لم يتم رفع ملفات الروشتة' using errcode = '22023';
  end if;
  update public.requests set
    status = 'submitted',
    info_response = private.check_text(p_response, 2, 500, 'الرد'),
    prescription_files = p_prescription_files,
    prescription_hashes = p_prescription_hashes,
    last_actor_role = 'beneficiary'
  where id = p_id;
  perform private.add_event(p_id, 'submitted', 'تم إرسال المعلومات المطلوبة', 'beneficiary');
  perform private.notify_facility(r.facility_id, null, 'request_info_answered', 'رد المستفيد على طلب معلومات',
                                  r.medicine_name, 'request', p_id);
end $$;

-- One appeal after a rejection.
create function public.appeal_request(p_id uuid, p_reason text) returns void
language plpgsql security definer set search_path = '' as $$
declare r public.requests%rowtype;
begin
  select * into r from public.requests where id = p_id and beneficiary_id = auth.uid() for update;
  if not found or r.status <> 'rejected' or r.appeal_count <> 0 then
    raise exception 'لا يمكن التظلم على هذا الطلب' using errcode = '42501';
  end if;
  update public.requests set status = 'appealed', appeal_count = 1,
    appeal_reason = private.check_text(p_reason, 10, 800, 'سبب التظلم'), last_actor_role = 'beneficiary'
  where id = p_id;
  perform private.add_event(p_id, 'appealed', null, 'beneficiary');
  perform private.notify_admins('request_appeal', 'تظلم جديد على طلب', r.medicine_name, 'request', p_id);
end $$;

-- Staff (pharmacist / charity / assigned doctor / admin) moves a request.
create function public.staff_transition_request(
  p_id uuid, p_to public.request_status, p_reason text default null, p_info_request text default null,
  p_message text default null, p_risk_flags text[] default null)
returns void language plpgsql security definer set search_path = '' as $$
declare
  r       public.requests%rowtype;
  v_role  public.user_role := private.my_role();
  v_actor public.user_role;
begin
  select * into r from public.requests where id = p_id for update;
  if not found then raise exception 'الطلب غير موجود' using errcode = 'P0002'; end if;

  if private.is_admin() then
    v_actor := 'admin';
    if not (private.request_role_transition('pharmacist', r.status, p_to)
            or private.request_role_transition('doctor', r.status, p_to)
            or (r.status = 'appealed' and p_to in ('under_review', 'rejected'))) then
      raise exception 'انتقال غير مسموح من % إلى %', r.status, p_to using errcode = '22023';
    end if;
  elsif v_role = 'doctor' and r.assigned_doctor_id = auth.uid() then
    v_actor := 'doctor';
  elsif v_role in ('pharmacist', 'charity') and r.facility_id = private.my_facility() then
    v_actor := v_role;
  else
    raise exception 'غير مصرح' using errcode = '42501';
  end if;

  if v_actor <> 'admin' and not private.request_role_transition(v_actor, r.status, p_to) then
    raise exception 'انتقال غير مسموح من % إلى %', r.status, p_to using errcode = '22023';
  end if;
  if p_to = 'fulfilled' and not private.dispensing_enabled() then
    raise exception 'الصرف غير مفعّل على المنصة بعد' using errcode = '42501';
  end if;
  if p_risk_flags is not null and (cardinality(p_risk_flags) > 20
     or exists (select 1 from unnest(p_risk_flags) f where f is null or f !~ '^[a-z_]{2,40}$')) then
    raise exception 'مؤشرات الخطر غير صالحة' using errcode = '22023';
  end if;
  if p_message is not null and char_length(p_message) > 500 then
    raise exception 'الرسالة طويلة جدًا' using errcode = '22023';
  end if;

  update public.requests set
    status           = p_to,
    rejection_reason = case when p_to = 'rejected' then private.check_text(p_reason, 5, 500, 'سبب الرفض')
                            else rejection_reason end,
    info_request     = case when p_to = 'needs_info' then private.check_text(p_info_request, 5, 500, 'المعلومات المطلوبة')
                            else info_request end,
    risk_flags       = coalesce(p_risk_flags, risk_flags),
    last_actor_role  = v_actor
  where id = p_id;

  perform private.audit('request.' || p_to::text, 'request', p_id::text, coalesce(p_reason, p_info_request),
                        jsonb_build_object('from', r.status, 'to', p_to));
  perform private.add_event(p_id, p_to, coalesce(p_message, case when p_to = 'needs_info' then p_info_request
                                                               when p_to = 'rejected' then p_reason end), v_actor);
  perform private.notify(r.beneficiary_id, 'request_status', private.request_status_title(p_to),
                         coalesce(p_message, p_info_request, p_reason, ''), 'request', p_id);
  if p_to = 'medical_review' then
    if r.assigned_doctor_id is null then
      perform private.notify_admins('doctor_needed', 'طلب يحتاج إسناد طبيب', r.medicine_name, 'request', p_id);
    else
      perform private.notify(r.assigned_doctor_id, 'request_assigned', 'طلب بانتظار مراجعتك الطبية',
                             r.medicine_name, 'request', p_id);
    end if;
  elsif p_to = 'pharmacy_review' then
    perform private.notify_facility(r.facility_id, 'pharmacist', 'request_pharmacy_review',
                                    'طلب بانتظار مراجعة الصيدلية', r.medicine_name, 'request', p_id);
  end if;
end $$;

-- 8.4 admin ---------------------------------------------------------------------
create function private.require_admin() returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  if not private.is_admin() then
    raise exception 'هذه العملية للمدير فقط' using errcode = '42501';
  end if;
end $$;

create function public.admin_assign_request(p_id uuid, p_doctor_id uuid, p_facility_id uuid, p_reason text)
returns void language plpgsql security definer set search_path = '' as $$
declare r public.requests%rowtype;
begin
  perform private.require_admin();
  perform private.check_text(p_reason, 3, 500, 'السبب');
  select * into r from public.requests where id = p_id for update;
  if not found then raise exception 'الطلب غير موجود' using errcode = 'P0002'; end if;
  if r.status in ('fulfilled', 'cancelled') then
    raise exception 'الطلب مغلق' using errcode = '22023';
  end if;
  if p_doctor_id is not null and not exists (
       select 1 from public.profiles p join public.professionals pr on pr.user_id = p.id
       where p.id = p_doctor_id and p.role = 'doctor' and p.account_status = 'active' and pr.verified) then
    raise exception 'الطبيب غير موثّق أو غير مفعّل' using errcode = '22023';
  end if;
  if p_facility_id is not null and not private.approved_facility(p_facility_id) then
    raise exception 'المنشأة غير معتمدة' using errcode = '22023';
  end if;
  update public.requests set
    assigned_doctor_id = coalesce(p_doctor_id, assigned_doctor_id),
    facility_id        = coalesce(p_facility_id, facility_id),
    last_actor_role    = 'admin'
  where id = p_id;
  perform private.audit('request.assign', 'request', p_id::text, p_reason,
                        jsonb_build_object('doctor', p_doctor_id, 'facility', p_facility_id));
  if p_doctor_id is not null then
    perform private.notify(p_doctor_id, 'request_assigned', 'تم إسناد طلب لك', r.medicine_name, 'request', p_id);
  end if;
end $$;

create function public.admin_set_user(p_user_id uuid, p_role public.user_role, p_status public.account_status,
                                      p_facility_id uuid, p_reason text)
returns void language plpgsql security definer set search_path = '' as $$
declare u public.profiles%rowtype;
begin
  perform private.require_admin();
  perform private.check_text(p_reason, 3, 500, 'السبب');
  if p_user_id = auth.uid() then
    raise exception 'لا يمكن للمدير تعديل دوره أو حالته بنفسه' using errcode = '42501';
  end if;
  select * into u from public.profiles where id = p_user_id for update;
  if not found then raise exception 'المستخدم غير موجود' using errcode = 'P0002'; end if;

  if p_role in ('pharmacist', 'charity') and p_status = 'active' then
    if p_facility_id is null or not exists (
         select 1 from public.facilities f where f.id = p_facility_id and f.status = 'approved'
           and f.type = case when p_role = 'pharmacist' then 'pharmacy'::public.facility_type
                             else 'charity'::public.facility_type end) then
      raise exception 'يجب ربط الحساب بمنشأة معتمدة من نفس النوع' using errcode = '22023';
    end if;
  elsif p_role not in ('pharmacist', 'charity') and p_facility_id is not null then
    raise exception 'المنشأة للصيادلة والجمعيات فقط' using errcode = '22023';
  end if;
  if p_role in ('doctor', 'pharmacist') and p_status = 'active'
     and not exists (select 1 from public.professionals pr where pr.user_id = p_user_id and pr.verified) then
    raise exception 'يجب توثيق الترخيص المهني أولًا' using errcode = '22023';
  end if;

  update public.profiles set role = p_role, account_status = p_status,
    facility_id = case when p_role in ('pharmacist', 'charity') then p_facility_id else null end
  where id = p_user_id;

  perform private.audit('user.update', 'user', p_user_id::text, p_reason,
    jsonb_build_object('from', jsonb_build_object('role', u.role, 'status', u.account_status, 'facility', u.facility_id),
                       'to',   jsonb_build_object('role', p_role, 'status', p_status, 'facility', p_facility_id)));
  perform private.notify(p_user_id, 'account_status',
    case p_status when 'active' then 'تم تفعيل حسابك' when 'suspended' then 'تم إيقاف حسابك'
                  when 'rejected' then 'تم رفض طلب حسابك' else 'تم تحديث حسابك' end,
    '', 'account', p_user_id);
end $$;

create function public.admin_verify_professional(p_user_id uuid, p_verified boolean, p_reason text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.require_admin();
  perform private.check_text(p_reason, 3, 500, 'السبب');
  update public.professionals set verified = p_verified,
    verified_at = case when p_verified then now() end,
    verified_by = case when p_verified then auth.uid() end
  where user_id = p_user_id;
  if not found then raise exception 'الملف المهني غير موجود' using errcode = 'P0002'; end if;
  perform private.audit(case when p_verified then 'professional.verify' else 'professional.unverify' end,
                        'professional', p_user_id::text, p_reason);
  perform private.notify(p_user_id, 'professional_verification',
                         case when p_verified then 'تم توثيق ترخيصك المهني' else 'تم إلغاء توثيق ترخيصك' end,
                         '', 'account', p_user_id);
end $$;

create function public.admin_set_facility_status(p_id uuid, p_status public.facility_status, p_reason text)
returns void language plpgsql security definer set search_path = '' as $$
declare v_owner uuid; v_old public.facility_status;
begin
  perform private.require_admin();
  perform private.check_text(p_reason, 3, 500, 'السبب');
  select owner_id, status into v_owner, v_old from public.facilities where id = p_id for update;
  if not found then raise exception 'المنشأة غير موجودة' using errcode = 'P0002'; end if;
  update public.facilities set status = p_status where id = p_id;
  perform private.audit('facility.' || p_status::text, 'facility', p_id::text, p_reason,
                        jsonb_build_object('from', v_old, 'to', p_status));
  perform private.notify(v_owner, 'facility_status',
    case p_status when 'approved' then 'تم اعتماد منشأتك' when 'suspended' then 'تم تعليق منشأتك'
                  when 'rejected' then 'تم رفض تسجيل منشأتك' else 'تم تحديث حالة منشأتك' end,
    '', 'facility', p_id);
end $$;

create function public.admin_resolve_report(p_id uuid, p_status public.report_status, p_resolution text)
returns void language plpgsql security definer set search_path = '' as $$
declare v_reporter uuid;
begin
  perform private.require_admin();
  update public.reports set status = p_status,
    resolution  = private.check_text(p_resolution, 1, 1000, 'القرار', false),
    resolved_by = auth.uid()
  where id = p_id returning reporter_id into v_reporter;
  if not found then raise exception 'البلاغ غير موجود' using errcode = 'P0002'; end if;
  perform private.audit('report.' || p_status::text, 'report', p_id::text, p_resolution);
  if p_status in ('resolved', 'dismissed') then
    perform private.notify(v_reporter, 'report_status', 'تمت معالجة بلاغك', coalesce(p_resolution, ''), 'report', p_id);
  end if;
end $$;

create function public.admin_update_settings(p_dispensing_enabled boolean, p_require_admin_mfa boolean, p_reason text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.require_admin();
  perform private.check_text(p_reason, 3, 500, 'السبب');
  if p_require_admin_mfa and coalesce(auth.jwt() ->> 'aal', '') <> 'aal2' then
    raise exception 'فعّل التحقق الثنائي (MFA) لحسابك أولًا قبل فرضه على المديرين' using errcode = '42501';
  end if;
  update public.platform_settings set dispensing_enabled = p_dispensing_enabled,
    require_admin_mfa = p_require_admin_mfa, updated_by = auth.uid()
  where id;
  perform private.audit('settings.update', 'settings', 'platform', p_reason,
    jsonb_build_object('dispensing_enabled', p_dispensing_enabled, 'require_admin_mfa', p_require_admin_mfa));
end $$;

-- Admin dashboard stats (counts only, no personal data).
create function public.admin_stats() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.require_admin();
  return jsonb_build_object(
    'users',              (select count(*) from public.profiles),
    'pending_accounts',   (select count(*) from public.profiles where account_status = 'pending'),
    'pending_facilities', (select count(*) from public.facilities where status = 'pending'),
    'open_requests',      (select count(*) from public.requests where status not in ('fulfilled', 'rejected', 'cancelled')),
    'risk_requests',      (select count(*) from public.requests where cardinality(risk_flags) > 0
                                                               and status not in ('fulfilled', 'rejected', 'cancelled')),
    'donations_pending',  (select count(*) from public.donations where status in ('submitted', 'under_review')),
    'catalog_items',      (select count(*) from public.catalog),
    'open_reports',       (select count(*) from public.reports where status in ('open', 'investigating')),
    'deletion_requests',  (select count(*) from public.profiles where deletion_requested_at is not null));
end $$;

-- -----------------------------------------------------------------------------
-- 9. Function privileges: nothing for anon; authenticated may call the RPCs and
--    the helpers that RLS/Storage policies evaluate. Writers stay definer-only.
-- -----------------------------------------------------------------------------
revoke all on all functions in schema public  from public, anon;
revoke all on all functions in schema private from public, anon, authenticated;

grant execute on all functions in schema public to authenticated;

grant execute on function
  private.my_role(), private.is_active(), private.has_role(public.user_role), private.my_facility(),
  private.is_admin(), private.try_uuid(text), private.approved_facility(uuid),
  private.staff_on(uuid, uuid), private.can_staff_request(uuid), private.is_request_owner(uuid),
  private.can_read_contact(uuid), private.is_facility_pharmacist(uuid),
  private.prescription_upload_ok(text, uuid), private.can_read_prescription(text, uuid),
  private.donation_upload_ok(text, uuid), private.can_read_donation_photo(text, uuid),
  private.license_upload_ok(text)
to authenticated;

-- -----------------------------------------------------------------------------
-- 10. Storage: private buckets + policies
--   prescriptions/<uid>/<requestId>/<0..2>     image or PDF, < 5 MB
--   donation-photos/<uid>/<donationId>/<0..3>  image, < 5 MB
--   licenses/<uid>/<0..2>                      image or PDF, < 8 MB
-- Never public: read with signed URLs (short expiry) through the SDK.
-- -----------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('prescriptions',   'prescriptions',   false, 5242880, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf']),
  ('donation-photos', 'donation-photos', false, 5242880, array['image/jpeg', 'image/png', 'image/webp']),
  ('licenses',        'licenses',        false, 8388608, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf'])
on conflict (id) do update set public = false,
  file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

-- prescriptions
create policy rx_read on storage.objects for select to authenticated
  using (bucket_id = 'prescriptions'
         and private.can_read_prescription((storage.foldername(name))[1],
                                           private.try_uuid((storage.foldername(name))[2])));
create policy rx_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'prescriptions'
              and array_length(storage.foldername(name), 1) = 2
              and storage.filename(name) in ('0', '1', '2')
              and private.prescription_upload_ok((storage.foldername(name))[1],
                                                 private.try_uuid((storage.foldername(name))[2])));
create policy rx_update on storage.objects for update to authenticated
  using (bucket_id = 'prescriptions'
         and private.prescription_upload_ok((storage.foldername(name))[1],
                                            private.try_uuid((storage.foldername(name))[2])))
  with check (bucket_id = 'prescriptions'
              and array_length(storage.foldername(name), 1) = 2
              and storage.filename(name) in ('0', '1', '2')
              and private.prescription_upload_ok((storage.foldername(name))[1],
                                                 private.try_uuid((storage.foldername(name))[2])));

-- donation photos
create policy dp_read on storage.objects for select to authenticated
  using (bucket_id = 'donation-photos'
         and private.can_read_donation_photo((storage.foldername(name))[1],
                                             private.try_uuid((storage.foldername(name))[2])));
create policy dp_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'donation-photos'
              and array_length(storage.foldername(name), 1) = 2
              and storage.filename(name) in ('0', '1', '2', '3')
              and private.donation_upload_ok((storage.foldername(name))[1],
                                             private.try_uuid((storage.foldername(name))[2])));

-- licenses
create policy lic_read on storage.objects for select to authenticated
  using (bucket_id = 'licenses'
         and ((storage.foldername(name))[1] = (select auth.uid())::text or (select private.is_admin())));
create policy lic_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'licenses'
              and array_length(storage.foldername(name), 1) = 1
              and storage.filename(name) in ('0', '1', '2')
              and private.license_upload_ok((storage.foldername(name))[1]));
create policy lic_update on storage.objects for update to authenticated
  using (bucket_id = 'licenses' and private.license_upload_ok((storage.foldername(name))[1]))
  with check (bucket_id = 'licenses'
              and array_length(storage.foldername(name), 1) = 1
              and storage.filename(name) in ('0', '1', '2')
              and private.license_upload_ok((storage.foldername(name))[1]));
-- No DELETE policy anywhere: medical files are retained.

-- -----------------------------------------------------------------------------
-- 11. Realtime (RLS still applies to every subscriber)
-- -----------------------------------------------------------------------------
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.notifications, public.request_events;
  end if;
end $$;

commit;

-- =============================================================================
-- بعد التشغيل (يدويًا، مرة واحدة):
--
-- 1) أول مدير: سجّل حسابًا عاديًا من التطبيق، ثم من SQL Editor:
--      update public.profiles set role = 'admin', account_status = 'active'
--      where id = (select id from auth.users where email = 'admin@example.com');
--
-- 2) Authentication → Providers: فعّل Phone (OTP) لتوثيق الهاتف، و Email.
--    Authentication → MFA: فعّل TOTP لو هتفرض MFA على المديرين.
--
-- 3) إشعارات Firebase (FCM): Database → Webhooks → INSERT على
--    public.notifications → Edge Function "send-push" تقرأ device_tokens
--    بمفتاح service_role وترسل عبر FCM HTTP v1 ثم تحدّث push_sent_at.
--
-- 4) لا تضع مفتاح service_role أبدًا في التطبيق أو لوحة الأدمن؛ فقط anon key.
-- =============================================================================
