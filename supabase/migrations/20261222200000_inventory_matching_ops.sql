-- =============================================================================
-- Inventory reservations, medicine matching, operations center, super admin
-- (docs/reports/HAYAT_DATABASE_AUDIT.md §5)
--
-- Problem fixed: one donated box (a catalog row) could be linked to any number
-- of requests (requests.catalog_item_id) and nothing compared quantities. The
-- first QR handover marked the whole donation "dispensed"; a second request on
-- the same box was then closed "fulfilled" with no stock behind it.
--
-- 1. stock_reservations: a request reserves N boxes of one available donation.
--    The donation row is locked (FOR UPDATE) while the free quantity is
--    computed, so two staff members can never reserve the same boxes.
--      free = donations.quantity - reserved - consumed
--    Reservations are released automatically when the request is rejected or
--    cancelled, and consumed when it is fulfilled (QR handover or admin).
--    The donation becomes "dispensed" only when every box is consumed.
-- 2. staff_match_candidates(): suggests available stock for a request, with
--    the reasons and the differences. Nothing is substituted automatically:
--    anything that is not the same medicine + strength + dosage form is a
--    "substitute" and only the facility's pharmacist can reserve it, with a
--    written note (audited). Admins and charities cannot approve a substitute.
-- 3. admin_operations_center(): one call for everything waiting on a human.
-- 4. Super admin: only a super admin may grant or remove the admin role, or
--    change another admin's account. This migration promotes NOBODY: the
--    owner is named explicitly afterwards, from the SQL editor only, with
--    private.bootstrap_super_admin(<profile id>, <email>) (see the end).
--
-- Additive and safe on live data: no table, column or row is dropped; the
-- signatures of existing RPCs are unchanged (confirm_handover and
-- admin_set_user are replaced with the same parameters and return types).
-- Run once, after 20261222100000_perf_security_hardening.sql.
-- =============================================================================
begin;

-- -----------------------------------------------------------------------------
-- 1. Tables
-- -----------------------------------------------------------------------------
create type public.reservation_status as enum ('reserved', 'released', 'consumed');

create table public.stock_reservations (
  id                uuid primary key default gen_random_uuid(),
  donation_id       uuid not null references public.donations (id) on delete restrict,
  request_id        uuid not null references public.requests (id) on delete restrict,
  quantity          int  not null check (quantity between 1 and 100),
  status            public.reservation_status not null default 'reserved',
  match_kind        text not null check (match_kind in ('exact', 'substitute')),
  substitution_note text check (substitution_note is null or char_length(substitution_note) between 10 and 500),
  reserved_by       uuid references public.profiles (id) on delete set null,
  reserved_role     public.user_role not null,
  reserved_at       timestamptz not null default now(),
  closed_by         uuid references public.profiles (id) on delete set null,
  closed_at         timestamptz,
  close_reason      text check (close_reason is null or char_length(close_reason) <= 500),
  constraint substitute_has_note check (match_kind <> 'substitute' or substitution_note is not null),
  constraint closed_has_time check ((status = 'reserved') = (closed_at is null))
);
-- One live reservation per request; quick sums per donation.
create unique index stock_reservations_one_live on public.stock_reservations (request_id) where status = 'reserved';
create index stock_reservations_donation_idx on public.stock_reservations (donation_id) where status <> 'released';
create index stock_reservations_request_idx on public.stock_reservations (request_id, reserved_at desc);

-- Free quantity, shown in the catalog (null for rows listed before this migration
-- until their next change; the app treats null as "not counted yet").
alter table public.catalog add column available_quantity int check (available_quantity is null or available_quantity >= 0);

alter table public.profiles add column is_super_admin boolean not null default false;
-- (column privileges: profiles UPDATE is granted per column, so clients cannot write it)

-- -----------------------------------------------------------------------------
-- 2. Helpers
-- -----------------------------------------------------------------------------
create function private.is_super_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select private.is_admin()
     and exists (select 1 from public.profiles p where p.id = auth.uid() and p.is_super_admin)
$$;

create function private.norm(t text) returns text
language sql immutable set search_path = '' as $$
  select nullif(regexp_replace(lower(btrim(coalesce(t, ''))), '\s+', '', 'g'), '')
$$;

-- Boxes of a donation not yet reserved or handed over.
create function private.donation_free_qty(p_donation uuid) returns int
language sql stable security definer set search_path = '' as $$
  select d.quantity - coalesce((select sum(s.quantity)::int from public.stock_reservations s
                                where s.donation_id = d.id and s.status <> 'released'), 0)
  from public.donations d where d.id = p_donation
