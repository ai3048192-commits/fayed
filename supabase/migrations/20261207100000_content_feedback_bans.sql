-- =============================================================================
-- FAYED — صفحات المحتوى، الشكاوى والاقتراحات، الحظر، الصورة الشخصية، المواقع
--
--  1. app_pages      : من نحن، عن التطبيق، الخصوصية، الأمان، الشروط، إخلاء المسؤولية
--                      (يقرأها أي أحد حتى قبل تسجيل الدخول، والمدير فقط يعدّلها)
--  2. help_items     : الأسئلة الشائعة (faq) + دليل التطبيق (guide)
--  3. contact_info   : بيانات "تواصل معنا" (صف واحد)
--  4. feedback       : الشكاوى والاقتراحات + رد المدير
--  5. ban_requests   : طلب حظر يرفعه الطبيب/الصيدلي على مستخدم في طلب/تبرع يخصه
--     banned_emails  : البريد المحظور بعد موافقة المدير — لا يمكن التسجيل به مرة أخرى
--  6. avatars        : صورة الملف الشخصي (bucket خاص) + profiles.avatar_version
--  7. facilities     : إحداثيات ومواعيد العمل + دالة عامة لعرض المواقع
--
-- كل التعديلات عبر دوال RPC تتحقق من الصلاحية وتكتب سجل التدقيق.
-- شغّل هذا الملف مرة واحدة بعد الملفين السابقين.
-- =============================================================================
begin;

alter type public.ref_type     add value if not exists 'feedback';
alter type public.audit_target add value if not exists 'content';
alter type public.audit_target add value if not exists 'ban';

create type public.feedback_kind      as enum ('complaint', 'suggestion');
create type public.feedback_status    as enum ('open', 'in_progress', 'closed');
create type public.ban_request_status as enum ('pending', 'approved', 'rejected');

-- -----------------------------------------------------------------------------
-- 1. Tables
-- -----------------------------------------------------------------------------
create table public.app_pages (
  slug       text primary key
             check (slug in ('about_us', 'about_app', 'privacy', 'security', 'terms', 'medical')),
  title_ar   text not null check (char_length(title_ar) between 2 and 120),
  title_en   text not null default '' check (char_length(title_en) <= 120),
  body_ar    text not null default '' check (char_length(body_ar) <= 20000),
  body_en    text not null default '' check (char_length(body_en) <= 20000),
  updated_at timestamptz not null default now(),
  updated_by uuid references public.profiles (id) on delete set null
);

