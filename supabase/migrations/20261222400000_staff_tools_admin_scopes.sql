-- =============================================================================
-- Staff tools, assistant admin scopes, "Our team" page
-- (docs/reports/HAYAT_PRE_DEPLOYMENT_CHECKLIST.md)
--
-- 1. Assistant admins: profiles.admin_scopes limits an admin to some areas.
--    NULL (every existing admin) = full admin, exactly as before. Only a super
--    admin sets scopes (admin_set_admin_scopes, audited). The high-risk admin
--    RPCs now call private.require_admin_scope('<area>') instead of
--    private.require_admin(); their bodies are otherwise untouched (rewritten
--    in place below from their live definition, and the migration aborts if a
--    definition is not exactly what was reviewed).
-- 2. staff_inventory(): the facility's stock, box by box (free / reserved /
--    handed over), for its pharmacist or charity staff, or an admin.
-- 3. staff_facility_report(): activity of one facility over N days.
-- 4. admin_facility_staff(): the people attached to a facility (admin).
-- 5. app_pages slug 'team' ("Our team"), editable from the panel.
--
-- Needs 20261222200000 (super admin, stock_reservations). Additive: no table,
-- column or row is dropped; no RPC signature changes.
-- =============================================================================
begin;

-- -----------------------------------------------------------------------------
-- 1. Assistant admin scopes
-- -----------------------------------------------------------------------------
create function private.admin_scope_names() returns text[]
language sql immutable set search_path = '' as $$
  select array['users', 'facilities', 'content', 'settings', 'broadcast', 'moderation', 'campaigns']::text[]
$$;

alter table public.profiles add column admin_scopes text[]
  check (admin_scopes is null or admin_scopes <@ array['users', 'facilities', 'content', 'settings',
                                                         'broadcast', 'moderation', 'campaigns']::text[]);

-- Changed only by admin_set_admin_scopes(); cleared when the account stops
-- being an admin, so a later re-promotion starts from a clean state.
create function private.guard_admin_scopes() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.admin_scopes is distinct from (case when tg_op = 'INSERT' then null else old.admin_scopes end)
     and coalesce(current_setting('hayat.admin_scopes', true), '') <> 'on' then
    raise exception 'صلاحيات المدير المساعد تُعدَّل من خلال admin_set_admin_scopes فقط' using errcode = '42501';
  end if;
  if new.role <> 'admin' then new.admin_scopes := null; end if;
  return new;
end $$;
create trigger guard_admin_scopes before insert or update on public.profiles
  for each row execute function private.guard_admin_scopes();

create function private.admin_scope_ok(p_scope text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles p
                 where p.id = auth.uid() and p.role = 'admin' and p.account_status = 'active'
                   and (p.is_super_admin or p.admin_scopes is null or p_scope = any (p.admin_scopes)))
$$;

create function private.require_admin_scope(p_scope text) returns void
language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.require_admin();
  if not private.admin_scope_ok(p_scope) then
    raise exception 'هذه العملية خارج صلاحياتك كمدير مساعد' using errcode = '42501';
  end if;
end $$;

create function public.admin_set_admin_scopes(p_user_id uuid, p_scopes text[], p_reason text) returns void
language plpgsql security definer set search_path = '' as $$
declare u public.profiles%rowtype; v text[];
begin
  if not private.is_super_admin() then
    raise exception 'هذه العملية للمدير الرئيسي فقط' using errcode = '42501';
  end if;
  perform private.check_text(p_reason, 3, 500, 'السبب');
  select * into u from public.profiles where id = p_user_id for update;
  if not found then raise exception 'المستخدم غير موجود' using errcode = 'P0002'; end if;
  if u.role <> 'admin' then
    raise exception 'الصلاحيات تُحدَّد للمدراء فقط' using errcode = '22023';
  end if;
  if u.is_super_admin then
    raise exception 'المدير الرئيسي له كل الصلاحيات' using errcode = '22023';
  end if;
  if p_scopes is not null then
    select coalesce(array_agg(distinct s order by s), '{}') into v from unnest(p_scopes) s where s is not null;
    if not v <@ private.admin_scope_names() then
      raise exception 'صلاحية غير معروفة' using errcode = '22023';
    end if;
  end if;
  perform set_config('hayat.admin_scopes', 'on', true);
  update public.profiles set admin_scopes = v where id = p_user_id;
  perform set_config('hayat.admin_scopes', '', true);
  perform private.audit('user.admin_scopes', 'user', p_user_id::text, p_reason,
                        jsonb_build_object('from', to_jsonb(u.admin_scopes), 'to', to_jsonb(v)));
