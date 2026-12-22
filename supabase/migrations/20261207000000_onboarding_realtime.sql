-- =============================================================================
-- FAYED — onboarding + realtime (runs after 20261206000000_fayed_schema.sql)
-- آمن لإعادة التشغيل: لا يفشل لو اتنفّذ قبل كده.
-- =============================================================================
begin;

-- 1) onboarded: الحسابات الموجودة تعتبر مكتملة، والجديدة تبدأ غير مكتملة.
do $$
begin
  if not exists (select 1 from information_schema.columns
                 where table_schema = 'public' and table_name = 'profiles' and column_name = 'onboarded') then
    alter table public.profiles add column onboarded boolean not null default true;
  end if;
end $$;
alter table public.profiles alter column onboarded set default false;
-- العميل لا يغيّر onboarded مباشرة (صلاحيات التعديل على أعمدة محددة فقط في الملف الأول).

-- 2) خطوة الإكمال لمرة واحدة: الاسم، نوع الحساب، المحافظة، اللغة.
create or replace function public.complete_profile(p_display_name text, p_role public.user_role,
                                                   p_governorate text, p_locale text)
returns void
language plpgsql security definer set search_path = '' as $$
declare v_done boolean;
begin
  if auth.uid() is null then raise exception 'غير مسجل' using errcode = '42501'; end if;
  select p.onboarded into v_done from public.profiles p where p.id = auth.uid() for update;
  if v_done is null then raise exception 'الحساب غير موجود' using errcode = '42501'; end if;
  if v_done then raise exception 'تم إكمال الملف بالفعل' using errcode = '42501'; end if;
  if p_role is null or p_role not in ('donor', 'beneficiary', 'pharmacist', 'doctor', 'charity') then
    raise exception 'نوع الحساب غير صالح' using errcode = '22023';
  end if;
  perform private.check_text(p_display_name, 2, 80, 'الاسم');
  perform private.check_text(p_governorate, 2, 40, 'المحافظة');

  update public.profiles set
    display_name   = btrim(p_display_name),
    role           = p_role,
    governorate    = btrim(p_governorate),
    locale         = case when p_locale = 'en' then 'en' else 'ar' end,
    account_status = case when p_role in ('pharmacist', 'doctor', 'charity')
                          then 'pending'::public.account_status else 'active'::public.account_status end,
    onboarded      = true
  where id = auth.uid();
  perform private.audit('user.onboarded', 'user', auth.uid()::text, null);
end $$;

revoke all on function public.complete_profile(text, public.user_role, text, text) from public, anon;
grant execute on function public.complete_profile(text, public.user_role, text, text) to authenticated;

-- 3) Realtime للجداول التي يراقبها التطبيق (RLS تنطبق على كل مشترك).
do $$
declare t text;
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    foreach t in array array['profiles', 'requests', 'donations', 'catalog', 'facilities',
                             'platform_settings', 'professionals', 'reports'] loop
      if not exists (select 1 from pg_publication_tables
                     where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t) then
        execute format('alter publication supabase_realtime add table public.%I', t);
      end if;
    end loop;
  end if;
end $$;

commit;