create table public.help_items (
  id         uuid primary key default gen_random_uuid(),
  kind       text not null check (kind in ('faq', 'guide')),
  title_ar   text not null check (char_length(title_ar) between 2 and 200),
  body_ar    text not null check (char_length(body_ar) between 1 and 4000),
  title_en   text not null default '' check (char_length(title_en) <= 200),
  body_en    text not null default '' check (char_length(body_en) <= 4000),
  sort_order int  not null default 0 check (sort_order between 0 and 10000),
  published  boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index on public.help_items (kind, sort_order);

create table public.contact_info (
  id               boolean primary key default true check (id),
  email            text check (email is null or (char_length(email) <= 120 and email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$')),
  phone            text check (phone is null or phone ~ '^\+?[0-9 ]{6,20}$'),
  whatsapp         text check (whatsapp is null or whatsapp ~ '^\+?[0-9 ]{6,20}$'),
  address_ar       text check (address_ar is null or char_length(address_ar) <= 200),
  address_en       text check (address_en is null or char_length(address_en) <= 200),
  working_hours_ar text check (working_hours_ar is null or char_length(working_hours_ar) <= 120),
  working_hours_en text check (working_hours_en is null or char_length(working_hours_en) <= 120),
  website          text check (website is null or (char_length(website) <= 200 and website ~ '^https://')),
  facebook         text check (facebook is null or (char_length(facebook) <= 200 and facebook ~ '^https://')),
  updated_at       timestamptz not null default now(),
  updated_by       uuid references public.profiles (id) on delete set null
);
insert into public.contact_info (id) values (true);

create table public.feedback (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  kind        public.feedback_kind not null,
  subject     text not null check (char_length(subject) between 3 and 120),
  message     text not null check (char_length(message) between 10 and 2000),
  status      public.feedback_status not null default 'open',
  admin_reply text check (admin_reply is null or char_length(admin_reply) <= 2000),
  replied_by  uuid references public.profiles (id) on delete set null,
  replied_at  timestamptz,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);
create index on public.feedback (user_id, created_at desc);
create index on public.feedback (status, created_at desc);

create table public.ban_requests (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references public.profiles (id) on delete cascade,
  requested_by  uuid not null references public.profiles (id) on delete cascade,
  ref_type      public.ref_type,
  ref_id        uuid,
  reason        text not null check (char_length(reason) between 10 and 500),
  status        public.ban_request_status not null default 'pending',
  decision_note text check (decision_note is null or char_length(decision_note) <= 500),
  decided_by    uuid references public.profiles (id) on delete set null,
  decided_at    timestamptz,
  created_at    timestamptz not null default now()
);
create index on public.ban_requests (status, created_at desc);
create unique index ban_requests_one_pending on public.ban_requests (user_id, requested_by) where status = 'pending';

-- The email stays banned even after the account is deleted, so user_id is not a
-- foreign key. Emails are stored normalized (see private.normalize_email).
create table public.banned_emails (
  email        text primary key check (email = lower(email) and char_length(email) between 3 and 254),
  user_id      uuid,
  reason       text not null check (char_length(reason) between 3 and 500),
  requested_by uuid,
  banned_by    uuid,
  created_at   timestamptz not null default now()
);

alter table public.profiles add column avatar_version int not null default 0
  check (avatar_version between 0 and 1000000);

alter table public.facilities
  add column latitude      double precision check (latitude  is null or latitude  between -90  and 90),
  add column longitude     double precision check (longitude is null or longitude between -180 and 180),
  add column working_hours text check (working_hours is null or char_length(working_hours) <= 120),
  add constraint facility_coords_pair check ((latitude is null) = (longitude is null));

create trigger touch before update on public.help_items for each row execute function private.touch_updated_at();
create trigger touch before update on public.feedback   for each row execute function private.touch_updated_at();

-- -----------------------------------------------------------------------------
-- 2. Banned emails: normalization + sign-up block
-- -----------------------------------------------------------------------------
-- a.b+x@GMail.com → ab@gmail.com ; name+tag@site.com → name@site.com
create function private.normalize_email(p text) returns text
language plpgsql immutable set search_path = '' as $$
declare
  v text := lower(btrim(coalesce(p, '')));
  v_local text; v_domain text;
begin
  if position('@' in v) = 0 then return v; end if;
  v_local  := split_part(v, '@', 1);
  v_domain := split_part(v, '@', 2);
  v_local  := split_part(v_local, '+', 1);
  if v_domain in ('gmail.com', 'googlemail.com') then
    v_local := replace(v_local, '.', '');
    v_domain := 'gmail.com';
  end if;
  return v_local || '@' || v_domain;
end $$;

create function private.email_banned(p text) returns boolean
language sql stable security definer set search_path = '' as $$
  select coalesce(p, '') <> ''
     and exists (select 1 from public.banned_emails b where b.email = private.normalize_email(p))
$$;

-- Runs inside Supabase Auth's insert: the sign-up (or email change) fails.
create function private.block_banned_email() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.email is not null and private.email_banned(new.email) then
    raise exception 'هذا البريد الإلكتروني محظور من التسجيل في فايض' using errcode = '42501';
  end if;
  return new;
end $$;

create trigger block_banned_email before insert or update of email on auth.users
  for each row execute function private.block_banned_email();

-- Friendly check before sign-up (the trigger above is the real guard).
create function public.is_email_banned(p_email text) returns boolean
language sql stable security definer set search_path = '' as $$
  select private.email_banned(left(p_email, 254))
$$;

-- Ban: email blocked + account suspended + notification + audit.
create function private.apply_ban(p_user uuid, p_reason text, p_requested_by uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_email text; v_role public.user_role;
begin
  select p.role into v_role from public.profiles p where p.id = p_user;
  if v_role is null then raise exception 'المستخدم غير موجود' using errcode = 'P0002'; end if;
  if v_role = 'admin' then raise exception 'لا يمكن حظر مدير' using errcode = '42501'; end if;
  select u.email into v_email from auth.users u where u.id = p_user;
  if coalesce(v_email, '') <> '' then
    insert into public.banned_emails (email, user_id, reason, requested_by, banned_by)
    values (private.normalize_email(v_email), p_user, left(p_reason, 500), p_requested_by, auth.uid())
    on conflict (email) do nothing;
  end if;
  update public.profiles set account_status = 'suspended' where id = p_user;
  perform private.audit('user.ban', 'ban', p_user::text, p_reason,
                        jsonb_build_object('requested_by', p_requested_by));
  perform private.notify(p_user, 'account_status', 'تم حظر حسابك', left(p_reason, 500), 'account', p_user);
end $$;

-- -----------------------------------------------------------------------------
-- 3. RLS
-- -----------------------------------------------------------------------------
alter table public.app_pages     enable row level security;
alter table public.help_items    enable row level security;
alter table public.contact_info  enable row level security;
alter table public.feedback      enable row level security;
alter table public.ban_requests  enable row level security;
alter table public.banned_emails enable row level security;

-- public content: everyone, before and after sign-in
create policy pages_read on public.app_pages for select to anon, authenticated using (true);
create policy contact_read on public.contact_info for select to anon, authenticated using (true);
create policy help_read_anon on public.help_items for select to anon using (published);
create policy help_read on public.help_items for select to authenticated
  using (published or (select private.is_admin()));

-- feedback: the author and admins (writes via RPC)
create policy feedback_read on public.feedback for select to authenticated
  using (user_id = (select auth.uid()) or (select private.is_admin()));

-- ban requests: the requester sees their own; admins see all
create policy ban_requests_read on public.ban_requests for select to authenticated
  using (requested_by = (select auth.uid()) or (select private.is_admin()));

-- banned emails: admins only
create policy banned_read on public.banned_emails for select to authenticated
  using ((select private.is_admin()));

revoke all on public.app_pages, public.help_items, public.contact_info, public.feedback,
              public.ban_requests, public.banned_emails from anon, authenticated;
grant select on public.app_pages, public.help_items, public.contact_info to anon, authenticated;
grant select on public.feedback, public.ban_requests, public.banned_emails to authenticated;
grant update (avatar_version) on public.profiles to authenticated;

-- -----------------------------------------------------------------------------
-- 4. RPCs — users
-- -----------------------------------------------------------------------------
create function public.submit_feedback(p_kind public.feedback_kind, p_subject text, p_message text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  if auth.uid() is null or not exists (select 1 from public.profiles p where p.id = auth.uid()) then
    raise exception 'غير مسجل' using errcode = '42501';
  end if;
  if p_kind is null then raise exception 'اختر النوع' using errcode = '22023'; end if;
  if (select count(*) from public.feedback f
      where f.user_id = auth.uid() and f.created_at > now() - interval '24 hours') >= 5 then
    raise exception 'لقد تجاوزت الحد المسموح من الرسائل اليوم' using errcode = '54000';
  end if;
  insert into public.feedback (user_id, kind, subject, message)
  values (auth.uid(), p_kind,
          private.check_text(p_subject, 3, 120, 'العنوان'),
          private.check_text(p_message, 10, 2000, 'الرسالة'))
  returning id into v_id;
  perform private.notify_admins('feedback_new',
    case p_kind when 'complaint' then 'شكوى جديدة' else 'اقتراح جديد' end,
    left(btrim(p_subject), 120), 'feedback', v_id);
  return v_id;
end $$;

-- Doctor / pharmacist / charity asks the admin to ban the user behind a
-- request or donation they handle. The admin decides.
create function public.staff_request_ban(p_ref_type public.ref_type, p_ref_id uuid, p_reason text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_target uuid; v_facility uuid; v_id uuid;
begin
  if not (private.has_role('doctor') or private.has_role('pharmacist') or private.has_role('charity')) then
    raise exception 'طلب الحظر متاح للطبيب والصيدلي فقط' using errcode = '42501';
  end if;
  perform private.check_text(p_reason, 10, 500, 'سبب الحظر');
  if p_ref_type = 'request' then
    if not private.can_staff_request(p_ref_id) then
      raise exception 'هذا الطلب غير مسند لك' using errcode = '42501';
    end if;
    select r.beneficiary_id into v_target from public.requests r where r.id = p_ref_id;
  elsif p_ref_type = 'donation' then
    select d.donor_id, d.dropoff_facility_id into v_target, v_facility from public.donations d where d.id = p_ref_id;
    if v_target is null or not private.is_facility_pharmacist(v_facility) then
      raise exception 'هذا التبرع لا يخص منشأتك' using errcode = '42501';
    end if;
  else
    raise exception 'نوع المرجع غير صالح' using errcode = '22023';
  end if;
  if v_target is null then raise exception 'المستخدم غير موجود' using errcode = 'P0002'; end if;
  if v_target = auth.uid() then raise exception 'لا يمكنك طلب حظر نفسك' using errcode = '22023'; end if;
  if (select count(*) from public.ban_requests b
      where b.requested_by = auth.uid() and b.created_at > now() - interval '24 hours') >= 10 then
    raise exception 'لقد تجاوزت الحد المسموح من طلبات الحظر اليوم' using errcode = '54000';
  end if;
  if exists (select 1 from public.ban_requests b
             where b.user_id = v_target and b.requested_by = auth.uid() and b.status = 'pending') then
    raise exception 'لديك طلب حظر قيد المراجعة لهذا المستخدم بالفعل' using errcode = '22023';
  end if;
  insert into public.ban_requests (user_id, requested_by, ref_type, ref_id, reason)
  values (v_target, auth.uid(), p_ref_type, p_ref_id, btrim(p_reason))
  returning id into v_id;
  perform private.audit('ban.request', 'ban', v_target::text, p_reason,
                        jsonb_build_object('request', v_id, 'ref_type', p_ref_type, 'ref_id', p_ref_id));
  perform private.notify_admins('ban_request', 'طلب حظر مستخدم بانتظار قرارك', left(btrim(p_reason), 200), 'account', v_target);
  return v_id;
end $$;

-- Approved facilities with their location; open to everyone (business data only).
create function public.facility_locations(p_governorate text default null)
returns table (id uuid, name text, type public.facility_type, governorate text, address text, phone text,
               latitude double precision, longitude double precision, working_hours text)
language sql stable security definer set search_path = '' as $$
  select f.id, f.name, f.type, f.governorate, f.address, f.phone, f.latitude, f.longitude, f.working_hours
  from public.facilities f
  where f.status = 'approved'
    and (nullif(btrim(coalesce(p_governorate, '')), '') is null or f.governorate = btrim(p_governorate))
  order by f.governorate, f.name
  limit 500
$$;

-- -----------------------------------------------------------------------------
-- 5. RPCs — admin
-- -----------------------------------------------------------------------------
create function public.admin_save_page(p_slug text, p_title_ar text, p_body_ar text,
                                       p_title_en text default '', p_body_en text default '')
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.require_admin();
  insert into public.app_pages as p (slug, title_ar, body_ar, title_en, body_en, updated_at, updated_by)
  values (p_slug,
          private.check_text(p_title_ar, 2, 120, 'العنوان'),
          coalesce(private.check_text(p_body_ar, 1, 20000, 'المحتوى', false), ''),
          coalesce(private.check_text(p_title_en, 1, 120, 'Title', false), ''),
          coalesce(private.check_text(p_body_en, 1, 20000, 'Body', false), ''),
          now(), auth.uid())
  on conflict (slug) do update set
    title_ar = excluded.title_ar, body_ar = excluded.body_ar,
    title_en = excluded.title_en, body_en = excluded.body_en,
    updated_at = now(), updated_by = auth.uid();
  perform private.audit('content.page', 'content', p_slug, null);
end $$;

create function public.admin_save_help_item(p_id uuid, p_kind text, p_title_ar text, p_body_ar text,
                                            p_title_en text default '', p_body_en text default '',
                                            p_sort_order int default 0, p_published boolean default true)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_id uuid := p_id;
begin
  perform private.require_admin();
  if p_kind not in ('faq', 'guide') then raise exception 'النوع غير صالح' using errcode = '22023'; end if;
  if v_id is null then
    insert into public.help_items (kind, title_ar, body_ar, title_en, body_en, sort_order, published)
    values (p_kind,
            private.check_text(p_title_ar, 2, 200, 'العنوان'),
            private.check_text(p_body_ar, 1, 4000, 'المحتوى'),
            coalesce(private.check_text(p_title_en, 1, 200, 'Title', false), ''),
            coalesce(private.check_text(p_body_en, 1, 4000, 'Body', false), ''),
            greatest(0, least(coalesce(p_sort_order, 0), 10000)), coalesce(p_published, true))
    returning id into v_id;
  else
    update public.help_items set
      kind      = p_kind,
      title_ar  = private.check_text(p_title_ar, 2, 200, 'العنوان'),
      body_ar   = private.check_text(p_body_ar, 1, 4000, 'المحتوى'),
      title_en  = coalesce(private.check_text(p_title_en, 1, 200, 'Title', false), ''),
      body_en   = coalesce(private.check_text(p_body_en, 1, 4000, 'Body', false), ''),
      sort_order = greatest(0, least(coalesce(p_sort_order, 0), 10000)),
      published = coalesce(p_published, true)
    where id = v_id;
    if not found then raise exception 'العنصر غير موجود' using errcode = 'P0002'; end if;
  end if;
  perform private.audit('content.' || p_kind, 'content', v_id::text, null);
  return v_id;
end $$;

create function public.admin_delete_help_item(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform private.require_admin();
  delete from public.help_items where id = p_id;
  if not found then raise exception 'العنصر غير موجود' using errcode = 'P0002'; end if;
  perform private.audit('content.delete', 'content', p_id::text, null);
end $$;

create function public.admin_save_contact_info(p_email text, p_phone text, p_whatsapp text,
                                               p_address_ar text, p_address_en text,
                                               p_working_hours_ar text, p_working_hours_en text,
                                               p_website text, p_facebook text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.require_admin();
  update public.contact_info set
    email            = nullif(btrim(coalesce(p_email, '')), ''),
    phone            = nullif(btrim(coalesce(p_phone, '')), ''),
    whatsapp         = nullif(btrim(coalesce(p_whatsapp, '')), ''),
    address_ar       = nullif(btrim(coalesce(p_address_ar, '')), ''),
    address_en       = nullif(btrim(coalesce(p_address_en, '')), ''),
    working_hours_ar = nullif(btrim(coalesce(p_working_hours_ar, '')), ''),
    working_hours_en = nullif(btrim(coalesce(p_working_hours_en, '')), ''),
    website          = nullif(btrim(coalesce(p_website, '')), ''),
    facebook         = nullif(btrim(coalesce(p_facebook, '')), ''),
    updated_at       = now(),
    updated_by       = auth.uid()
  where id;
  perform private.audit('content.contact', 'content', 'contact', null);
end $$;

create function public.admin_reply_feedback(p_id uuid, p_status public.feedback_status, p_reply text)
returns void language plpgsql security definer set search_path = '' as $$
declare v_user uuid; v_reply text := private.check_text(p_reply, 2, 2000, 'الرد', false);
begin
  perform private.require_admin();
  update public.feedback set
    status      = coalesce(p_status, status),
    admin_reply = coalesce(v_reply, admin_reply),
    replied_by  = case when v_reply is not null then auth.uid() else replied_by end,
    replied_at  = case when v_reply is not null then now() else replied_at end
  where id = p_id returning user_id into v_user;
  if not found then raise exception 'الرسالة غير موجودة' using errcode = 'P0002'; end if;
  perform private.audit('feedback.' || coalesce(p_status::text, 'reply'), 'report', p_id::text, v_reply);
  if v_reply is not null then
    perform private.notify(v_user, 'feedback_reply', 'تم الرد على رسالتك', left(v_reply, 500), 'feedback', p_id);
  end if;
end $$;

create function public.admin_ban_user(p_user_id uuid, p_reason text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform private.require_admin();
  perform private.check_text(p_reason, 3, 500, 'السبب');
  if p_user_id = auth.uid() then raise exception 'لا يمكنك حظر نفسك' using errcode = '42501'; end if;
  perform private.apply_ban(p_user_id, btrim(p_reason), null);
  update public.ban_requests set status = 'approved', decided_by = auth.uid(), decided_at = now(),
    decision_note = left(btrim(p_reason), 500)
  where user_id = p_user_id and status = 'pending';
end $$;

create function public.admin_decide_ban(p_id uuid, p_approve boolean, p_note text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare b public.ban_requests%rowtype;
begin
  perform private.require_admin();
  select * into b from public.ban_requests where id = p_id for update;
  if not found then raise exception 'طلب الحظر غير موجود' using errcode = 'P0002'; end if;
  if b.status <> 'pending' then raise exception 'تم اتخاذ قرار في هذا الطلب بالفعل' using errcode = '22023'; end if;
  update public.ban_requests set
    status = case when p_approve then 'approved'::public.ban_request_status else 'rejected'::public.ban_request_status end,
    decision_note = private.check_text(p_note, 1, 500, 'الملاحظة', false),
    decided_by = auth.uid(), decided_at = now()
  where id = p_id;
  if p_approve then
    perform private.apply_ban(b.user_id, b.reason, b.requested_by);
    -- Other pending requests for the same user are settled by this decision.
    update public.ban_requests set status = 'approved', decided_by = auth.uid(), decided_at = now()
    where user_id = b.user_id and status = 'pending';
  else
    perform private.audit('ban.reject', 'ban', b.user_id::text, p_note, jsonb_build_object('request', p_id));
  end if;
  perform private.notify(b.requested_by, 'ban_request_decided',
    case when p_approve then 'تمت الموافقة على طلب الحظر' else 'تم رفض طلب الحظر' end,
    coalesce(p_note, ''), 'account', b.user_id);
end $$;

-- Lifts the ban: the email may register again and the account is restored
-- (professionals go back to "pending" for a fresh review).
create function public.admin_unban_email(p_email text, p_reason text) returns void
language plpgsql security definer set search_path = '' as $$
declare v_user uuid;
begin
  perform private.require_admin();
  perform private.check_text(p_reason, 3, 500, 'السبب');
  delete from public.banned_emails where email = private.normalize_email(p_email) returning user_id into v_user;
  if not found then raise exception 'هذا البريد غير محظور' using errcode = 'P0002'; end if;
  if v_user is not null then
    update public.profiles set account_status =
      case when role in ('pharmacist', 'doctor', 'charity') then 'pending'::public.account_status
           else 'active'::public.account_status end
    where id = v_user and account_status = 'suspended';
    perform private.notify(v_user, 'account_status', 'تم رفع الحظر عن حسابك', '', 'account', v_user);
  end if;
  perform private.audit('user.unban', 'ban', coalesce(v_user::text, 'email'), p_reason);
end $$;

-- Ban requests with the names (and email, for the admin only).
create function public.admin_ban_requests(p_status public.ban_request_status default 'pending')
returns table (id uuid, user_id uuid, user_name text, user_email text, user_role public.user_role,
               requester_id uuid, requester_name text, requester_role public.user_role,
               ref_type public.ref_type, ref_id uuid, reason text, status public.ban_request_status,
               decision_note text, created_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.require_admin();
  return query
    select b.id, b.user_id, u.display_name, au.email::text, u.role,
           b.requested_by, r.display_name, r.role,
           b.ref_type, b.ref_id, b.reason, b.status, b.decision_note, b.created_at
    from public.ban_requests b
    join public.profiles u on u.id = b.user_id
    join public.profiles r on r.id = b.requested_by
    left join auth.users au on au.id = b.user_id
    where p_status is null or b.status = p_status
    order by b.created_at desc
    limit 200;
end $$;

-- Users list for the admin (name, role, status, email) with a search box.
create function public.admin_search_users(p_query text default null)
returns table (id uuid, display_name text, email text, role public.user_role,
               account_status public.account_status, governorate text, created_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
declare q text := nullif(btrim(coalesce(p_query, '')), '');
begin
  perform private.require_admin();
  return query
    select p.id, p.display_name, au.email::text, p.role, p.account_status, p.governorate, p.created_at
    from public.profiles p left join auth.users au on au.id = p.id
    where q is null or p.display_name ilike '%' || q || '%' or au.email ilike '%' || q || '%'
    order by p.created_at desc
    limit 100;
end $$;

create function public.set_facility_location(p_id uuid, p_latitude double precision,
                                             p_longitude double precision, p_working_hours text)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not (private.is_admin() or exists (select 1 from public.facilities f
                                        where f.id = p_id and f.owner_id = auth.uid())) then
    raise exception 'غير مسموح' using errcode = '42501';
  end if;
  if (p_latitude is null) <> (p_longitude is null) then
    raise exception 'أدخل خط العرض وخط الطول معًا' using errcode = '22023';
  end if;
  update public.facilities set latitude = p_latitude, longitude = p_longitude,
    working_hours = private.check_text(p_working_hours, 2, 120, 'مواعيد العمل', false)
  where id = p_id;
  if not found then raise exception 'المنشأة غير موجودة' using errcode = 'P0002'; end if;
  perform private.audit('facility.location', 'facility', p_id::text, null,
                        jsonb_build_object('lat', p_latitude, 'lng', p_longitude));
end $$;

create or replace function public.admin_stats() returns jsonb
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
    'deletion_requests',  (select count(*) from public.profiles where deletion_requested_at is not null),
    'open_feedback',      (select count(*) from public.feedback where status <> 'closed'),
    'pending_bans',       (select count(*) from public.ban_requests where status = 'pending'),
    'banned_emails',      (select count(*) from public.banned_emails));
end $$;

-- -----------------------------------------------------------------------------
-- 6. Function privileges
-- -----------------------------------------------------------------------------
revoke all on function
  private.normalize_email(text), private.email_banned(text), private.block_banned_email(),
  private.apply_ban(uuid, text, uuid)
from public, anon, authenticated;

revoke all on function
  public.is_email_banned(text), public.facility_locations(text),
  public.submit_feedback(public.feedback_kind, text, text),
  public.staff_request_ban(public.ref_type, uuid, text),
  public.admin_save_page(text, text, text, text, text),
  public.admin_save_help_item(uuid, text, text, text, text, text, int, boolean),
  public.admin_delete_help_item(uuid),
  public.admin_save_contact_info(text, text, text, text, text, text, text, text, text),
  public.admin_reply_feedback(uuid, public.feedback_status, text),
  public.admin_ban_user(uuid, text), public.admin_decide_ban(uuid, boolean, text),
  public.admin_unban_email(text, text), public.admin_ban_requests(public.ban_request_status),
  public.admin_search_users(text),
  public.set_facility_location(uuid, double precision, double precision, text),
  public.admin_stats()
from public, anon;

grant execute on function public.is_email_banned(text), public.facility_locations(text) to anon, authenticated;
grant execute on function
  public.submit_feedback(public.feedback_kind, text, text),
  public.staff_request_ban(public.ref_type, uuid, text),
  public.admin_save_page(text, text, text, text, text),
  public.admin_save_help_item(uuid, text, text, text, text, text, int, boolean),
  public.admin_delete_help_item(uuid),
  public.admin_save_contact_info(text, text, text, text, text, text, text, text, text),
  public.admin_reply_feedback(uuid, public.feedback_status, text),
  public.admin_ban_user(uuid, text), public.admin_decide_ban(uuid, boolean, text),
  public.admin_unban_email(text, text), public.admin_ban_requests(public.ban_request_status),
  public.admin_search_users(text),
  public.set_facility_location(uuid, double precision, double precision, text),
  public.admin_stats()
to authenticated;

-- -----------------------------------------------------------------------------
-- 7. Storage: avatars/<uid>/avatar (private, image only, < 2 MB)
-- -----------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('avatars', 'avatars', false, 2097152, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set public = false,
  file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

create policy avatar_read on storage.objects for select to authenticated
  using (bucket_id = 'avatars'
         and ((storage.foldername(name))[1] = (select auth.uid())::text or (select private.is_admin())));
create policy avatar_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars'
              and array_length(storage.foldername(name), 1) = 1
              and (storage.foldername(name))[1] = (select auth.uid())::text
              and storage.filename(name) = 'avatar');
create policy avatar_update on storage.objects for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'avatars'
              and array_length(storage.foldername(name), 1) = 1
              and (storage.foldername(name))[1] = (select auth.uid())::text
              and storage.filename(name) = 'avatar');
create policy avatar_delete on storage.objects for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- -----------------------------------------------------------------------------
-- 8. Realtime
-- -----------------------------------------------------------------------------
do $$
declare t text;
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    foreach t in array array['app_pages', 'help_items', 'contact_info', 'feedback', 'ban_requests']
    loop
      if not exists (select 1 from pg_publication_tables
                     where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t) then
        execute format('alter publication supabase_realtime add table public.%I', t);
      end if;
    end loop;
  end if;
end $$;

-- -----------------------------------------------------------------------------
-- 9. Starting content (the admin edits it from the app)
-- -----------------------------------------------------------------------------
insert into public.app_pages (slug, title_ar, title_en, body_ar, body_en) values
('about_us', 'من نحن', 'About us',
 'فايض مبادرة مجتمعية مصرية هدفها تقليل هدر الأدوية، وإيصال الأدوية الفائضة السليمة إلى من يحتاجها مجانًا.

رسالتنا: ألا يُرمى دواء صالح وهناك مريض يحتاجه.

كيف نعمل: نستقبل التبرعات عبر صيدليات وجمعيات معتمدة، يفحصها صيادلة مختصون، ويراجع الأطباء الطلبات التي تحتاج مراجعة طبية، ثم يُصرف الدواء من الجهة المعتمدة فقط.

قيمنا: الأمان أولًا، الخصوصية، الشفافية، وعدم وجود أي مقابل مادي.',
 'FAYED is an Egyptian community initiative that reduces medicine waste and delivers safe surplus medicine to people who need it, free of charge.

Our mission: no usable medicine thrown away while a patient needs it.

How we work: donations are received through approved pharmacies and charities, checked by pharmacists, reviewed by doctors when needed, and dispensed only by the approved facility.

Our values: safety first, privacy, transparency, and no payment of any kind.'),
('about_app', 'عن التطبيق', 'About the app',
 'تطبيق فايض يربط المتبرعين والمستفيدين بالصيدليات والجمعيات المعتمدة.

• المتبرع: يسجّل الدواء الفائض ويسلّمه لأقرب صيدلية معتمدة.
• المستفيد: يبحث عن الدواء ويقدّم طلبًا مع الروشتة.
• الصيدلي والطبيب: يراجعان التبرعات والطلبات.
• الإدارة: تتابع كل شيء وتضمن تطبيق الضوابط.

فايض ليس صيدلية إلكترونية، ولا يبيع الأدوية، ولا يسمح بتداولها بين الأفراد.',
 'The FAYED app connects donors and beneficiaries with approved pharmacies and charities.

• Donors register surplus medicine and drop it at a nearby approved pharmacy.
• Beneficiaries search for medicine and submit a request with a prescription.
• Pharmacists and doctors review donations and requests.
• Admins oversee everything and enforce the rules.

FAYED is not an online pharmacy, does not sell medicine, and does not allow person-to-person exchange.'),
('privacy', 'سياسة الخصوصية', 'Privacy policy',
 'نجمع الحد الأدنى من البيانات اللازمة لتشغيل الخدمة: الاسم، البريد الإلكتروني، رقم الهاتف المؤكد، المحافظة، الصورة الشخصية (اختيارية)، بيانات الأدوية، والروشتات عند الحاجة.

الروشتات والمستندات الطبية تُخزن بشكل خاص ولا يصل إليها إلا المختصون المكلّفون بطلبك والإدارة عند الحاجة. الطبيب المراجع لا يرى بيانات التواصل الخاصة بك.

لا نبيع بياناتك ولا نشاركها مع أي جهة تسويقية.

كل وصول أو إجراء حساس يُسجل في سجل تدقيق.

يمكنك طلب حذف حسابك وبياناتك من صفحة «حسابي»، ويتم التنفيذ خلال 30 يومًا، مع الاحتفاظ بما يلزم قانونًا من سجلات.',
 'We collect only what the service needs: name, email, verified phone, governorate, an optional profile photo, medicine details, and prescriptions when required.

Prescriptions and medical documents are stored privately and are visible only to the staff assigned to your request and to admins when needed. Reviewing doctors never see your contact details.

We never sell or share your data for marketing.

Every sensitive access or action is recorded in an audit log.

You can request deletion of your account and data from "My account"; it is completed within 30 days, keeping only records required by law.'),
('security', 'الأمان', 'Security',
 '• كل البيانات مشفّرة أثناء النقل (HTTPS).
• صلاحيات صارمة على مستوى قاعدة البيانات: كل مستخدم يرى بياناته فقط.
• الملفات الطبية في مخازن خاصة وتُفتح بروابط مؤقتة.
• رقم الهاتف يُؤكَّد برمز تحقق.
• الحسابات المهنية (الأطباء والصيادلة) تُراجع تراخيصها قبل التفعيل.
• أي إساءة استخدام تؤدي لإيقاف الحساب وحظر البريد الإلكتروني من التسجيل مرة أخرى.

نصائح لك: لا تشارك كلمة المرور، واستخدم كلمة مرور قوية، وسجّل الخروج من الأجهزة المشتركة.',
 '• All data is encrypted in transit (HTTPS).
• Strict database-level permissions: every user sees only their own data.
• Medical files live in private storage and open through short-lived links.
• Phone numbers are confirmed with a one-time code.
• Professional accounts (doctors, pharmacists) have their licenses reviewed before activation.
• Abuse leads to suspension and a ban on registering again with the same email.

Tips: never share your password, use a strong one, and sign out on shared devices.'),
('terms', 'الشروط والأحكام', 'Terms of use',
 '1. فايض منصة خيرية تنظيمية ولا تبيع الأدوية.
2. يُمنع عرض أو طلب أي مقابل مادي.
3. يتم استلام الأدوية وفحصها وصرفها عبر جهات مرخّصة فقط.
4. للمنصة والجهات المعتمدة رفض أي دواء أو طلب لا يطابق الضوابط.
5. يُحظر تقديم بيانات أو مستندات غير صحيحة، وقد يؤدي ذلك لإيقاف الحساب وحظر البريد الإلكتروني.
6. يحق للمستخدم الاعتراض مرة واحدة على قرار رفض الطلب.',
 '1. FAYED is a charitable coordination platform and does not sell medicine.
2. Offering or asking for any payment is forbidden.
3. Medicine is received, checked and dispensed only by licensed facilities.
4. The platform and approved facilities may refuse any medicine or request that breaks the rules.
5. Submitting false data or documents is forbidden and may lead to suspension and an email ban.
6. A user may appeal a rejected request once.'),
('medical', 'إخلاء المسؤولية الطبية', 'Medical disclaimer',
 'المعلومات في التطبيق ليست نصيحة طبية. لا تستخدم أي دواء دون استشارة طبيب. المراجعة الطبية في فايض تقتصر على التحقق من ملاءمة الطلب، ولا تشمل التشخيص أو إصدار وصفات.',
 'Information in the app is not medical advice. Do not use any medicine without consulting a doctor. Medical review in FAYED only checks that a request is appropriate; it does not diagnose or prescribe.')
on conflict (slug) do nothing;

insert into public.help_items (kind, sort_order, title_ar, body_ar, title_en, body_en) values
('faq', 10, 'هل فايض يبيع الأدوية؟', 'لا. فايض مبادرة خيرية لا تبيع الأدوية ولا تسمح بأي مقابل مادي.',
 'Does FAYED sell medicine?', 'No. FAYED is a charity initiative and never allows payment.'),
('faq', 20, 'كيف أتبرع بدواء؟', 'من الصفحة الرئيسية اختر «تبرّع بدواء»، أدخل بيانات الدواء وصوره، واختر الصيدلية المعتمدة التي ستسلّمه لها.',
 'How do I donate medicine?', 'From Home choose "Donate", enter the medicine details and photos, then pick the approved pharmacy you will drop it at.'),
('faq', 30, 'ما الأدوية التي لا يمكن التبرع بها؟', 'الأدوية منتهية الصلاحية أو التي تنتهي خلال أقل من شهرين، والعبوات المفتوحة أو التالفة، والأدوية التي تحتاج تبريدًا، والأدوية المخدرة أو الخاضعة للرقابة.',
 'What medicine can''t be donated?', 'Expired medicine or medicine expiring within two months, opened or damaged packs, refrigerated medicine, and controlled substances.'),
('faq', 40, 'كيف أطلب دواء؟', 'ابحث عن الدواء، ثم اضغط «اطلب»، وارفع صورة الروشتة. سيراجع الصيدلي والطبيب طلبك وتصلك إشعارات بكل تحديث.',
 'How do I request medicine?', 'Search for the medicine, tap "Request" and upload your prescription. A pharmacist and a doctor review it and you are notified at every step.'),
('faq', 50, 'لماذا يجب تأكيد رقم الهاتف؟', 'لحماية المنصة من الحسابات الوهمية، ولتتمكن الصيدلية من التواصل معك عند تجهيز الدواء.',
 'Why must I verify my phone?', 'To protect the platform from fake accounts and so the pharmacy can reach you when your medicine is ready.'),
('faq', 60, 'هل بياناتي الطبية آمنة؟', 'نعم. الروشتات تُخزن بشكل خاص ولا يراها إلا المختصون المكلّفون بطلبك. اقرأ صفحة «الخصوصية والأمان» للتفاصيل.',
 'Is my medical data safe?', 'Yes. Prescriptions are stored privately and seen only by the staff assigned to your request. See "Privacy & security".'),
('faq', 70, 'لماذا تم إيقاف حسابي؟', 'يتم إيقاف الحساب عند مخالفة الشروط، مثل تقديم روشتات غير صحيحة. يمكنك إرسال شكوى من صفحة «الشكاوى والاقتراحات».',
 'Why was my account suspended?', 'Accounts are suspended for breaking the terms, for example submitting false prescriptions. You can send a complaint from "Complaints & suggestions".'),
('guide', 10, 'أنشئ حسابك', 'سجّل ببريدك الإلكتروني وكلمة مرور، ثم اختر نوع حسابك: متبرع أو مستفيد أو صيدلي أو طبيب أو جمعية.',
 'Create your account', 'Sign up with your email and a password, then choose your account type: donor, beneficiary, pharmacist, doctor or charity.'),
('guide', 20, 'أكّد رقم هاتفك', 'من «حسابي» اضغط «تأكيد رقم الهاتف» وأدخل الرمز الذي يصلك في رسالة.',
 'Verify your phone', 'In "My account" tap "Verify phone" and enter the code you receive by SMS.'),
('guide', 30, 'تبرّع بدواء', 'اضغط «تبرّع»، أدخل اسم الدواء وتاريخ الصلاحية والكمية، صوّر العبوة، واختر الصيدلية. سلّم الدواء للصيدلية وتابع حالته من «تبرعاتي».',
 'Donate medicine', 'Tap "Donate", enter the name, expiry and quantity, photograph the pack and choose a pharmacy. Drop it off and follow its status in "My donations".'),
('guide', 40, 'اطلب دواء', 'ابحث عن الدواء، اضغط «اطلب»، ارفع الروشتة، وتابع حالة الطلب. عند الموافقة تذهب للصيدلية لاستلامه.',
 'Request medicine', 'Search, tap "Request", upload the prescription and follow the status. Once approved, collect it from the pharmacy.'),
('guide', 50, 'تابع الإشعارات', 'تصلك الإشعارات بصوت عند كل تحديث. يمكنك التحكم في أنواعها وفي الصوت من «الإعدادات».',
 'Follow notifications', 'You get a notification with sound at every update. Control the types and the sound in "Settings".'),
('guide', 60, 'تعديل بياناتك', 'من «حسابي» اضغط أيقونة التعديل لتغيير اسمك أو صورتك الشخصية.',
 'Edit your profile', 'In "My account" tap the edit icon to change your name or profile photo.'),
('guide', 70, 'تواصل معنا', 'لأي مشكلة أو اقتراح استخدم «الشكاوى والاقتراحات» أو «تواصل معنا» وسنرد عليك داخل التطبيق.',
 'Contact us', 'For any problem or idea use "Complaints & suggestions" or "Contact us" and we will reply in the app.');

commit;