end $$;

-- Scope the high-risk admin RPCs. Functions not listed (requests, donations,
-- statistics, reports, operations center, user search) stay open to every
-- admin: that is the assistant's daily work.
do $$
declare
  m     record;
  f     record;
  src   text;
  n     int;
  needle constant text := 'perform private.require_admin();';
begin
  for m in select * from (values
      ('admin_set_user', 'users'), ('admin_verify_professional', 'users'),
      ('admin_set_facility_status', 'facilities'),
      ('admin_update_settings', 'settings'), ('admin_save_app_config', 'settings'),
      ('admin_set_logo', 'settings'), ('admin_run_expiry_jobs', 'settings'),
      ('admin_save_page', 'content'), ('admin_save_help_item', 'content'),
      ('admin_delete_help_item', 'content'), ('admin_save_contact_info', 'content'),
      ('admin_send_broadcast', 'broadcast'),
      ('admin_ban_user', 'moderation'), ('admin_decide_ban', 'moderation'),
      ('admin_unban_email', 'moderation'), ('admin_resolve_report', 'moderation'),
      ('admin_reply_feedback', 'moderation'),
      ('admin_set_campaign_status', 'campaigns')) v(fn, scope)
  loop
    n := 0;
    for f in select p.oid from pg_proc p join pg_namespace s on s.oid = p.pronamespace
             where s.nspname = 'public' and p.proname = m.fn
    loop
      src := pg_get_functiondef(f.oid);
      if (char_length(src) - char_length(replace(src, needle, ''))) / char_length(needle) <> 1 then
        raise exception 'public.%: expected exactly one require_admin() call; review before scoping', m.fn;
      end if;
      execute replace(src, needle, format('perform private.require_admin_scope(%L);', m.scope));
      n := n + 1;
    end loop;
    if n = 0 then raise exception 'public.% not found', m.fn; end if;
  end loop;
end $$;

-- -----------------------------------------------------------------------------
-- 2. Facility the caller may look at
--    pharmacist / charity: their own facility (p_facility null or equal);
--    admin: the facility given.
-- -----------------------------------------------------------------------------
create function private.facility_scope(p_facility uuid) returns uuid
language plpgsql stable security definer set search_path = '' as $$
begin
  if private.is_admin() then
    if p_facility is null then raise exception 'اختر المنشأة' using errcode = '22023'; end if;
    if not exists (select 1 from public.facilities f where f.id = p_facility) then
      raise exception 'المنشأة غير موجودة' using errcode = 'P0002';
    end if;
    return p_facility;
  end if;
  if private.my_role() in ('pharmacist', 'charity') and private.my_facility() is not null
     and (p_facility is null or p_facility = private.my_facility()) then
    return private.my_facility();
  end if;
  raise exception 'غير مصرح' using errcode = '42501';
end $$;

-- -----------------------------------------------------------------------------
-- 3. Inventory: every donation of the facility that is (or will be) stock.
--    p_view: 'available' (default), 'incoming' (accepted / received, not yet
--    listed), 'expiring' (available, < 3 months left), 'all' (the three).
--    No donor data.
-- -----------------------------------------------------------------------------
create function public.staff_inventory(p_facility uuid default null, p_view text default 'available')
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  v_fac   uuid := private.facility_scope(p_facility);
  v_view  text := coalesce(nullif(p_view, ''), 'available');
  v_now   int  := extract(year from (now() at time zone 'Africa/Cairo'))::int * 12
                  + extract(month from (now() at time zone 'Africa/Cairo'))::int;
  v_items jsonb;
  v_tot   jsonb;
