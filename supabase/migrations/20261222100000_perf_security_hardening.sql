-- =============================================================================
-- Performance & security hardening (FAYED_OPTIMIZATION_REPORT.md)
--
-- 1. RLS policies on requests / donations / catalog evaluated per row a
--    SECURITY DEFINER helper that itself queries profiles (staff_on,
--    is_facility_pharmacist, approved_facility). Postgres never inlines
--    SECURITY DEFINER functions, so a staff list of 200 rows ran ~1,000
--    sub-queries. The policies below keep the exact same rules but wrap every
--    caller-only check in (select ...), which Postgres runs once per query
--    (an InitPlan). Measured with supabase/tests/perf.bench.mjs.
-- 2. Indexes for the sort orders the app and the admin panel actually use.
-- 3. log_document_access(): an audit trail for staff/admin views of medical
--    files (prescriptions, donation photos, license documents).
--
-- Safe on live data: no table, column or row is dropped or rewritten.
-- Run after the previous migrations, once. Review before production
-- (CREATE INDEX takes a short write lock; on a large table run each index
-- with CREATE INDEX CONCURRENTLY from the SQL editor instead, outside a
-- transaction).
-- =============================================================================
begin;

-- -----------------------------------------------------------------------------
-- 1. RLS: same rules, evaluated once per query instead of once per row
-- -----------------------------------------------------------------------------

-- Approved facility ids, for the catalog policy (set-returning, run once).
create function private.approved_facility_ids() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select f.id from public.facilities f where f.status = 'approved'
$$;
revoke all on function private.approved_facility_ids() from public, anon;
grant execute on function private.approved_facility_ids() to authenticated;

-- requests: owner, admin, the assigned doctor, or pharmacist/charity of the
-- request's facility. Identical to private.staff_on(facility_id, assigned_doctor_id).
drop policy requests_select on public.requests;
create policy requests_select on public.requests for select to authenticated
  using (beneficiary_id = (select auth.uid())
         or (select private.is_admin())
         or (assigned_doctor_id = (select auth.uid()) and (select private.has_role('doctor')))
         or (facility_id = (select private.my_facility())
             and (select private.my_role()) in ('pharmacist', 'charity')));

-- donations: donor, admin, or the pharmacist of the drop-off facility.
-- Identical to private.is_facility_pharmacist(dropoff_facility_id).
drop policy donations_select on public.donations;
create policy donations_select on public.donations for select to authenticated
  using (donor_id = (select auth.uid())
         or (select private.is_admin())
         or (dropoff_facility_id = (select private.my_facility())
             and (select private.has_role('pharmacist'))));

-- catalog: active users, unexpired items of approved facilities.
drop policy catalog_select on public.catalog;
create policy catalog_select on public.catalog for select to authenticated
  using ((select private.is_active())
         and facility_id in (select private.approved_facility_ids())
         and expiry_year * 12 + expiry_month
             >= extract(year from now())::int * 12 + extract(month from now())::int);

-- -----------------------------------------------------------------------------
-- 2. Indexes matching real query shapes
-- -----------------------------------------------------------------------------
-- Staff lists sort by updated_at (mobile: forFacility / forDoctor / byStatus).
create index if not exists requests_facility_updated_idx on public.requests (facility_id, updated_at desc);
create index if not exists requests_doctor_updated_idx   on public.requests (assigned_doctor_id, updated_at desc)
  where assigned_doctor_id is not null;
create index if not exists requests_status_updated_idx   on public.requests (status, updated_at desc);
create index if not exists donations_facility_updated_idx on public.donations (dropoff_facility_id, updated_at desc);
-- Admin lists and reports page by created_at without a filter.
create index if not exists requests_created_idx  on public.requests (created_at desc);
create index if not exists donations_created_idx on public.donations (created_at desc);
-- Catalog: newest first, optionally per governorate.
create index if not exists catalog_listed_idx     on public.catalog (listed_at desc);
create index if not exists catalog_gov_listed_idx on public.catalog (governorate, listed_at desc);
-- my_impact(): requests that consumed a donor's box; invites per user.
create index if not exists requests_catalog_item_idx on public.requests (catalog_item_id)
  where catalog_item_id is not null;
create index if not exists profiles_invited_by_idx on public.profiles (invited_by)
  where invited_by is not null;

-- -----------------------------------------------------------------------------
-- 3. Audit trail for views of medical / identity documents
-- -----------------------------------------------------------------------------
-- p_kind: 'prescription' (p_ref = request id), 'donation_photo' (donation id),
--         'license' (user id of the professional).
-- The owner looking at their own file is not logged. Anyone else must already
-- be allowed to read the file; the same viewer + document is logged at most
-- once every 10 minutes so the audit log stays readable.
create function public.log_document_access(p_kind text, p_ref uuid, p_files int default 1)
returns void language plpgsql security definer set search_path = '' as $$
declare
  v_uid    uuid := auth.uid();
  v_target public.audit_target;
  v_owner  uuid;
  v_ok     boolean;
begin
  if v_uid is null then raise exception 'غير مسجل' using errcode = '42501'; end if;
  if p_ref is null then raise exception 'معرّف غير صالح' using errcode = '22023'; end if;

  if p_kind = 'prescription' then
    select r.beneficiary_id, private.staff_on(r.facility_id, r.assigned_doctor_id)
      into v_owner, v_ok from public.requests r where r.id = p_ref;
    v_target := 'request';
  elsif p_kind = 'donation_photo' then
    select d.donor_id, private.is_admin() or private.is_facility_pharmacist(d.dropoff_facility_id)
      into v_owner, v_ok from public.donations d where d.id = p_ref;
    v_target := 'donation';
  elsif p_kind = 'license' then
    select pr.user_id, private.is_admin()
      into v_owner, v_ok from public.professionals pr where pr.user_id = p_ref;
    v_target := 'professional';
  else
    raise exception 'نوع المستند غير صالح' using errcode = '22023';
  end if;

  if v_owner is null then raise exception 'غير موجود' using errcode = 'P0002'; end if;
  if v_owner = v_uid then return; end if;
  if not coalesce(v_ok, false) then raise exception 'غير مصرح' using errcode = '42501'; end if;

  if exists (select 1 from public.audit_logs a
             where a.actor_id = v_uid and a.created_at > now() - interval '10 minutes'
               and a.action = 'document.view' and a.target_type = v_target and a.target_id = p_ref::text) then
    return;
  end if;
  perform private.audit('document.view', v_target, p_ref::text, null,
                        jsonb_build_object('kind', p_kind, 'files', least(greatest(coalesce(p_files, 1), 0), 10)));
end $$;

revoke all on function public.log_document_access(text, uuid, int) from public, anon;
grant execute on function public.log_document_access(text, uuid, int) to authenticated;

commit;