$$;

create function private.not_expired(y int, m int) returns boolean
language sql stable set search_path = '' as $$
  select y * 12 + m >= extract(year from (now() at time zone 'Africa/Cairo'))::int * 12
                     + extract(month from (now() at time zone 'Africa/Cairo'))::int
$$;

-- 'exact' = same medicine name, same dosage form, and the same strength (or the
-- request did not specify one). Anything else needs a pharmacist's decision.
create function private.match_kind(r public.requests, d public.donations) returns text
language sql immutable set search_path = '' as $$
  select case
    when private.norm(r.medicine_name) = private.norm(d.medicine_name)
     and private.norm(r.dosage_form) = private.norm(d.dosage_form)
     and (private.norm(r.strength) is null or private.norm(r.strength) = private.norm(d.strength))
    then 'exact' else 'substitute' end
$$;

-- Keep the catalog row of a donation in step with its free quantity: listed
-- while boxes are free, hidden while everything is reserved.
create function private.sync_catalog_qty(p_donation uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v_free int; d public.donations%rowtype;
begin
  select * into d from public.donations where id = p_donation;
  if not found then return; end if;
  v_free := private.donation_free_qty(p_donation);
  if d.status <> 'available' or v_free <= 0 then
    delete from public.catalog c where c.donation_id = p_donation;
    return;
  end if;
  insert into public.catalog (donation_id, medicine_name, active_ingredient, strength, dosage_form,
                              category, expiry_year, expiry_month, facility_id, facility_name,
                              governorate, search_name, available_quantity)
  select d.id, d.medicine_name, d.active_ingredient, d.strength, d.dosage_form, d.category,
         d.expiry_year, d.expiry_month, f.id, f.name, f.governorate, d.search_name, v_free
  from public.facilities f where f.id = d.dropoff_facility_id
  on conflict (donation_id) do update set available_quantity = excluded.available_quantity;
end $$;

-- New catalog rows (donation became available) carry their free quantity.
create function private.catalog_fill_qty() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.available_quantity is null then
    new.available_quantity := private.donation_free_qty(new.donation_id);
  end if;
  return new;
end $$;
create trigger fill_qty before insert on public.catalog
  for each row execute function private.catalog_fill_qty();

-- Reservations are never edited after they close, and never deleted.
create function private.guard_reservation() returns trigger
language plpgsql set search_path = '' as $$
begin
  if tg_op = 'DELETE' or old.status <> 'reserved' then
    raise exception 'سجل الحجز مغلق ولا يمكن تعديله' using errcode = '42501';
  end if;
  if (new.donation_id, new.request_id, new.quantity, new.match_kind, new.reserved_at)
     is distinct from (old.donation_id, old.request_id, old.quantity, old.match_kind, old.reserved_at) then
    raise exception 'لا يمكن تعديل بيانات الحجز' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger guard before update or delete on public.stock_reservations
  for each row execute function private.guard_reservation();
create trigger no_truncate before truncate on public.stock_reservations
  for each statement execute function private.forbid_change();

-- A donation with live reservations cannot leave "available" by hand
-- (withdraw / reject / mark dispensed); release the reservations first.
create function private.guard_reserved_donation() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if old.status = 'available' and new.status <> 'available'
     and coalesce(current_setting('fayed.stock', true), '') <> 'on'
     and exists (select 1 from public.stock_reservations s where s.donation_id = old.id and s.status = 'reserved') then
    raise exception 'على هذا الدواء حجز قائم لطلب؛ ألغِ الحجز أولًا' using errcode = '22023';
  end if;
  return new;
end $$;
create trigger guard_reserved before update of status on public.donations
  for each row execute function private.guard_reserved_donation();

-- Hand over the request's boxes. Called by the request status trigger when a
-- request becomes fulfilled (QR handover or admin override).
create function private.consume_stock(r public.requests) returns int
language plpgsql security definer set search_path = '' as $$
declare
  s      public.stock_reservations%rowtype;
  d      public.donations%rowtype;
  v_free int;
  v_qty  int;
begin
  select * into s from public.stock_reservations where request_id = r.id and status = 'reserved' for update;
  if not found then
    -- Older requests point at a catalog item without a reservation: reserve it
    -- now, never more than what is free.
    if r.catalog_item_id is null then return 0; end if;
    select * into d from public.donations where id = r.catalog_item_id for update;
    -- The linked box is gone (handed over to someone else, withdrawn, expired
    -- by hand): never report a handover that took nothing from stock.
    if not found or d.status <> 'available' then
      raise exception 'الدواء المرتبط بهذا الطلب لم يعد متاحًا؛ احجز له دواءً من المخزون أولًا' using errcode = '22023';
    end if;
    if not private.not_expired(d.expiry_year, d.expiry_month) then
      raise exception 'صلاحية الدواء المرتبط بهذا الطلب منتهية؛ لا يمكن تسليمه' using errcode = '22023';
    end if;
    v_free := private.donation_free_qty(d.id);
    v_qty := least(v_free, r.quantity);
    if v_qty <= 0 then
      raise exception 'لا توجد كمية متاحة من هذا الدواء لهذا الطلب؛ راجع المطابقة والحجز' using errcode = '22023';
    end if;
    insert into public.stock_reservations (donation_id, request_id, quantity, match_kind, reserved_by, reserved_role)
    values (d.id, r.id, v_qty, private.match_kind(r, d), auth.uid(), coalesce(private.my_role(), 'admin'))
    returning * into s;
  else
    select * into d from public.donations where id = s.donation_id for update;
    -- A box reserved months ago may have expired since: never hand it over.
    if not private.not_expired(d.expiry_year, d.expiry_month) then
      raise exception 'صلاحية الدواء المحجوز لهذا الطلب انتهت؛ ألغِ الحجز واحجز بديلًا صالحًا' using errcode = '22023';
    end if;
  end if;

  update public.stock_reservations set status = 'consumed', closed_by = auth.uid(), closed_at = now(),
    close_reason = 'handover'
  where id = s.id;

  perform set_config('fayed.stock', 'on', true);
  if private.donation_free_qty(d.id) <= 0
     and not exists (select 1 from public.stock_reservations x where x.donation_id = d.id and x.status = 'reserved') then
    update public.donations set status = 'dispensed' where id = d.id and status = 'available';
  else
    perform private.sync_catalog_qty(d.id);
  end if;
  perform set_config('fayed.stock', '', true);

  perform private.notify(d.donor_id, 'donation_dispensed', 'دواك وصل لمريض محتاجه 💚', '', 'donation', d.id);
  return s.quantity;
end $$;

create function private.release_stock(p_request uuid, p_reason text) returns boolean
language plpgsql security definer set search_path = '' as $$
declare s public.stock_reservations%rowtype;
begin
  select * into s from public.stock_reservations where request_id = p_request and status = 'reserved' for update;
  if not found then return false; end if;
  perform 1 from public.donations where id = s.donation_id for update;
  update public.stock_reservations set status = 'released', closed_by = auth.uid(), closed_at = now(),
    close_reason = left(p_reason, 500)
  where id = s.id;
  perform private.sync_catalog_qty(s.donation_id);
  return true;
end $$;

-- Request status → stock: release on reject/cancel, consume on fulfil.
create function private.request_stock_follow() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.status = old.status then return new; end if;
  if new.status in ('rejected', 'cancelled') then
    perform private.release_stock(new.id, 'تلقائي: ' || case new.status when 'rejected' then 'رُفض الطلب' else 'أُلغي الطلب' end);
  elsif new.status = 'fulfilled' then
    perform private.consume_stock(new);
  end if;
  return new;
end $$;
create trigger stock_follow after update of status on public.requests
  for each row execute function private.request_stock_follow();

-- -----------------------------------------------------------------------------
-- 3. RLS & privileges
-- -----------------------------------------------------------------------------
alter table public.stock_reservations enable row level security;
-- Staff of the request and admins. Beneficiaries see the effect in their
-- timeline, donors in their notifications; neither needs the rows.
create policy reservations_read on public.stock_reservations for select to authenticated
  using ((select private.is_admin()) or private.can_staff_request(request_id));
revoke all on public.stock_reservations from anon, authenticated;
grant select on public.stock_reservations to authenticated;

-- -----------------------------------------------------------------------------
-- 4. RPCs: matching and reservations
-- -----------------------------------------------------------------------------

-- Candidate stock for a request. Pharmacist / charity: their facility's stock.
-- Admin: every approved facility in the request's governorate (and the
-- request's own facility). Returns {request, reservation, candidates[]}.
create function public.staff_match_candidates(p_request uuid, p_limit int default 20)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  r        public.requests%rowtype;
  v_admin  boolean := private.is_admin();
  v_role   public.user_role := private.my_role();
  v_name   text;
  v_ing    text;
  v_res    jsonb;
  v_list   jsonb;
begin
  select * into r from public.requests where id = p_request;
  if not found then raise exception 'الطلب غير موجود' using errcode = 'P0002'; end if;
  if not (v_admin or (v_role in ('pharmacist', 'charity') and r.facility_id = private.my_facility())) then
    raise exception 'غير مصرح' using errcode = '42501';
  end if;
  v_name := private.norm(r.medicine_name);
  v_ing  := private.norm(r.active_ingredient);

  select jsonb_build_object('id', s.id, 'donation_id', s.donation_id, 'quantity', s.quantity,
                            'match_kind', s.match_kind, 'substitution_note', s.substitution_note,
                            'reserved_role', s.reserved_role, 'reserved_at', s.reserved_at,
                            'medicine_name', d.medicine_name, 'strength', d.strength,
                            'dosage_form', d.dosage_form, 'expiry_year', d.expiry_year,
                            'expiry_month', d.expiry_month, 'facility_name', f.name)
    into v_res
  from public.stock_reservations s
  join public.donations d on d.id = s.donation_id
  join public.facilities f on f.id = d.dropoff_facility_id
  where s.request_id = r.id and s.status = 'reserved';

  with c as (
    select d.*, f.name as facility_name, f.governorate as facility_gov,
           private.donation_free_qty(d.id) as free_qty,
           private.norm(d.medicine_name) = v_name as name_ok,
           (v_ing is not null and private.norm(d.active_ingredient) = v_ing) as ing_ok,
           case when private.norm(r.strength) is null then null
                else private.norm(r.strength) = private.norm(d.strength) end as strength_ok,
           private.norm(d.dosage_form) = private.norm(r.dosage_form) as form_ok,
           d.dropoff_facility_id = r.facility_id as same_facility,
           (d.expiry_year * 12 + d.expiry_month)
             - (extract(year from (now() at time zone 'Africa/Cairo'))::int * 12
                + extract(month from (now() at time zone 'Africa/Cairo'))::int) as months_left
    from public.donations d
    join public.facilities f on f.id = d.dropoff_facility_id and f.status = 'approved'
    where d.status = 'available'
      and private.not_expired(d.expiry_year, d.expiry_month)
      and (d.dropoff_facility_id = r.facility_id or (v_admin and f.governorate = r.governorate))
      and (private.norm(d.medicine_name) = v_name
           or (v_ing is not null and private.norm(d.active_ingredient) = v_ing)
           or (char_length(v_name) >= 4 and strpos(private.norm(d.medicine_name), v_name) > 0))
  ), scored as (
    select c.*,
           (case when name_ok then 40 else 0 end) + (case when ing_ok then 30 else 0 end)
           + (case when strength_ok then 10 else 0 end) + (case when form_ok then 10 else 0 end)
           + (case when free_qty >= r.quantity then 5 else 0 end) + (case when same_facility then 5 else 0 end) as score,
           case when name_ok and form_ok and coalesce(strength_ok, true) then 'exact' else 'substitute' end as kind
    from c where free_qty > 0
  )
  select coalesce(jsonb_agg(jsonb_build_object(
           'donation_id', s.id, 'medicine_name', s.medicine_name, 'active_ingredient', s.active_ingredient,
           'strength', s.strength, 'dosage_form', s.dosage_form, 'expiry_year', s.expiry_year,
           'expiry_month', s.expiry_month, 'months_left', s.months_left, 'free_quantity', s.free_qty,
           'suggested_quantity', least(s.free_qty, r.quantity), 'facility_id', s.dropoff_facility_id,
           'facility_name', s.facility_name, 'same_facility', s.same_facility, 'score', s.score,
           'match_kind', s.kind,
           'reasons', to_jsonb(array_remove(array[
              case when s.name_ok then 'نفس اسم الدواء' end,
              case when s.ing_ok then 'نفس المادة الفعالة' end,
              case when s.strength_ok then 'نفس التركيز' end,
              case when s.form_ok then 'نفس الشكل الدوائي' end,
              case when s.free_qty >= r.quantity then 'الكمية المتاحة تكفي الطلب' end,
              case when s.same_facility then 'في نفس منشأة الطلب' end], null)),
           'differences', to_jsonb(array_remove(array[
              case when not s.name_ok then 'اسم تجاري مختلف' end,
              case when s.strength_ok = false then 'تركيز مختلف' end,
              case when s.strength_ok is null then 'الطلب لم يحدد التركيز' end,
              case when not s.form_ok then 'شكل دوائي مختلف' end,
              case when s.free_qty < r.quantity then 'الكمية المتاحة أقل من المطلوب' end,
              case when s.months_left < 3 then 'الصلاحية تنتهي خلال أقل من 3 أشهر' end,
              case when not s.same_facility then 'في منشأة أخرى: انقل الطلب إليها أولًا' end], null))
         ) order by s.score desc, s.expiry_year, s.expiry_month), '[]'::jsonb)
    into v_list
  from (select * from scored order by score desc, expiry_year, expiry_month
        limit least(greatest(coalesce(p_limit, 20), 1), 50)) s;

  return jsonb_build_object(
    'request', jsonb_build_object('id', r.id, 'status', r.status, 'medicine_name', r.medicine_name,
                                  'active_ingredient', r.active_ingredient, 'strength', r.strength,
                                  'dosage_form', r.dosage_form, 'quantity', r.quantity,
                                  'facility_id', r.facility_id, 'governorate', r.governorate),
    'reservation', v_res,
    'can_reserve', v_admin or v_role = 'pharmacist',
    'can_approve_substitute', v_role = 'pharmacist' and not v_admin,
    'candidates', v_list);
end $$;

-- Reserve boxes of one available donation for a request (atomic).
create function public.staff_reserve_stock(p_request uuid, p_donation uuid, p_quantity int,
                                           p_substitution_note text default null)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  r       public.requests%rowtype;
  d       public.donations%rowtype;
  v_actor public.user_role;
  v_kind  text;
  v_free  int;
  v_note  text;
  v_id    uuid;
begin
  select * into r from public.requests where id = p_request for update;
  if not found then raise exception 'الطلب غير موجود' using errcode = 'P0002'; end if;

  if private.is_admin() then
    v_actor := 'admin';
  elsif private.has_role('pharmacist') and r.facility_id = private.my_facility() then
    v_actor := 'pharmacist';
  else
    raise exception 'حجز المخزون متاح لصيدلي منشأة الطلب أو المدير فقط' using errcode = '42501';
  end if;

  if r.status not in ('under_review', 'pharmacy_review', 'approved') then
    raise exception 'لا يمكن الحجز والطلب في هذه المرحلة' using errcode = '22023';
  end if;
  if exists (select 1 from public.stock_reservations s where s.request_id = r.id and s.status = 'reserved') then
    raise exception 'للطلب حجز قائم بالفعل؛ ألغه أولًا لتغييره' using errcode = '22023';
  end if;
  if p_quantity is null or p_quantity < 1 or p_quantity > r.quantity then
    raise exception 'الكمية يجب أن تكون بين 1 و % (الكمية المطلوبة)', r.quantity using errcode = '22023';
  end if;

  -- Lock the donation: concurrent reservations of the same boxes wait here and
  -- then see the updated free quantity.
  select * into d from public.donations where id = p_donation for update;
  if not found then raise exception 'الدواء غير موجود' using errcode = 'P0002'; end if;
  if d.status <> 'available' then
    raise exception 'الدواء غير متاح في المخزون' using errcode = '22023';
  end if;
  if d.dropoff_facility_id <> r.facility_id then
    raise exception 'الدواء في منشأة أخرى؛ انقل الطلب إليها أولًا' using errcode = '22023';
  end if;
  if not private.approved_facility(d.dropoff_facility_id) then
    raise exception 'المنشأة غير معتمدة' using errcode = '22023';
  end if;
  if not private.not_expired(d.expiry_year, d.expiry_month) then
    raise exception 'صلاحية هذا الدواء منتهية' using errcode = '22023';
  end if;
  v_free := private.donation_free_qty(d.id);
  if p_quantity > v_free then
    raise exception 'المتاح من هذا الدواء % فقط', v_free using errcode = '22023';
  end if;

  v_kind := private.match_kind(r, d);
  if v_kind = 'substitute' then
    if v_actor <> 'pharmacist' then
      raise exception 'هذا ليس نفس الدواء والتركيز والشكل؛ الاستبدال يحتاج قرار صيدلي المنشأة' using errcode = '42501';
    end if;
    v_note := private.check_text(p_substitution_note, 10, 500, 'سبب اعتماد البديل');
  end if;

  insert into public.stock_reservations (donation_id, request_id, quantity, match_kind, substitution_note,
                                         reserved_by, reserved_role)
  values (d.id, r.id, p_quantity, v_kind, v_note, auth.uid(), v_actor)
  returning id into v_id;

  update public.requests set catalog_item_id = d.id, last_actor_role = v_actor where id = r.id;
  perform private.sync_catalog_qty(d.id);

  perform private.audit('stock.reserve', 'request', r.id::text, v_note,
                        jsonb_build_object('reservation', v_id, 'donation', d.id, 'quantity', p_quantity,
                                           'kind', v_kind, 'free_before', v_free));
  perform private.add_event(r.id, r.status, 'تم حجز الدواء لطلبك في الصيدلية', v_actor);
  perform private.notify(r.beneficiary_id, 'request_status', 'تم حجز دواء لطلبك',
                         'هنبلغك أول ما يبقى جاهز للاستلام', 'request', r.id);

  return jsonb_build_object('id', v_id, 'match_kind', v_kind, 'quantity', p_quantity, 'free_after', v_free - p_quantity);
end $$;

create function public.staff_release_reservation(p_request uuid, p_reason text) returns void
language plpgsql security definer set search_path = '' as $$
declare r public.requests%rowtype; v_reason text;
begin
  select * into r from public.requests where id = p_request for update;
  if not found then raise exception 'الطلب غير موجود' using errcode = 'P0002'; end if;
  if not (private.is_admin() or (private.has_role('pharmacist') and r.facility_id = private.my_facility())) then
    raise exception 'غير مصرح' using errcode = '42501';
  end if;
  v_reason := private.check_text(p_reason, 3, 500, 'السبب');
  if not private.release_stock(r.id, v_reason) then
    raise exception 'لا يوجد حجز قائم لهذا الطلب' using errcode = '22023';
  end if;
  perform private.audit('stock.release', 'request', r.id::text, v_reason);
end $$;

-- -----------------------------------------------------------------------------
-- 5. confirm_handover: same contract; stock is now consumed by the request
--    status trigger (exact reserved quantity) instead of dispensing the whole
--    donation. Returns the quantity actually handed over.
-- -----------------------------------------------------------------------------
create or replace function public.confirm_handover(p_code text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_code text := upper(regexp_replace(coalesce(p_code, ''), '^.*:', ''));
  h      public.request_handovers%rowtype;
  r      public.requests%rowtype;
  v_qty  int;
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

  select s.quantity into v_qty from public.stock_reservations s
  where s.request_id = r.id and s.status = 'consumed' order by s.closed_at desc limit 1;

  perform private.audit('request.fulfilled', 'request', r.id::text, 'handover QR',
                        jsonb_build_object('from', r.status, 'to', 'fulfilled', 'via', 'qr',
                                           'quantity', coalesce(v_qty, r.quantity)));
  perform private.add_event(r.id, 'fulfilled', 'تم التسليم وتأكيده بمسح إيصال QR', 'pharmacist');
  perform private.notify(r.beneficiary_id, 'request_status', private.request_status_title('fulfilled'),
                         'ألف سلامة', 'request', r.id);

  return jsonb_build_object('ok', true, 'request_id', r.id, 'medicine_name', r.medicine_name,
                            'quantity', coalesce(v_qty, r.quantity));
end $$;

-- -----------------------------------------------------------------------------
-- 6. Operations center (admin): everything that waits on a person, one call.
--    Counts plus the five oldest items of each queue (ids and titles only).
-- -----------------------------------------------------------------------------
create function public.admin_operations_center() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v jsonb := '{}'::jsonb;
begin
  perform private.require_admin();

  with q(key, id, title, at) as (
    select 'new_requests', r.id::text, r.medicine_name, r.created_at from public.requests r where r.status = 'submitted'
    union all
    select 'donations_review', d.id::text, d.medicine_name, d.created_at from public.donations d
      where d.status in ('submitted', 'under_review')
    union all
    select 'donations_dropoff', d.id::text, d.medicine_name, d.updated_at from public.donations d where d.status = 'accepted'
    union all
    select 'doctor_unassigned', r.id::text, r.medicine_name, r.updated_at from public.requests r
      where r.status = 'medical_review' and r.assigned_doctor_id is null
    union all
    select 'medical_waiting', r.id::text, r.medicine_name, r.updated_at from public.requests r
      where r.status = 'medical_review' and r.assigned_doctor_id is not null and r.updated_at < now() - interval '48 hours'
    union all
    select 'appeals', r.id::text, r.medicine_name, r.updated_at from public.requests r where r.status = 'appealed'
    union all
    select 'unmatched', r.id::text, r.medicine_name, r.updated_at from public.requests r
      where r.status in ('pharmacy_review', 'approved')
        and not exists (select 1 from public.stock_reservations s where s.request_id = r.id and s.status <> 'released')
    union all
    select 'late_handovers', r.id::text, r.medicine_name, r.updated_at from public.requests r
      where r.status = 'approved' and r.updated_at < now() - interval '7 days'
    union all
    select 'risk_requests', r.id::text, r.medicine_name, r.created_at from public.requests r
      where cardinality(r.risk_flags) > 0 and r.status not in ('fulfilled', 'rejected', 'cancelled')
    union all
    select 'expiring_stock', d.id::text, d.medicine_name, d.updated_at from public.donations d
      where d.status = 'available'
        and d.expiry_year * 12 + d.expiry_month
            < extract(year from now())::int * 12 + extract(month from now())::int + 3
    union all
    select 'pending_facilities', f.id::text, f.name, f.created_at from public.facilities f where f.status = 'pending'
    union all
    select 'pending_professionals', pr.user_id::text, pr.full_name, pr.created_at from public.professionals pr
      join public.profiles p on p.id = pr.user_id where not pr.verified and p.account_status = 'pending'
    union all
    select 'open_feedback', fb.id::text, fb.subject, fb.created_at from public.feedback fb where fb.status <> 'closed'
    union all
    select 'open_reports', rp.id::text, rp.reason, rp.created_at from public.reports rp
      where rp.status in ('open', 'investigating')
    union all
    select 'ban_requests', b.id::text, left(b.reason, 120), b.created_at from public.ban_requests b where b.status = 'pending'
    union all
    select 'deletion_requests', p.id::text, p.display_name, p.deletion_requested_at from public.profiles p
      where p.deletion_requested_at is not null
    union all
    select 'push_failures', n.id::text, n.type, n.created_at from public.notifications n
      where n.push_sent_at is null and n.created_at between now() - interval '24 hours' and now() - interval '15 minutes'
  ), ranked as (
    select q.*, count(*) over (partition by key) as total,
           row_number() over (partition by key order by at) as rn
    from q
  )
  select coalesce(jsonb_object_agg(key, jsonb_build_object('count', total, 'items', items)), '{}'::jsonb)
    into v
  from (select key, max(total) as total,
               jsonb_agg(jsonb_build_object('id', id, 'title', title, 'at', at) order by at)
                 filter (where rn <= 5) as items
        from ranked group by key) g;

  return jsonb_build_object('queues', v, 'generated_at', now());
end $$;

-- -----------------------------------------------------------------------------
-- 7. Super admin
-- -----------------------------------------------------------------------------
-- admin_set_user: same signature and rules as before, plus: granting or
-- removing the admin role, or changing another admin, needs a super admin.
create or replace function public.admin_set_user(p_user_id uuid, p_role public.user_role, p_status public.account_status,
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

  if (u.role = 'admin' or p_role = 'admin') and not private.is_super_admin() then
    raise exception 'منح صلاحية المدير أو تعديل حساب مدير متاح للمدير الرئيسي فقط' using errcode = '42501';
  end if;
  if u.is_super_admin and (p_role <> 'admin' or p_status <> 'active') then
    raise exception 'أزل صفة المدير الرئيسي عن هذا الحساب أولًا' using errcode = '42501';
  end if;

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

-- The super admin flag changes only through admin_set_super_admin() or
-- private.bootstrap_super_admin(), which set hayat.super_admin for their own
-- statement. Any other writer (a future RPC, the SQL editor by mistake, a
-- service-role script) is refused. A super admin also stays an active admin:
-- no path (ban, role change, suspension) can disable the account while it
-- carries the flag; remove the flag first.
create function private.guard_super_admin() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.is_super_admin is distinct from (case when tg_op = 'INSERT' then false else old.is_super_admin end)
     and coalesce(current_setting('hayat.super_admin', true), '') <> 'on' then
    raise exception 'صفة المدير الرئيسي تُمنح أو تُزال من خلال admin_set_super_admin فقط' using errcode = '42501';
  end if;
  if new.is_super_admin and (new.role <> 'admin' or new.account_status <> 'active') then
    raise exception 'أزل صفة المدير الرئيسي عن هذا الحساب أولًا' using errcode = '42501';
  end if;
  return new;
end $$;
create trigger guard_super_admin before insert or update on public.profiles
  for each row execute function private.guard_super_admin();

create function public.admin_set_super_admin(p_user_id uuid, p_on boolean, p_reason text) returns void
language plpgsql security definer set search_path = '' as $$
declare u public.profiles%rowtype;
begin
  if not private.is_super_admin() then
    raise exception 'هذه العملية للمدير الرئيسي فقط' using errcode = '42501';
  end if;
  if p_on is null then
    raise exception 'حدد منح الصفة أو إزالتها' using errcode = '22023';
  end if;
  perform private.check_text(p_reason, 3, 500, 'السبب');
  select * into u from public.profiles where id = p_user_id for update;
  if not found then raise exception 'المستخدم غير موجود' using errcode = 'P0002'; end if;
  if p_on and (u.role <> 'admin' or u.account_status <> 'active') then
    raise exception 'المدير الرئيسي يجب أن يكون مديرًا مفعّلًا' using errcode = '22023';
  end if;
  if not p_on and u.is_super_admin
     and (select count(*) from public.profiles p where p.is_super_admin and p.account_status = 'active') <= 1 then
    raise exception 'لا يمكن إزالة آخر مدير رئيسي' using errcode = '42501';
  end if;
  perform set_config('hayat.super_admin', 'on', true);
  update public.profiles set is_super_admin = p_on where id = p_user_id;
  perform set_config('hayat.super_admin', '', true);
  perform private.audit(case when p_on then 'user.super_admin_on' else 'user.super_admin_off' end,
                        'user', p_user_id::text, p_reason);
end $$;

-- Bootstrap: the OWNER names the first super admin explicitly, once, from the
-- Supabase SQL editor (role postgres). Not callable by any app user:
-- schema private is not exposed by the API and EXECUTE is revoked from anon,
-- authenticated and service_role below. Both the profile id and its sign-in
-- email must be given and must match, so a typo cannot promote someone else.
-- Refused once any super admin exists: further ones are granted by a super
-- admin through admin_set_super_admin (audited, from the panel).
create function private.bootstrap_super_admin(p_user_id uuid, p_confirm_email text) returns text
language plpgsql security definer set search_path = '' as $$
declare v_email text; v_name text;
begin
  if exists (select 1 from public.profiles p where p.is_super_admin) then
    raise exception 'يوجد مدير رئيسي بالفعل؛ أي مدير رئيسي آخر يُمنح من لوحة الإدارة' using errcode = '42501';
  end if;
  select u.email into v_email from auth.users u where u.id = p_user_id;
  if v_email is null or lower(btrim(v_email)) <> lower(btrim(coalesce(p_confirm_email, ''))) then
    raise exception 'المعرّف والبريد لا يخصان نفس الحساب' using errcode = '22023';
  end if;
  select p.display_name into v_name from public.profiles p
  where p.id = p_user_id and p.role = 'admin' and p.account_status = 'active';
  if not found then
    raise exception 'الحساب يجب أن يكون مديرًا مفعّلًا قبل أن يصبح مديرًا رئيسيًا' using errcode = '22023';
  end if;
  perform set_config('hayat.super_admin', 'on', true);
  update public.profiles set is_super_admin = true where id = p_user_id;
  perform set_config('hayat.super_admin', '', true);
  perform private.audit('user.super_admin_on', 'user', p_user_id::text, 'bootstrap: owner set from SQL editor');
  return coalesce(v_name, '') || ' <' || v_email || '>';
end $$;
revoke all on function private.bootstrap_super_admin(uuid, text) from public, anon, authenticated, service_role;

-- -----------------------------------------------------------------------------
-- 8. Backfill catalog quantities and function privileges
-- -----------------------------------------------------------------------------
update public.catalog c set available_quantity = private.donation_free_qty(c.donation_id)
where c.available_quantity is null;

revoke all on function
  private.is_super_admin(), private.norm(text), private.donation_free_qty(uuid), private.not_expired(int, int),
  private.match_kind(public.requests, public.donations), private.sync_catalog_qty(uuid),
  private.catalog_fill_qty(), private.guard_reservation(), private.guard_reserved_donation(),
  private.consume_stock(public.requests), private.release_stock(uuid, text), private.request_stock_follow(),
  private.guard_super_admin()
from public, anon, authenticated;

revoke all on function
  public.staff_match_candidates(uuid, int), public.staff_reserve_stock(uuid, uuid, int, text),
  public.staff_release_reservation(uuid, text), public.admin_operations_center(),
  public.admin_set_super_admin(uuid, boolean, text)
from public, anon;
grant execute on function
  public.staff_match_candidates(uuid, int), public.staff_reserve_stock(uuid, uuid, int, text),
  public.staff_release_reservation(uuid, text), public.admin_operations_center(),
  public.admin_set_super_admin(uuid, boolean, text)
to authenticated;

commit;

-- =============================================================================
-- After running (once), in the Supabase SQL editor:
--   1. Find the owner's account and check the name:
--        select p.id, p.display_name, u.email from public.profiles p
--        join auth.users u on u.id = p.id where p.role = 'admin' and p.account_status = 'active';
--   2. Promote it, giving both its id and its email:
--        select private.bootstrap_super_admin('<OWNER_PROFILE_ID>', '<owner@email>');
--   3. Check: select id, display_name from public.profiles where is_super_admin;  -- exactly one row
-- Until step 2 nobody can grant or remove the admin role (existing admins keep
-- working normally).
-- =============================================================================
