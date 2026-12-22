-- =============================================================================
-- FAYED — الإشعارات الجماعية (لوحة التحكم › إرسال إشعار)
--
--  المدير يرسل إشعارًا لكل المستخدمين، أو لأدوار معيّنة، أو لمحافظة معيّنة.
--  كل مستلم يحصل على صف في public.notifications (type = 'broadcast')،
--  فيظهر داخل التطبيق فورًا (Realtime) ويصل كإشعار Push عبر دالة send-push.
--
--  broadcasts            سجل ما أُرسل (يقرؤه المدير فقط)
--  admin_broadcast_count عدد المستلمين المتوقع قبل الإرسال
--  admin_send_broadcast  الإرسال — مدير فقط، مع حد للتكرار، ويكتب سجل التدقيق
--
--  شغّل هذا الملف مرة واحدة بعد الملفات السابقة.
-- =============================================================================
alter type public.audit_target add value if not exists 'broadcast';

begin;

create table public.broadcasts (
  id          uuid primary key default gen_random_uuid(),
  title       text not null check (char_length(title) between 2 and 120),
  body        text not null default '' check (char_length(body) <= 500),
  roles       public.user_role[],            -- null = كل الأدوار
  governorate text check (governorate is null or char_length(governorate) between 2 and 40),
  recipients  int  not null default 0,
  created_by  uuid references public.profiles (id) on delete set null,
  created_at  timestamptz not null default now()
);
create index on public.broadcasts (created_at desc);

alter table public.broadcasts enable row level security;
create policy broadcasts_admin_read on public.broadcasts for select to authenticated
  using ((select private.is_admin()));
revoke all on public.broadcasts from anon, authenticated;
grant select on public.broadcasts to authenticated;

-- Active accounts matching the audience. Empty/null roles = everyone.
create function private.broadcast_targets(p_roles public.user_role[], p_governorate text)
returns setof uuid language sql stable security definer set search_path = '' as $$
  select p.id from public.profiles p
  where p.account_status = 'active'
    and (p_roles is null or cardinality(p_roles) = 0 or p.role = any (p_roles))
    and (nullif(btrim(coalesce(p_governorate, '')), '') is null or p.governorate = btrim(p_governorate))
$$;

create function public.admin_broadcast_count(p_roles public.user_role[] default null, p_governorate text default null)
returns int language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.require_admin();
  return (select count(*)::int from private.broadcast_targets(p_roles, p_governorate));
end $$;

create function public.admin_send_broadcast(p_title text, p_body text,
                                            p_roles public.user_role[] default null,
                                            p_governorate text default null)
returns int language plpgsql security definer set search_path = '' as $$
declare
  v_title text := private.check_text(p_title, 2, 120, 'العنوان');
  v_body  text := coalesce(private.check_text(p_body, 1, 500, 'نص الإشعار', false), '');
  v_gov   text := private.check_text(p_governorate, 2, 40, 'المحافظة', false);
  v_roles public.user_role[] := case when cardinality(p_roles) > 0 then p_roles end;
  v_id    uuid;
  v_n     int;
begin
  perform private.require_admin();
  -- Guard against double clicks and floods: 1 per 30 seconds, 20 per day.
  if exists (select 1 from public.broadcasts b where b.created_at > now() - interval '30 seconds') then
    raise exception 'تم إرسال إشعار جماعي منذ لحظات. انتظر قليلًا ثم أعد المحاولة.' using errcode = 'P0001';
  end if;
  if (select count(*) from public.broadcasts b where b.created_at > now() - interval '24 hours') >= 20 then
    raise exception 'وصلت للحد الأقصى (20 إشعارًا جماعيًا في اليوم).' using errcode = 'P0001';
  end if;

  insert into public.broadcasts (title, body, roles, governorate, created_by)
  values (v_title, v_body, v_roles, v_gov, auth.uid())
  returning id into v_id;

  insert into public.notifications (user_id, type, title, body, ref_type, ref_id)
  select t, 'broadcast', v_title, v_body, null, null
  from private.broadcast_targets(v_roles, v_gov) t;
  get diagnostics v_n = row_count;

  update public.broadcasts set recipients = v_n where id = v_id;
  perform private.audit('broadcast.sent', 'broadcast', v_id::text, v_title,
    jsonb_build_object('recipients', v_n, 'roles', v_roles, 'governorate', v_gov));
  return v_n;
end $$;

revoke all on function public.admin_broadcast_count(public.user_role[], text),
                       public.admin_send_broadcast(text, text, public.user_role[], text) from public, anon;
grant execute on function public.admin_broadcast_count(public.user_role[], text),
                          public.admin_send_broadcast(text, text, public.user_role[], text) to authenticated;

commit;
