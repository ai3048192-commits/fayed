-- =============================================================================
-- Rebrand: «فايض / FAYED» → «حياة لغيرك / Life for Others»
--
-- Safe on live data: no table, column or row is dropped. Only text that still
-- holds the old name changes; anything the admin already rewrote is kept.
-- Internal names (tables, functions, bucket ids, the fayed_* identifiers)
-- stay as they are on purpose.
-- =============================================================================

-- 1. App identity: new defaults, and the live row only if it still has the old name.
alter table public.app_config alter column app_name_ar set default 'حياة لغيرك';
alter table public.app_config alter column app_name_en set default 'Life for Others';

update public.app_config set app_name_ar = 'حياة لغيرك' where app_name_ar = 'فايض';
update public.app_config set app_name_en = 'Life for Others' where app_name_en in ('FAYED', 'Fayed');
update public.app_config
   set share_message_ar = replace(share_message_ar, 'فايض', 'حياة لغيرك')
 where share_message_ar like '%فايض%';
update public.app_config
   set share_message_en = replace(share_message_en, 'FAYED', 'Life for Others')
 where share_message_en like '%FAYED%';

-- 2. Content pages and help items seeded with the old name.
update public.app_pages
   set title_ar = replace(title_ar, 'فايض', 'حياة لغيرك'),
       body_ar  = replace(body_ar,  'فايض', 'حياة لغيرك'),
       title_en = replace(title_en, 'FAYED', 'Life for Others'),
       body_en  = replace(body_en,  'FAYED', 'Life for Others')
 where title_ar like '%فايض%' or body_ar like '%فايض%'
    or title_en like '%FAYED%' or body_en like '%FAYED%';

update public.help_items
   set title_ar = replace(title_ar, 'فايض', 'حياة لغيرك'),
       body_ar  = replace(body_ar,  'فايض', 'حياة لغيرك'),
       title_en = replace(title_en, 'FAYED', 'Life for Others'),
       body_en  = replace(body_en,  'FAYED', 'Life for Others')
 where title_ar like '%فايض%' or body_ar like '%فايض%'
    or title_en like '%FAYED%' or body_en like '%FAYED%';

-- 3. Sign-up guard message (same logic as before, new name only).
create or replace function private.block_banned_email() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.email is not null and private.email_banned(new.email) then
    raise exception 'هذا البريد الإلكتروني محظور من التسجيل في حياة لغيرك' using errcode = '42501';
  end if;
  return new;
end $$;