begin
  if v_view not in ('available', 'incoming', 'expiring', 'all') then
    raise exception 'عرض غير معروف' using errcode = '22023';
  end if;

  with d as (
    select d.*, (d.expiry_year * 12 + d.expiry_month) - v_now as months_left,
           coalesce((select sum(s.quantity) from public.stock_reservations s
                     where s.donation_id = d.id and s.status = 'reserved'), 0)::int as reserved,
           coalesce((select sum(s.quantity) from public.stock_reservations s
                     where s.donation_id = d.id and s.status = 'consumed'), 0)::int as consumed
    from public.donations d
    where d.dropoff_facility_id = v_fac
      and d.status in ('accepted', 'received', 'available')
  ), sel as (
    select * from d
    where case v_view
            when 'available' then status = 'available'
            when 'incoming'  then status in ('accepted', 'received')
            when 'expiring'  then status = 'available' and months_left < 3
            else true end
  )
  select coalesce(jsonb_agg(jsonb_build_object(
           'donation_id', s.id, 'status', s.status, 'medicine_name', s.medicine_name,
           'active_ingredient', s.active_ingredient, 'strength', s.strength, 'dosage_form', s.dosage_form,
           'category', s.category, 'batch_number', s.batch_number,
           'expiry_year', s.expiry_year, 'expiry_month', s.expiry_month, 'months_left', s.months_left,
           'expired', s.months_left < 0,
           'quantity', s.quantity, 'reserved', s.reserved, 'consumed', s.consumed,
           'free', greatest(s.quantity - s.reserved - s.consumed, 0),
           'reservations', (select coalesce(jsonb_agg(jsonb_build_object(
                               'request_id', x.request_id, 'quantity', x.quantity,
                               'match_kind', x.match_kind, 'reserved_at', x.reserved_at)
                               order by x.reserved_at), '[]'::jsonb)
                            from public.stock_reservations x where x.donation_id = s.id and x.status = 'reserved'),
           'updated_at', s.updated_at)
         order by s.expiry_year, s.expiry_month, s.medicine_name), '[]'::jsonb),
         jsonb_build_object('items', count(*),
                            'boxes', coalesce(sum(s.quantity - s.consumed), 0),
                            'free', coalesce(sum(greatest(s.quantity - s.reserved - s.consumed, 0)), 0),
                            'reserved', coalesce(sum(s.reserved), 0),
                            'expiring', count(*) filter (where s.status = 'available' and s.months_left < 3))
    into v_items, v_tot
  from sel s;

  return jsonb_build_object(
    'facility', (select jsonb_build_object('id', f.id, 'name', f.name, 'type', f.type, 'governorate', f.governorate)
                 from public.facilities f where f.id = v_fac),
    'view', v_view, 'totals', v_tot, 'items', v_items, 'generated_at', now());
end $$;

-- -----------------------------------------------------------------------------
-- 4. Facility report over the last p_days days (1..365).
-- -----------------------------------------------------------------------------
create function public.staff_facility_report(p_facility uuid default null, p_days int default 30)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  v_fac  uuid := private.facility_scope(p_facility);
  v_days int  := least(greatest(coalesce(p_days, 30), 1), 365);
  v_from timestamptz := now() - make_interval(days => least(greatest(coalesce(p_days, 30), 1), 365));
  v_don  jsonb;
  v_req  jsonb;
  v_stk  jsonb;
  v_ful  jsonb;
