-- =============================================================================
-- FAYED — المشاركة والأثر والتقارير
--
--  للمتبرع:
--    my_impact()                 صفحة «أثرك»: العلب، المرضى المستفيدون، القيمة التقريبية، الشارات
--    expiry_reminders            «تذكير بتاريخ الصلاحية»: أدوية في البيت ينبَّه قبل انتهائها ليتبرع بها بدري
--    campaigns                   حملات التبرع (هدف + شريط تقدّم)، يربط المتبرع تبرعه بحملة
--  للمستفيد:
--    medicine_waitlist           «قائمة انتظار دوا»: إشعار فوري أول ما الدوا يبقى متاح
--    request_handovers           إيصال تسليم بـ QR: الصيدلي يمسح الكود فيُغلق الطلب «تم التسليم»
--  للجميع:
--    invite_code / invited_by    رابط/كود دعوة الأصحاب
--  للمدير وطاقم المنشأة:
--    expiring_stock()            أدوية في المخزن قرّبت صلاحيتها تخلص ولم تُسلَّم
--    admin_report()              تقارير شهرية وحسب المحافظة (تُصدَّر Excel / PDF من لوحة التحكم)
--    admin_demand_heatmap()      أكثر الأدوية طلبًا في كل محافظة
--  app_config: dark_mode_enabled, large_text_enabled (المدير يقرر إتاحتهما)، avg_box_value_egp
--
--  دوال تُشغَّل دوريًا (pg_cron أو Edge Function بمفتاح الخدمة) — اختيارية:
--    cron_expiry_reminders(), cron_expiring_stock_alerts()
--  شغّل هذا الملف مرة واحدة بعد الملفات السابقة.
-- =============================================================================
alter type public.audit_target add value if not exists 'campaign';
alter type public.ref_type     add value if not exists 'campaign';

begin;

-- -----------------------------------------------------------------------------
-- 1. app_config: admin toggles + value used by the impact page
-- -----------------------------------------------------------------------------
alter table public.app_config
  add column dark_mode_enabled  boolean not null default true,
  add column large_text_enabled boolean not null default true,
  add column avg_box_value_egp  int     not null default 120 check (avg_box_value_egp between 0 and 100000);

create or replace function public.admin_save_app_config(p jsonb)
returns void language plpgsql security definer set search_path = '' as $$
declare
  -- every text column the admin may set ('' clears it)
  v_text text[] := array['tagline_ar', 'tagline_en', 'android_url', 'ios_url', 'instagram', 'twitter', 'tiktok',
    'youtube', 'linkedin', 'telegram', 'hotline', 'share_message_ar', 'share_message_en', 'latest_version',
    'min_version', 'update_message_ar', 'update_message_en', 'maintenance_message_ar', 'maintenance_message_en',
    'announcement_ar', 'announcement_en', 'announcement_url'];
  v_bool text[] := array['force_update', 'maintenance_mode', 'registration_enabled', 'donations_enabled',
    'requests_enabled', 'announcement_enabled', 'dark_mode_enabled', 'large_text_enabled'];
  k text;
begin
  perform private.require_admin();
  if p is null or jsonb_typeof(p) <> 'object' then
    raise exception 'بيانات غير صالحة' using errcode = '22023';
  end if;
  update public.app_config set
    app_name_ar      = coalesce(private.check_text(p ->> 'app_name_ar', 2, 40, 'اسم التطبيق (عربي)', false), app_name_ar),
    app_name_en      = coalesce(private.check_text(p ->> 'app_name_en', 2, 40, 'اسم التطبيق (إنجليزي)', false), app_name_en),
    primary_color    = coalesce(nullif(btrim(p ->> 'primary_color'), ''), primary_color),
    accent_color     = coalesce(nullif(btrim(p ->> 'accent_color'), ''), accent_color),
    default_language = coalesce(nullif(btrim(p ->> 'default_language'), ''), default_language),
    announcement_tone = coalesce(nullif(btrim(p ->> 'announcement_tone'), ''), announcement_tone),
    avg_box_value_egp = case when jsonb_typeof(p -> 'avg_box_value_egp') = 'number'
                             then (p ->> 'avg_box_value_egp')::numeric::int else avg_box_value_egp end,
    updated_at = now(), updated_by = auth.uid()
  where id;

  foreach k in array v_text loop
    if p ? k then
      execute format('update public.app_config set %I = $1 where id', k)
        using nullif(btrim(coalesce(p ->> k, '')), '');
    end if;
  end loop;
  foreach k in array v_bool loop
    if p ? k and jsonb_typeof(p -> k) = 'boolean' then
      execute format('update public.app_config set %I = $1 where id', k) using (p -> k)::boolean;
    end if;
  end loop;

  perform private.audit('settings.app', 'settings', 'app_config', null,
    (select jsonb_strip_nulls(to_jsonb(c) - 'updated_at' - 'updated_by') from public.app_config c where c.id));
end $$;

-- -----------------------------------------------------------------------------
-- 2. Tables
-- -----------------------------------------------------------------------------
create type public.campaign_status as enum ('pending', 'active', 'ended', 'rejected');

