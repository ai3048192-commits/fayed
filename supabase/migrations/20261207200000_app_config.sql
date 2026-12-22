-- =============================================================================
-- FAYED — إعدادات التطبيق العامة (يعدّلها المدير من لوحة التحكم › الإعدادات)
--
--  app_config (صف واحد، يقرأه أي أحد حتى قبل تسجيل الدخول — لا أسرار فيه):
--    الهوية      : اسم التطبيق، الشعار، الألوان، الوصف المختصر
--    الروابط     : متجر Google Play و App Store، الشبكات الاجتماعية، رسالة المشاركة
--    التحديثات   : أحدث إصدار، أقل إصدار مسموح، إلزام التحديث
--    التشغيل     : وضع الصيانة، إيقاف التسجيل / التبرعات / الطلبات مؤقتًا
--    الإعلان     : شريط إعلان يظهر أعلى التطبيق
--
--  branding (bucket عام للقراءة): الشعار branding/logo — الكتابة للمدير فقط.
--  التعديل عبر admin_save_app_config و admin_set_logo فقط، وكلاهما يكتب سجل التدقيق.
--  شغّل هذا الملف مرة واحدة بعد الملفات السابقة.
-- =============================================================================
begin;

create table public.app_config (
  id                     boolean primary key default true check (id),
  -- identity
  app_name_ar            text not null default 'فايض' check (char_length(app_name_ar) between 2 and 40),
  app_name_en            text not null default 'FAYED' check (char_length(app_name_en) between 2 and 40),
  tagline_ar             text check (tagline_ar is null or char_length(tagline_ar) <= 120),
  tagline_en             text check (tagline_en is null or char_length(tagline_en) <= 120),
  logo_path              text check (logo_path is null or logo_path = 'logo'),
  logo_version           int  not null default 0,
  primary_color          text not null default '#116B4D' check (primary_color ~ '^#[0-9A-Fa-f]{6}$'),
  accent_color           text not null default '#F4C96B' check (accent_color ~ '^#[0-9A-Fa-f]{6}$'),
  default_language       text not null default 'ar' check (default_language in ('ar', 'en')),
  -- links
  android_url            text check (android_url is null or (char_length(android_url) <= 300 and android_url ~ '^https://')),
  ios_url                text check (ios_url is null or (char_length(ios_url) <= 300 and ios_url ~ '^https://')),
  instagram              text check (instagram is null or (char_length(instagram) <= 300 and instagram ~ '^https://')),
  twitter                text check (twitter is null or (char_length(twitter) <= 300 and twitter ~ '^https://')),
  tiktok                 text check (tiktok is null or (char_length(tiktok) <= 300 and tiktok ~ '^https://')),
  youtube                text check (youtube is null or (char_length(youtube) <= 300 and youtube ~ '^https://')),
  linkedin               text check (linkedin is null or (char_length(linkedin) <= 300 and linkedin ~ '^https://')),
  telegram               text check (telegram is null or (char_length(telegram) <= 300 and telegram ~ '^https://')),
  hotline                text check (hotline is null or hotline ~ '^\+?[0-9 ]{3,20}$'),
  share_message_ar       text check (share_message_ar is null or char_length(share_message_ar) <= 500),
  share_message_en       text check (share_message_en is null or char_length(share_message_en) <= 500),
  -- versions
  latest_version         text check (latest_version is null or latest_version ~ '^[0-9]+(\.[0-9]+){0,3}$'),
  min_version            text check (min_version is null or min_version ~ '^[0-9]+(\.[0-9]+){0,3}$'),
  force_update           boolean not null default false,
  update_message_ar      text check (update_message_ar is null or char_length(update_message_ar) <= 300),
  update_message_en      text check (update_message_en is null or char_length(update_message_en) <= 300),
  -- operation
  maintenance_mode       boolean not null default false,
  maintenance_message_ar text check (maintenance_message_ar is null or char_length(maintenance_message_ar) <= 500),
  maintenance_message_en text check (maintenance_message_en is null or char_length(maintenance_message_en) <= 500),
  registration_enabled   boolean not null default true,
  donations_enabled      boolean not null default true,
  requests_enabled       boolean not null default true,
  -- announcement banner
  announcement_enabled   boolean not null default false,
  announcement_tone      text not null default 'info' check (announcement_tone in ('info', 'success', 'warning', 'danger')),
  announcement_ar        text check (announcement_ar is null or char_length(announcement_ar) <= 300),
  announcement_en        text check (announcement_en is null or char_length(announcement_en) <= 300),
  announcement_url       text check (announcement_url is null or (char_length(announcement_url) <= 300 and announcement_url ~ '^https://')),
  updated_at             timestamptz not null default now(),
  updated_by             uuid references public.profiles (id) on delete set null
);
insert into public.app_config (id) values (true);