begin
  select jsonb_build_object(
           'received', count(*),
           'by_status', coalesce((select jsonb_object_agg(status, n) from (
               select d2.status, count(*) n from public.donations d2
               where d2.dropoff_facility_id = v_fac and d2.created_at >= v_from group by d2.status) t), '{}'::jsonb),
           'boxes_offered', coalesce(sum(d.quantity), 0))
    into v_don
  from public.donations d where d.dropoff_facility_id = v_fac and d.created_at >= v_from;

  select jsonb_build_object(
           'received', count(*),
           'by_status', coalesce((select jsonb_object_agg(status, n) from (
               select r2.status, count(*) n from public.requests r2
               where r2.facility_id = v_fac and r2.created_at >= v_from group by r2.status) t), '{}'::jsonb),
           'open_now', (select count(*) from public.requests r3 where r3.facility_id = v_fac
                        and r3.status not in ('fulfilled', 'rejected', 'cancelled')))
    into v_req
  from public.requests r where r.facility_id = v_fac and r.created_at >= v_from;

  -- Handovers in the period (QR or admin override), from the audit trail.
  select jsonb_build_object(
           'count', count(*),
           'avg_hours_from_request', round(coalesce(avg(extract(epoch from (a.created_at - r.created_at)) / 3600), 0)::numeric, 1))
    into v_ful
  from public.audit_logs a join public.requests r on r.id::text = a.target_id
  where a.action = 'request.fulfilled' and a.target_type = 'request'
    and r.facility_id = v_fac and a.created_at >= v_from;

  select jsonb_build_object(
           'boxes_handed_over', coalesce(sum(s.quantity) filter (where s.status = 'consumed' and s.closed_at >= v_from), 0),
           'substitutes_approved', count(*) filter (where s.match_kind = 'substitute' and s.reserved_at >= v_from),
           'reservations_released', count(*) filter (where s.status = 'released' and s.closed_at >= v_from),
           'reserved_now', coalesce(sum(s.quantity) filter (where s.status = 'reserved'), 0))
    into v_stk
  from public.stock_reservations s join public.donations d on d.id = s.donation_id
  where d.dropoff_facility_id = v_fac;

  return jsonb_build_object(
    'facility', (select jsonb_build_object('id', f.id, 'name', f.name, 'type', f.type) from public.facilities f where f.id = v_fac),
    'days', v_days, 'from', v_from, 'to', now(),
    'donations', v_don, 'requests', v_req, 'handovers', v_ful, 'stock', v_stk,
    'inventory', (public.staff_inventory(v_fac, 'available')) -> 'totals',
    'staff_active', (select count(*) from public.profiles p where p.facility_id = v_fac and p.account_status = 'active'));
end $$;

-- -----------------------------------------------------------------------------
-- 5. Facility staff (admin): who works there and how recently they acted.
-- -----------------------------------------------------------------------------
create function public.admin_facility_staff(p_facility uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.require_admin();
  if not exists (select 1 from public.facilities f where f.id = p_facility) then
    raise exception 'المنشأة غير موجودة' using errcode = 'P0002';
  end if;
  return (
    select coalesce(jsonb_agg(jsonb_build_object(
             'id', p.id, 'display_name', p.display_name, 'role', p.role, 'account_status', p.account_status,
             'verified', coalesce(pr.verified, false), 'license_number', pr.license_number,
             'joined_at', p.created_at,
             'last_action_at', (select max(a.created_at) from public.audit_logs a where a.actor_id = p.id),
             'actions_30d', (select count(*) from public.audit_logs a
                             where a.actor_id = p.id and a.created_at >= now() - interval '30 days'))
           order by p.account_status, p.display_name), '[]'::jsonb)
    from public.profiles p
    left join public.professionals pr on pr.user_id = p.id
    where p.facility_id = p_facility);
end $$;

-- -----------------------------------------------------------------------------
-- 6. "Our team" page (text written by the administration; no names seeded)
-- -----------------------------------------------------------------------------
do $$
declare c text;
begin
  for c in
    select con.conname from pg_constraint con
    where con.conrelid = 'public.app_pages'::regclass and con.contype = 'c'
      and pg_get_constraintdef(con.oid) like '%slug%'
  loop
    execute format('alter table public.app_pages drop constraint %I', c);
  end loop;
end $$;

alter table public.app_pages add constraint app_pages_slug_check
  check (slug in ('about_us', 'about_app', 'privacy', 'security', 'terms', 'medical',
                  'transparency', 'donation_policy', 'team'));

insert into public.app_pages (slug, title_ar, title_en, body_ar, body_en) values
('team', 'فريقنا', 'Our team', '', '')
on conflict (slug) do nothing;

-- -----------------------------------------------------------------------------
-- 7. Privileges
-- -----------------------------------------------------------------------------
revoke all on function
  private.admin_scope_names(), private.guard_admin_scopes(), private.admin_scope_ok(text),
  private.require_admin_scope(text), private.facility_scope(uuid)
from public, anon, authenticated;

revoke all on function
  public.admin_set_admin_scopes(uuid, text[], text), public.staff_inventory(uuid, text),
  public.staff_facility_report(uuid, int), public.admin_facility_staff(uuid)
from public, anon;
grant execute on function
  public.admin_set_admin_scopes(uuid, text[], text), public.staff_inventory(uuid, text),
  public.staff_facility_report(uuid, int), public.admin_facility_staff(uuid)
to authenticated;

commit;