create table public.campaigns (
  id               uuid primary key default gen_random_uuid(),
  title            text not null check (char_length(title) between 3 and 120),
  description      text not null default '' check (char_length(description) <= 1000),
  keywords         text[] not null default '{}' check (cardinality(keywords) <= 20),
  target_boxes     int  not null check (target_boxes between 1 and 100000),
  governorate      text check (governorate is null or char_length(governorate) between 2 and 40),
  facility_id      uuid references public.facilities (id) on delete set null,
  starts_on        date not null default current_date,
  ends_on          date not null,
  status           public.campaign_status not null default 'pending',
  rejection_reason text check (rejection_reason is null or char_length(rejection_reason) between 3 and 500),
  created_by       uuid references public.profiles (id) on delete set null,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  constraint campaign_dates check (ends_on >= starts_on and ends_on <= starts_on + 366)
);
create index on public.campaigns (status, ends_on);
create trigger touch before update on public.campaigns for each row execute function private.touch_updated_at();

alter table public.donations
  add column campaign_id       uuid references public.campaigns (id) on delete set null,
  add column expiry_alerted_at timestamptz;
create index on public.donations (campaign_id) where campaign_id is not null;
create index on public.donations (status, expiry_year, expiry_month);

create table public.medicine_waitlist (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  medicine_name    text not null check (char_length(medicine_name) between 2 and 120),
  search_name      text not null check (char_length(search_name) between 2 and 120),
  governorate      text check (governorate is null or char_length(governorate) between 2 and 40),
  active           boolean not null default true,
  notified_count   int not null default 0,
  last_notified_at timestamptz,
  created_at       timestamptz not null default now(),
  unique (user_id, search_name)
);
create index on public.medicine_waitlist (search_name) where active;

create table public.request_handovers (
  request_id   uuid primary key references public.requests (id) on delete cascade,
  code         text not null unique check (code ~ '^[A-F0-9]{12}$'),
  created_at   timestamptz not null default now(),
  confirmed_at timestamptz,
  confirmed_by uuid references public.profiles (id) on delete set null
);

create table public.handover_failures (
  id         bigint generated always as identity primary key,
  user_id    uuid not null,
  created_at timestamptz not null default now()
);
create index on public.handover_failures (user_id, created_at);

create table public.expiry_reminders (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  medicine_name text not null check (char_length(medicine_name) between 2 and 120),
  quantity      int  not null default 1 check (quantity between 1 and 100),
  expiry_year   int  not null check (expiry_year between 2024 and 2100),
  expiry_month  int  not null check (expiry_month between 1 and 12),
  remind_months int  not null default 4 check (remind_months between 1 and 12),
  reminded_at   timestamptz,
  created_at    timestamptz not null default now()
);
create index on public.expiry_reminders (user_id);

alter table public.profiles
  add column invite_code text unique check (invite_code is null or invite_code ~ '^[A-Z0-9]{8}$'),
  add column invited_by  uuid references public.profiles (id) on delete set null;

-- -----------------------------------------------------------------------------
-- 3. RLS & privileges
-- -----------------------------------------------------------------------------
alter table public.campaigns          enable row level security;
alter table public.medicine_waitlist  enable row level security;
alter table public.request_handovers  enable row level security;
alter table public.handover_failures  enable row level security;
alter table public.expiry_reminders   enable row level security;

create policy campaigns_read on public.campaigns for select to authenticated
  using (status = 'active' or created_by = (select auth.uid()) or (select private.is_admin()));
create policy waitlist_read on public.medicine_waitlist for select to authenticated
  using (user_id = (select auth.uid()) or (select private.is_admin()));
-- The code is the beneficiary's proof of handover: staff never see it.
create policy handovers_read on public.request_handovers for select to authenticated
  using ((select private.is_request_owner(request_id)) or (select private.is_admin()));
create policy reminders_read on public.expiry_reminders for select to authenticated
  using (user_id = (select auth.uid()));

revoke all on public.campaigns, public.medicine_waitlist, public.request_handovers,
              public.handover_failures, public.expiry_reminders from anon, authenticated;
grant select on public.campaigns, public.medicine_waitlist, public.request_handovers,
                public.expiry_reminders to authenticated;

-- -----------------------------------------------------------------------------
-- 4. Impact & invites
-- -----------------------------------------------------------------------------
create function public.my_impact() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_uid       uuid := auth.uid();
  v_total     int;
  v_boxes     int;
  v_dispensed int;
  v_patients  int;
  v_invites   int;
  v_campaigns int;
  v_value     int := coalesce((select c.avg_box_value_egp from public.app_config c where c.id), 0);
  v_first     timestamptz;