alter table public.app_config enable row level security;
create policy app_config_read on public.app_config for select to anon, authenticated using (true);
revoke all on public.app_config from anon, authenticated;
grant select on public.app_config to anon, authenticated;

-- -----------------------------------------------------------------------------
-- RPCs (admin only)
-- -----------------------------------------------------------------------------
create function public.admin_save_app_config(p jsonb)
returns void language plpgsql security definer set search_path = '' as $$
declare
  -- every text column the admin may set ('' clears it)
  v_text text[] := array['tagline_ar', 'tagline_en', 'android_url', 'ios_url', 'instagram', 'twitter', 'tiktok',
    'youtube', 'linkedin', 'telegram', 'hotline', 'share_message_ar', 'share_message_en', 'latest_version',
    'min_version', 'update_message_ar', 'update_message_en', 'maintenance_message_ar', 'maintenance_message_en',
    'announcement_ar', 'announcement_en', 'announcement_url'];
  v_bool text[] := array['force_update', 'maintenance_mode', 'registration_enabled', 'donations_enabled',
    'requests_enabled', 'announcement_enabled'];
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

-- Called after the dashboard uploads branding/logo (or with null to remove it).
create function public.admin_set_logo(p_present boolean)
returns void language plpgsql security definer set search_path = '' as $$
begin
  perform private.require_admin();
  update public.app_config set
    logo_path = case when p_present then 'logo' else null end,
    logo_version = logo_version + 1,
    updated_at = now(), updated_by = auth.uid()
  where id;
  perform private.audit(case when p_present then 'settings.logo' else 'settings.logo_removed' end,
                        'settings', 'app_config', null);
end $$;

revoke all on function public.admin_save_app_config(jsonb), public.admin_set_logo(boolean) from public, anon;
grant execute on function public.admin_save_app_config(jsonb), public.admin_set_logo(boolean) to authenticated;

-- -----------------------------------------------------------------------------
-- Storage: branding/logo — public read (the app shows it before sign-in), admin write.
-- -----------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('branding', 'branding', true, 1048576, array['image/png', 'image/jpeg', 'image/webp'])
on conflict (id) do update set public = true,
  file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

create policy branding_read on storage.objects for select to authenticated
  using (bucket_id = 'branding' and (select private.is_admin()));
create policy branding_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'branding' and name = 'logo' and (select private.is_admin()));
create policy branding_update on storage.objects for update to authenticated
  using (bucket_id = 'branding' and (select private.is_admin()))
  with check (bucket_id = 'branding' and name = 'logo' and (select private.is_admin()));
create policy branding_delete on storage.objects for delete to authenticated
  using (bucket_id = 'branding' and (select private.is_admin()));

-- -----------------------------------------------------------------------------
-- Realtime: the app can react to maintenance / announcement changes live.
-- -----------------------------------------------------------------------------
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (select 1 from pg_publication_tables
                     where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'app_config') then
    alter publication supabase_realtime add table public.app_config;
  end if;
end $$;

commit;