begin
  if v_uid is null then raise exception 'غير مصرح' using errcode = '42501'; end if;

  select count(*) filter (where d.status not in ('withdrawn')),
         coalesce(sum(d.quantity) filter (where d.status in ('accepted', 'received', 'available', 'dispensed')), 0),
         coalesce(sum(d.quantity) filter (where d.status = 'dispensed'), 0),
         count(distinct d.campaign_id) filter (where d.status in ('accepted', 'received', 'available', 'dispensed')),
         min(d.created_at)
    into v_total, v_boxes, v_dispensed, v_campaigns, v_first
  from public.donations d where d.donor_id = v_uid;

  select count(distinct coalesce(r.beneficiary_id::text, 'd:' || d.id::text)) into v_patients
  from public.donations d
  left join public.requests r on r.catalog_item_id = d.id and r.status = 'fulfilled'
  where d.donor_id = v_uid and (d.status = 'dispensed' or r.id is not null);

  select count(*) into v_invites from public.profiles p where p.invited_by = v_uid;

  return jsonb_build_object(
    'donations',       v_total,
    'boxes',           v_boxes,
    'boxes_dispensed', v_dispensed,
    'patients',        v_patients,
    'value_egp',       v_boxes * v_value,
    'box_value_egp',   v_value,
    'invites',         v_invites,
    'campaigns',       v_campaigns,
    'first_donation',  v_first,
    'badges', jsonb_build_array(
      jsonb_build_object('code', 'first_box',     'progress', least(v_boxes, 1),     'goal', 1),
      jsonb_build_object('code', 'five_boxes',    'progress', least(v_boxes, 5),     'goal', 5),
      jsonb_build_object('code', 'twenty_boxes',  'progress', least(v_boxes, 20),    'goal', 20),
      jsonb_build_object('code', 'fifty_boxes',   'progress', least(v_boxes, 50),    'goal', 50),
      jsonb_build_object('code', 'first_patient', 'progress', least(v_patients, 1),  'goal', 1),
      jsonb_build_object('code', 'ten_patients',  'progress', least(v_patients, 10), 'goal', 10),
      jsonb_build_object('code', 'campaigner',    'progress', least(v_campaigns, 1), 'goal', 1),
      jsonb_build_object('code', 'ambassador',    'progress', least(v_invites, 3),   'goal', 3)));
end $$;

-- My invite code (created on first use).
create function public.my_invite_code() returns text
language plpgsql security definer set search_path = '' as $$
declare v text;
begin
  if not private.is_active() then raise exception 'غير مصرح' using errcode = '42501'; end if;
  select p.invite_code into v from public.profiles p where p.id = auth.uid();
  while v is null loop
    v := upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 8));
    begin
      update public.profiles set invite_code = v where id = auth.uid() and invite_code is null;
    exception when unique_violation then v := null;
    end;
  end loop;
  return v;
end $$;

-- A new account (first 30 days) records who invited it — once.
create function public.redeem_invite(p_code text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  me       public.profiles%rowtype;
  v_owner  uuid;
begin
  select * into me from public.profiles where id = auth.uid() for update;
  if not found or me.account_status <> 'active' then raise exception 'غير مصرح' using errcode = '42501'; end if;
  if me.invited_by is not null then raise exception 'تم تسجيل كود دعوة من قبل' using errcode = '22023'; end if;
  if me.created_at < now() - interval '30 days' then
    raise exception 'كود الدعوة متاح للحسابات الجديدة فقط' using errcode = '22023';
  end if;
  select p.id into v_owner from public.profiles p where p.invite_code = upper(btrim(coalesce(p_code, '')));
  if v_owner is null or v_owner = me.id then raise exception 'كود الدعوة غير صحيح' using errcode = '22023'; end if;
  update public.profiles set invited_by = v_owner where id = me.id;
  perform private.notify(v_owner, 'invite_joined', 'صاحبك انضم لفايض بدعوتك 🎉',
                         me.display_name || ' بقى معانا. شكرًا إنك نشرت الخير.', null, null);
end $$;

-- -----------------------------------------------------------------------------
-- 5. Medicine waitlist
-- -----------------------------------------------------------------------------
create function public.join_waitlist(p_medicine_name text, p_governorate text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_name text := private.check_text(p_medicine_name, 2, 120, 'اسم الدواء');
  v_gov  text := private.check_text(p_governorate, 2, 40, 'المحافظة', false);
  v_id   uuid;
begin
  if not private.is_active() then raise exception 'غير مصرح' using errcode = '42501'; end if;
  if (select count(*) from public.medicine_waitlist w where w.user_id = auth.uid() and w.active) >= 20 then
    raise exception 'وصلت للحد الأقصى (20 دواء) في قائمة الانتظار' using errcode = '54000';
  end if;
  insert into public.medicine_waitlist (user_id, medicine_name, search_name, governorate)
  values (auth.uid(), v_name, lower(v_name), v_gov)
  on conflict (user_id, search_name) do update
    set active = true, governorate = excluded.governorate, medicine_name = excluded.medicine_name
  returning id into v_id;
  return v_id;
end $$;

create function public.leave_waitlist(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  update public.medicine_waitlist set active = false where id = p_id and user_id = auth.uid();
  if not found then raise exception 'غير موجود' using errcode = 'P0002'; end if;
end $$;

-- When a medicine becomes available, everyone waiting for it hears at once.
create function private.notify_waitlist() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  with hit as (
    update public.medicine_waitlist w
       set notified_count = w.notified_count + 1, last_notified_at = now()
     where w.active
       and (w.governorate is null or w.governorate = new.governorate)
       and (w.last_notified_at is null or w.last_notified_at < now() - interval '6 hours')
       and (position(w.search_name in new.search_name) > 0
            or (char_length(new.search_name) >= 3 and position(new.search_name in w.search_name) > 0)
            or (new.active_ingredient is not null and char_length(w.search_name) >= 3
                and position(w.search_name in lower(new.active_ingredient)) > 0))
    returning w.user_id
  )
  insert into public.notifications (user_id, type, title, body, ref_type, ref_id)
  select distinct h.user_id, 'availability_waitlist', 'الدوا اللي مستنيه بقى متاح',
         left(new.medicine_name || ' — ' || new.facility_name || ' (' || new.governorate || ')', 500),
         null::public.ref_type, new.donation_id
  from hit h;
  return new;
end $$;

create trigger notify_waitlist after insert on public.catalog
  for each row execute function private.notify_waitlist();

-- -----------------------------------------------------------------------------
-- 6. QR handover receipt
-- -----------------------------------------------------------------------------
create function private.new_handover_code() returns text
language sql volatile set search_path = '' as $$
  select upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 12))
$$;

-- Each approved request gets a receipt code (shown as QR to the beneficiary only).
create function private.issue_handover() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.status = 'approved' and old.status is distinct from 'approved' then
    insert into public.request_handovers (request_id, code)
    values (new.id, private.new_handover_code())
    on conflict (request_id) do nothing;
  end if;
  return new;
end $$;
create trigger issue_handover after update of status on public.requests
  for each row execute function private.issue_handover();

-- A request becomes "fulfilled" only by scanning the receipt (admins may override, audited).
create function private.guard_fulfilment() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.status = 'fulfilled' and old.status is distinct from 'fulfilled'
     and coalesce(current_setting('fayed.handover', true), '') <> 'on'
     and not private.is_admin() then
    raise exception 'التسليم يتم فقط بمسح إيصال QR الخاص بالمستفيد' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger guard_fulfilment before update of status on public.requests
  for each row execute function private.guard_fulfilment();

insert into public.request_handovers (request_id, code)
select r.id, private.new_handover_code() from public.requests r where r.status = 'approved'
on conflict do nothing;

-- Pharmacist of the request's facility scans the QR (or types the code).
-- Returns {ok, request_id, medicine_name} or {ok:false, error}; failures are rate-limited.
create function public.confirm_handover(p_code text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_code text := upper(regexp_replace(coalesce(p_code, ''), '^.*:', ''));
  h      public.request_handovers%rowtype;
  r      public.requests%rowtype;
  v_don  uuid;
begin
  if not (private.has_role('pharmacist') and private.my_facility() is not null) then
    raise exception 'التسليم متاح لصيدلي المنشأة فقط' using errcode = '42501';
  end if;
  if (select count(*) from public.handover_failures f
      where f.user_id = auth.uid() and f.created_at > now() - interval '15 minutes') >= 8 then
    raise exception 'محاولات كثيرة غير صحيحة، حاول بعد ربع ساعة' using errcode = '54000';
  end if;

  select * into h from public.request_handovers where code = v_code for update;
  if found then select * into r from public.requests where id = h.request_id for update; end if;
  if not found or r.facility_id is distinct from private.my_facility() then
    insert into public.handover_failures (user_id) values (auth.uid());
    return jsonb_build_object('ok', false, 'error', 'الكود غير صحيح أو الطلب ليس في صيدليتك');
  end if;
  if h.confirmed_at is not null or r.status = 'fulfilled' then
    return jsonb_build_object('ok', false, 'error', 'تم تسليم هذا الطلب من قبل', 'request_id', r.id);
  end if;
  if r.status <> 'approved' then
    return jsonb_build_object('ok', false, 'error', 'الطلب غير جاهز للتسليم', 'request_id', r.id);
  end if;
  if not private.dispensing_enabled() then
    raise exception 'الصرف غير مفعّل على المنصة بعد' using errcode = '42501';
  end if;

  perform set_config('fayed.handover', 'on', true);
  update public.requests set status = 'fulfilled', last_actor_role = 'pharmacist' where id = r.id;
  perform set_config('fayed.handover', '', true);
  update public.request_handovers set confirmed_at = now(), confirmed_by = auth.uid() where request_id = r.id;

  perform private.audit('request.fulfilled', 'request', r.id::text, 'handover QR',
                        jsonb_build_object('from', r.status, 'to', 'fulfilled', 'via', 'qr'));
  perform private.add_event(r.id, 'fulfilled', 'تم التسليم وتأكيده بمسح إيصال QR', 'pharmacist');
  perform private.notify(r.beneficiary_id, 'request_status', private.request_status_title('fulfilled'),
                         'تم تسليم ' || r.medicine_name || ' — ألف سلامة', 'request', r.id);

  -- the donated box this request reserved is now dispensed; its donor hears about it
  update public.donations set status = 'dispensed'
   where id = r.catalog_item_id and status = 'available'
  returning id into v_don;
  if v_don is not null then
    perform private.notify((select d.donor_id from public.donations d where d.id = v_don), 'donation_dispensed',
                           'دواك وصل لمريض محتاجه 💚', r.medicine_name, 'donation', v_don);
  end if;

  return jsonb_build_object('ok', true, 'request_id', r.id, 'medicine_name', r.medicine_name,
                            'quantity', r.quantity);
end $$;

-- -----------------------------------------------------------------------------
-- 7. Donation campaigns
-- -----------------------------------------------------------------------------
create function public.save_campaign(p_id uuid, p_title text, p_description text, p_keywords text[],
                                     p_target_boxes int, p_governorate text, p_starts_on date, p_ends_on date)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  v_admin boolean := private.is_admin();
  v_fac   uuid    := private.my_facility();
  c       public.campaigns%rowtype;
  v_id    uuid;
  v_kw    text[];
begin
  if not (v_admin or (private.has_role('charity') and v_fac is not null)) then
    raise exception 'إنشاء الحملات للمدير والجمعيات فقط' using errcode = '42501';
  end if;
  if p_target_boxes is null or p_target_boxes not between 1 and 100000 then
    raise exception 'هدف الحملة غير صالح' using errcode = '22023';
  end if;
  if p_ends_on is null or p_ends_on < coalesce(p_starts_on, current_date)
     or p_ends_on > coalesce(p_starts_on, current_date) + 366 then
    raise exception 'تاريخ نهاية الحملة غير صالح' using errcode = '22023';
  end if;
  select coalesce(array_agg(distinct left(btrim(k), 60)) filter (where btrim(k) <> ''), '{}') into v_kw
  from unnest(coalesce(p_keywords, '{}')) k;
  if cardinality(v_kw) > 20 then raise exception 'كلمات كثيرة' using errcode = '22023'; end if;

  if p_id is null then
    insert into public.campaigns (title, description, keywords, target_boxes, governorate, facility_id,
                                  starts_on, ends_on, status, created_by)
    values (private.check_text(p_title, 3, 120, 'عنوان الحملة'),
            coalesce(private.check_text(p_description, 1, 1000, 'الوصف', false), ''),
            v_kw, p_target_boxes, private.check_text(p_governorate, 2, 40, 'المحافظة', false),
            case when v_admin then null else v_fac end,
            coalesce(p_starts_on, current_date), p_ends_on,
            case when v_admin then 'active'::public.campaign_status else 'pending'::public.campaign_status end,
            auth.uid())
    returning id into v_id;
    if not v_admin then
      perform private.notify_admins('campaign_new', 'حملة تبرع بانتظار الموافقة', left(btrim(p_title), 200),
                                    'campaign', v_id);
    end if;
  else
    select * into c from public.campaigns where id = p_id for update;
    if not found then raise exception 'الحملة غير موجودة' using errcode = 'P0002'; end if;
    if not (v_admin or (c.created_by = auth.uid() and c.status = 'pending')) then
      raise exception 'غير مصرح' using errcode = '42501';
    end if;
    update public.campaigns set
      title = private.check_text(p_title, 3, 120, 'عنوان الحملة'),
      description = coalesce(private.check_text(p_description, 1, 1000, 'الوصف', false), ''),
      keywords = v_kw, target_boxes = p_target_boxes,
      governorate = private.check_text(p_governorate, 2, 40, 'المحافظة', false),
      starts_on = coalesce(p_starts_on, starts_on), ends_on = p_ends_on
    where id = p_id;
    v_id := p_id;
  end if;
  perform private.audit('campaign.saved', 'campaign', v_id::text, null, jsonb_build_object('title', p_title));
  return v_id;
end $$;

create function public.admin_set_campaign_status(p_id uuid, p_status public.campaign_status, p_reason text default null)
returns void language plpgsql security definer set search_path = '' as $$
declare c public.campaigns%rowtype;
begin
  perform private.require_admin();
  select * into c from public.campaigns where id = p_id for update;
  if not found then raise exception 'الحملة غير موجودة' using errcode = 'P0002'; end if;
  if p_status = 'pending' then raise exception 'حالة غير صالحة' using errcode = '22023'; end if;
  update public.campaigns set status = p_status,
    rejection_reason = case when p_status = 'rejected' then private.check_text(p_reason, 3, 500, 'السبب') end
  where id = p_id;
  perform private.audit('campaign.' || p_status::text, 'campaign', p_id::text, p_reason,
                        jsonb_build_object('from', c.status, 'to', p_status));
  if c.created_by is not null and c.created_by <> auth.uid() then
    perform private.notify(c.created_by, 'campaign_status',
      case p_status when 'active' then 'تم نشر حملتك' when 'rejected' then 'لم تتم الموافقة على حملتك'
                    else 'انتهت حملتك' end,
      c.title, 'campaign', p_id);
  end if;
end $$;

-- Campaigns with progress. Non-admins see running campaigns plus their own.
create function public.campaigns_list(p_all boolean default false)
returns table (id uuid, title text, description text, keywords text[], target_boxes int, governorate text,
               facility_name text, starts_on date, ends_on date, status public.campaign_status,
               rejection_reason text, boxes_collected int, boxes_pledged int, donors int, mine boolean)
language sql stable security definer set search_path = '' as $$
  select c.id, c.title, c.description, c.keywords, c.target_boxes, c.governorate, f.name, c.starts_on, c.ends_on,
         c.status, c.rejection_reason,
         coalesce(sum(d.quantity) filter (where d.status in ('accepted', 'received', 'available', 'dispensed')), 0)::int,
         coalesce(sum(d.quantity) filter (where d.status in ('submitted', 'under_review')), 0)::int,
         count(distinct d.donor_id) filter (where d.status not in ('rejected', 'withdrawn'))::int,
         c.created_by = auth.uid()
  from public.campaigns c
  left join public.facilities f on f.id = c.facility_id
  left join public.donations d on d.campaign_id = c.id
  where private.is_active()
    and ((p_all and private.is_admin())
         or c.created_by = auth.uid()
         or (c.status = 'active' and current_date between c.starts_on and c.ends_on))
  group by c.id, f.name
  order by (c.status = 'active') desc, c.ends_on asc
  limit 200
$$;

-- The donor attaches their (not yet accepted) donation to a running campaign.
create function public.link_donation_campaign(p_donation uuid, p_campaign uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare d public.donations%rowtype;
begin
  select * into d from public.donations where id = p_donation and donor_id = auth.uid() for update;
  if not found then raise exception 'التبرع غير موجود' using errcode = 'P0002'; end if;
  if d.status not in ('submitted', 'under_review') then
    raise exception 'لا يمكن تغيير الحملة بعد قبول التبرع' using errcode = '22023';
  end if;
  if p_campaign is not null and not exists (
       select 1 from public.campaigns c where c.id = p_campaign and c.status = 'active'
         and current_date between c.starts_on and c.ends_on
         and (c.governorate is null or c.governorate = d.governorate)) then
    raise exception 'الحملة غير متاحة' using errcode = '22023';
  end if;
  update public.donations set campaign_id = p_campaign where id = p_donation;
end $$;

-- -----------------------------------------------------------------------------
-- 8. Expiry reminders (medicines at home, before they expire)
-- -----------------------------------------------------------------------------
create function public.save_expiry_reminder(p_id uuid, p_medicine_name text, p_quantity int,
                                            p_expiry_year int, p_expiry_month int, p_remind_months int default 4)
returns uuid language plpgsql security definer set search_path = '' as $$
declare v_id uuid;
begin
  if not private.is_active() then raise exception 'غير مصرح' using errcode = '42501'; end if;
  if p_expiry_month is null or p_expiry_month not between 1 and 12 or p_expiry_year is null
     or make_date(p_expiry_year, p_expiry_month, 1) < date_trunc('month', current_date)::date then
    raise exception 'تاريخ الانتهاء غير صالح' using errcode = '22023';
  end if;
  if coalesce(p_remind_months, 4) not between 1 and 12 or coalesce(p_quantity, 1) not between 1 and 100 then
    raise exception 'قيمة غير صالحة' using errcode = '22023';
  end if;
  if p_id is null then
    if (select count(*) from public.expiry_reminders r where r.user_id = auth.uid()) >= 100 then
      raise exception 'وصلت للحد الأقصى من التذكيرات' using errcode = '54000';
    end if;
    insert into public.expiry_reminders (medicine_name, quantity, expiry_year, expiry_month, remind_months)
    values (private.check_text(p_medicine_name, 2, 120, 'اسم الدواء'), coalesce(p_quantity, 1),
            p_expiry_year, p_expiry_month, coalesce(p_remind_months, 4))
    returning id into v_id;
  else
    update public.expiry_reminders set
      medicine_name = private.check_text(p_medicine_name, 2, 120, 'اسم الدواء'),
      quantity = coalesce(p_quantity, 1), expiry_year = p_expiry_year, expiry_month = p_expiry_month,
      remind_months = coalesce(p_remind_months, 4), reminded_at = null
    where id = p_id and user_id = auth.uid()
    returning id into v_id;
    if v_id is null then raise exception 'غير موجود' using errcode = 'P0002'; end if;
  end if;
  return v_id;
end $$;

create function public.delete_expiry_reminder(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  delete from public.expiry_reminders where id = p_id and user_id = auth.uid();
end $$;

-- Sends each due reminder once. p_user null = everyone (cron); otherwise only that user.
create function private.send_expiry_reminders(p_user uuid) returns int
language plpgsql security definer set search_path = '' as $$
declare n int;
begin
  with due as (
    update public.expiry_reminders r set reminded_at = now()
     where r.reminded_at is null
       and (p_user is null or r.user_id = p_user)
       and make_date(r.expiry_year, r.expiry_month, 1) - make_interval(months => r.remind_months) <= current_date
       and make_date(r.expiry_year, r.expiry_month, 1) >= date_trunc('month', current_date)::date
    returning r.user_id, r.medicine_name, r.expiry_year, r.expiry_month
  ), ins as (
    insert into public.notifications (user_id, type, title, body)
    select d.user_id, 'donation_reminder', 'اتبرع بـ ' || left(d.medicine_name, 80) || ' قبل ما صلاحيته تقرب',
           'صلاحيته تنتهي ' || d.expiry_month || '/' || d.expiry_year
             || '. لو مش محتاجه، تبرعك دلوقتي يوصّله لمريض في الوقت المناسب.'
    from due d join public.profiles p on p.id = d.user_id and p.account_status = 'active'
    returning 1
  )
  select count(*) into n from ins;
  return n;
end $$;

-- The app calls this when it opens, so reminders work even without a scheduler.
create function public.run_my_expiry_reminders() returns int
language plpgsql security definer set search_path = '' as $$
begin
  if not private.is_active() then return 0; end if;
  return private.send_expiry_reminders(auth.uid());
end $$;

create function public.cron_expiry_reminders() returns int
language sql security definer set search_path = '' as $$ select private.send_expiry_reminders(null) $$;

-- -----------------------------------------------------------------------------
-- 9. Expiring stock (received / available, not yet handed out)
-- -----------------------------------------------------------------------------
create function public.expiring_stock(p_months int default 3)
returns table (donation_id uuid, medicine_name text, strength text, dosage_form text, quantity int,
               expiry_year int, expiry_month int, months_left int, status public.donation_status,
               facility_id uuid, facility_name text, governorate text, open_requests int)
language plpgsql stable security definer set search_path = '' as $$
declare
  v_admin boolean := private.is_admin();
  v_fac   uuid    := private.my_facility();
  v_now   int     := extract(year from current_date)::int * 12 + extract(month from current_date)::int;
begin
  if not (v_admin or (private.my_role() in ('pharmacist', 'charity') and v_fac is not null)) then
    raise exception 'غير مصرح' using errcode = '42501';
  end if;
  return query
  select d.id, d.medicine_name, d.strength, d.dosage_form, d.quantity, d.expiry_year, d.expiry_month,
         (d.expiry_year * 12 + d.expiry_month) - v_now, d.status, f.id, f.name, f.governorate,
         (select count(*)::int from public.requests r
           where r.status in ('submitted', 'under_review', 'needs_info', 'medical_review', 'pharmacy_review')
             and r.governorate = f.governorate and position(d.search_name in lower(r.medicine_name)) > 0)
  from public.donations d
  join public.facilities f on f.id = d.dropoff_facility_id
  where d.status in ('received', 'available')
    and (d.expiry_year * 12 + d.expiry_month) - v_now <= least(greatest(coalesce(p_months, 3), 0), 24)
    and (v_admin or d.dropoff_facility_id = v_fac)
  order by d.expiry_year, d.expiry_month, d.medicine_name
  limit 500;
end $$;

-- Alerts each facility's pharmacists once per donation (≤ 3 months left).
create function public.cron_expiring_stock_alerts() returns int
language plpgsql security definer set search_path = '' as $$
declare n int := 0; d record;
  v_now int := extract(year from current_date)::int * 12 + extract(month from current_date)::int;
begin
  for d in
    update public.donations x set expiry_alerted_at = now()
     where x.status in ('received', 'available') and x.expiry_alerted_at is null
       and (x.expiry_year * 12 + x.expiry_month) - v_now <= 3
    returning x.id, x.medicine_name, x.dropoff_facility_id, x.expiry_month, x.expiry_year
  loop
    perform private.notify_facility(d.dropoff_facility_id, 'pharmacist', 'donation_expiring',
      'دواء في المخزن قرّبت صلاحيته تخلص', d.medicine_name || ' — ' || d.expiry_month || '/' || d.expiry_year
        || '. وزّعه بسرعة.', 'donation', d.id);
    n := n + 1;
  end loop;
  return n;
end $$;

-- The admin can run both jobs from the dashboard (no scheduler needed).
create function public.admin_run_expiry_jobs() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v_rem int; v_stock int;
begin
  perform private.require_admin();
  v_rem   := private.send_expiry_reminders(null);
  v_stock := public.cron_expiring_stock_alerts();
  perform private.audit('settings.expiry_jobs', 'settings', 'expiry_jobs', null,
                        jsonb_build_object('reminders', v_rem, 'stock_alerts', v_stock));
  return jsonb_build_object('reminders', v_rem, 'stock_alerts', v_stock);
end $$;

-- -----------------------------------------------------------------------------
-- 10. Admin reports & demand heatmap
-- -----------------------------------------------------------------------------
create function public.admin_report(p_from date, p_to date) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_from timestamptz;
  v_to   timestamptz;
begin
  perform private.require_admin();
  if p_from is null or p_to is null or p_to < p_from or p_to > p_from + 1100 then
    raise exception 'الفترة غير صالحة' using errcode = '22023';
  end if;
  v_from := p_from::timestamptz;
  v_to   := (p_to + 1)::timestamptz;
  return jsonb_build_object(
    'from', p_from, 'to', p_to,
    'totals', (select jsonb_build_object(
        'donations', (select count(*) from public.donations d where d.created_at >= v_from and d.created_at < v_to),
        'boxes_accepted', (select coalesce(sum(d.quantity), 0) from public.donations d
                            where d.created_at >= v_from and d.created_at < v_to
                              and d.status in ('accepted', 'received', 'available', 'dispensed')),
        'donations_rejected', (select count(*) from public.donations d
                                where d.created_at >= v_from and d.created_at < v_to and d.status = 'rejected'),
        'requests', (select count(*) from public.requests r where r.created_at >= v_from and r.created_at < v_to),
        'requests_fulfilled', (select count(*) from public.requests r
                                where r.created_at >= v_from and r.created_at < v_to and r.status = 'fulfilled'),
        'beneficiaries', (select count(distinct r.beneficiary_id) from public.requests r
                           where r.created_at >= v_from and r.created_at < v_to and r.status = 'fulfilled'),
        'donors', (select count(distinct d.donor_id) from public.donations d
                    where d.created_at >= v_from and d.created_at < v_to))),
    'monthly', coalesce((
      select jsonb_agg(m order by m ->> 'month') from (
        select jsonb_build_object(
          'month', to_char(g.mon, 'YYYY-MM'),
          'donations', (select count(*) from public.donations d
                         where d.created_at >= g.mon and d.created_at < g.mon + interval '1 month'
                           and d.created_at >= v_from and d.created_at < v_to),
          'boxes_accepted', (select coalesce(sum(d.quantity), 0) from public.donations d
                         where d.created_at >= g.mon and d.created_at < g.mon + interval '1 month'
                           and d.created_at >= v_from and d.created_at < v_to
                           and d.status in ('accepted', 'received', 'available', 'dispensed')),
          'requests', (select count(*) from public.requests r
                         where r.created_at >= g.mon and r.created_at < g.mon + interval '1 month'
                           and r.created_at >= v_from and r.created_at < v_to),
          'requests_fulfilled', (select count(*) from public.requests r
                         where r.created_at >= g.mon and r.created_at < g.mon + interval '1 month'
                           and r.created_at >= v_from and r.created_at < v_to and r.status = 'fulfilled')) m
        from generate_series(date_trunc('month', v_from), date_trunc('month', v_to - interval '1 second'),
                             interval '1 month') g(mon)) s), '[]'::jsonb),
    'by_governorate', coalesce((
      select jsonb_agg(x order by (x ->> 'donations')::int + (x ->> 'requests')::int desc) from (
        select jsonb_build_object(
          'governorate', g.gov,
          'donations', (select count(*) from public.donations d
                         where d.governorate = g.gov and d.created_at >= v_from and d.created_at < v_to),
          'boxes_accepted', (select coalesce(sum(d.quantity), 0) from public.donations d
                         where d.governorate = g.gov and d.created_at >= v_from and d.created_at < v_to
                           and d.status in ('accepted', 'received', 'available', 'dispensed')),
          'requests', (select count(*) from public.requests r
                         where r.governorate = g.gov and r.created_at >= v_from and r.created_at < v_to),
          'requests_fulfilled', (select count(*) from public.requests r
                         where r.governorate = g.gov and r.created_at >= v_from and r.created_at < v_to
                           and r.status = 'fulfilled')) x
        from (select d.governorate gov from public.donations d where d.created_at >= v_from and d.created_at < v_to
              union
              select r.governorate from public.requests r where r.created_at >= v_from and r.created_at < v_to) g) s),
      '[]'::jsonb),
    'top_medicines', coalesce((
      select jsonb_agg(jsonb_build_object('medicine', t.name, 'donated', t.donated, 'requested', t.requested)
                       order by t.requested + t.donated desc)
      from (select n.name, sum(n.donated)::int donated, sum(n.requested)::int requested
            from (select lower(d.medicine_name) name, d.quantity donated, 0 requested from public.donations d
                   where d.created_at >= v_from and d.created_at < v_to
                  union all
                  select lower(r.medicine_name), 0, 1 from public.requests r
                   where r.created_at >= v_from and r.created_at < v_to) n
            group by n.name order by sum(n.requested) + sum(n.donated) desc limit 20) t), '[]'::jsonb));
end $$;

-- Most requested medicines per governorate (requests + waitlist) next to what is available.
create function public.admin_demand_heatmap(p_days int default 90, p_top int default 12)
returns table (governorate text, medicine text, requests int, waiting int, available int)
language plpgsql stable security definer set search_path = '' as $$
declare v_since timestamptz := now() - make_interval(days => least(greatest(coalesce(p_days, 90), 1), 730));
begin
  perform private.require_admin();
  return query
  with demand as (
    select r.governorate gov, lower(btrim(r.medicine_name)) med, 1 req, 0 wait
    from public.requests r where r.created_at >= v_since
    union all
    select coalesce(w.governorate, p.governorate, 'غير محدد'), w.search_name, 0, 1
    from public.medicine_waitlist w join public.profiles p on p.id = w.user_id
    where w.active
  ), top as (
    select d.med from demand d group by d.med
    order by sum(d.req + d.wait) desc limit least(greatest(coalesce(p_top, 12), 1), 30)
  )
  select d.gov, d.med, sum(d.req)::int, sum(d.wait)::int,
         (select count(*)::int from public.catalog c
           where c.governorate = d.gov and position(d.med in c.search_name) > 0)
  from demand d join top t on t.med = d.med
  group by d.gov, d.med
  order by d.gov, sum(d.req + d.wait) desc;
end $$;

-- -----------------------------------------------------------------------------
-- 11. Grants & realtime
-- -----------------------------------------------------------------------------
revoke execute on function public.cron_expiry_reminders(), public.cron_expiring_stock_alerts()
  from public, anon, authenticated;
grant execute on function public.cron_expiry_reminders(), public.cron_expiring_stock_alerts() to service_role;

grant execute on function
  public.my_impact(), public.my_invite_code(), public.redeem_invite(text),
  public.join_waitlist(text, text), public.leave_waitlist(uuid),
  public.confirm_handover(text),
  public.save_campaign(uuid, text, text, text[], int, text, date, date),
  public.admin_set_campaign_status(uuid, public.campaign_status, text),
  public.campaigns_list(boolean), public.link_donation_campaign(uuid, uuid),
  public.save_expiry_reminder(uuid, text, int, int, int, int), public.delete_expiry_reminder(uuid),
  public.run_my_expiry_reminders(),
  public.expiring_stock(int), public.admin_report(date, date), public.admin_demand_heatmap(int, int),
  public.admin_run_expiry_jobs()
to authenticated;

do $$
declare t text;
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    foreach t in array array['medicine_waitlist', 'request_handovers', 'expiry_reminders', 'campaigns'] loop
      if not exists (select 1 from pg_publication_tables
                     where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t) then
        execute format('alter publication supabase_realtime add table public.%I', t);
      end if;
    end loop;
  end if;
end $$;

-- Optional, if the pg_cron extension is enabled (Dashboard › Database › Extensions):
--   select cron.schedule('fayed-expiry-reminders', '0 9 * * *',  'select public.cron_expiry_reminders()');
--   select cron.schedule('fayed-expiring-stock',   '0 8 * * *',  'select public.cron_expiring_stock_alerts()');

commit;
