<?php
// App content (pages, FAQ/guide, contact info), audit log and platform settings.
declare(strict_types=1);

const APP_TEXT_KEYS = ['app_name_ar', 'app_name_en', 'tagline_ar', 'tagline_en', 'primary_color', 'accent_color',
    'default_language', 'android_url', 'ios_url', 'instagram', 'twitter', 'tiktok', 'youtube', 'linkedin', 'telegram',
    'hotline', 'share_message_ar', 'share_message_en', 'latest_version', 'min_version', 'update_message_ar',
    'update_message_en', 'maintenance_message_ar', 'maintenance_message_en', 'announcement_tone', 'announcement_ar',
    'announcement_en', 'announcement_url'];
const APP_BOOL_KEYS = ['force_update', 'maintenance_mode', 'registration_enabled', 'donations_enabled',
    'requests_enabled', 'announcement_enabled', 'dark_mode_enabled', 'large_text_enabled'];

/** The app_config row, or null when the migration has not been applied yet. */
function load_app_config(bool $anon = false): ?array
{
    try {
        if ($anon) {
            $rows = sb_http('GET', '/rest/v1/app_config?select=*&limit=1')[1];
            return is_array($rows) ? ($rows[0] ?? null) : null;
        }
        return db_one('app_config', 'select=*');
    } catch (SupabaseError) {
        return null;
    }
}

function logo_url(?array $app): ?string
{
    return !empty($app['logo_path']) ? public_url('branding', 'logo') . '?v=' . (int) $app['logo_version'] : null;
}

return function (Router $r): void {
    $r->get('/content', function () {
        require_admin();
        $q = db_parallel([
            'pages'   => ['app_pages', 'select=*&order=slug'],
            'help'    => ['help_items', 'select=*&order=kind,sort_order,created_at'],
            'contact' => ['contact_info', 'select=*&limit=1'],
        ]);
        send_json(['pages' => $q['pages']['rows'], 'help' => $q['help']['rows'], 'contact' => $q['contact']['rows'][0] ?? null]);
    });

    $r->post('/content/page', function () {
        if (!enum_ok('page_slug', in_str('slug'))) json_error('صفحة غير معروفة.');
        admin_act(fn () => rpc('admin_save_page', [
            'p_slug' => in_str('slug'), 'p_title_ar' => in_str('title_ar'), 'p_body_ar' => in_str('body_ar'),
            'p_title_en' => in_str('title_en'), 'p_body_en' => in_str('body_en'),
        ]), 'تم حفظ الصفحة.');
    });

    $r->post('/content/help', fn () => admin_act(fn () => rpc('admin_save_help_item', [
        'p_id' => opt_uuid(in_str('id')), 'p_kind' => in_str('kind'),
        'p_title_ar' => in_str('title_ar'), 'p_body_ar' => in_str('body_ar'),
        'p_title_en' => in_str('title_en'), 'p_body_en' => in_str('body_en'),
        'p_sort_order' => (int) in_str('sort_order', '0'), 'p_published' => in_bool('published'),
    ]), 'تم الحفظ.'));

    $r->post('/content/help/{id}/delete', fn (string $id) => admin_act(
        fn () => rpc('admin_delete_help_item', ['p_id' => $id]), 'تم الحذف.'));

    $r->post('/content/contact', function () {
        $v = fn (string $k) => in_str($k) ?: null;
        admin_act(fn () => rpc('admin_save_contact_info', [
            'p_email' => $v('email'), 'p_phone' => $v('phone'), 'p_whatsapp' => $v('whatsapp'),
            'p_address_ar' => $v('address_ar'), 'p_address_en' => $v('address_en'),
            'p_working_hours_ar' => $v('working_hours_ar'), 'p_working_hours_en' => $v('working_hours_en'),
            'p_website' => $v('website'), 'p_facebook' => $v('facebook'),
        ]), 'تم حفظ بيانات التواصل.');
    });

    // ---------------------------------------------------------------- audit
    $r->get('/audit', function () {
        require_admin();
        [$size, $offset, $page] = paging(40);
        $f = ['select=*'];
        if (($v = qs('target')) !== '' && enum_ok('audit_target', $v)) $f[] = 'target_type=eq.' . $v;
        if (($v = qs('action')) !== '' && preg_match('/^[a-z_.]{2,60}$/', $v)) $f[] = 'action=ilike.' . rawurlencode("*$v*");
        if (($v = qs('after')) !== '' && ctype_digit($v)) $f[] = 'id=gt.' . $v;
        $f[] = "order=id.desc&limit=$size&offset=$offset";
        $total = 0;
        $rows = db_select('audit_logs', implode('&', $f), $total);
        $names = names_for(array_column($rows, 'actor_id'));
        foreach ($rows as &$row) $row['actor_name'] = $names[$row['actor_id']]['name'] ?? null;
        unset($row);
        send_json(paged($rows, $total, $page, $size));
    });

    // ------------------------------------------------------------- settings
    $r->get('/settings', function () {
        require_admin();
        $s = db_one('platform_settings', 'select=*');
        $factors = array_values(array_filter(auth_user(current_token())['factors'] ?? [],
            fn ($f) => ($f['status'] ?? '') === 'verified'));
        $app = load_app_config();
        send_json(['settings' => $s, 'mfa_enrolled' => (bool) $factors, 'aal' => $_SESSION['aal'] ?? 'aal1',
                   'email' => $_SESSION['email'] ?? '',
                   'app' => $app, 'app_ready' => $app !== null, 'logo_url' => logo_url($app),
                   'contact' => (function () { try { return db_one('contact_info', 'select=*'); } catch (SupabaseError) { return null; } })()]);
    });

    // Name, logo and colors for the login screen and the sidebar (public: no secrets in app_config).
    $r->get('/branding', function () {
        $app = load_app_config(true);
        send_json([
            'name' => $app['app_name_ar'] ?? 'حياة لغيرك',
            'name_en' => $app['app_name_en'] ?? 'Life for Others',
            'tagline' => $app['tagline_ar'] ?? null,
            'primary' => $app['primary_color'] ?? '#116B4D',
            'accent' => $app['accent_color'] ?? '#F4C96B',
            'logo_url' => logo_url($app),
        ]);
    });

    $r->post('/settings/app', function () {
        require_admin();
        $b = body();
        $in = [];
        foreach (APP_TEXT_KEYS as $k) if (array_key_exists($k, $b)) $in[$k] = is_scalar($b[$k]) ? trim((string) $b[$k]) : '';
        foreach (APP_BOOL_KEYS as $k) if (array_key_exists($k, $b)) $in[$k] = filter_var($b[$k], FILTER_VALIDATE_BOOLEAN);
        if (array_key_exists('avg_box_value_egp', $b)) {
            $v = filter_var($b['avg_box_value_egp'], FILTER_VALIDATE_INT);
            if ($v === false || $v < 0 || $v > 100000) json_error('متوسط سعر العلبة رقم من 0 إلى 100000.');
            $in['avg_box_value_egp'] = $v;
        }

        // Friendly Arabic messages before the database constraints say it in English.
        foreach (['primary_color' => 'اللون الأساسي', 'accent_color' => 'اللون الثانوي'] as $k => $l) {
            if (isset($in[$k]) && !preg_match('/^#[0-9A-Fa-f]{6}$/', $in[$k])) json_error("$l يجب أن يكون بصيغة ‎#RRGGBB.");
        }
        foreach (['android_url' => 'رابط Google Play', 'ios_url' => 'رابط App Store', 'instagram' => 'Instagram',
                  'twitter' => 'X (Twitter)', 'tiktok' => 'TikTok', 'youtube' => 'YouTube', 'linkedin' => 'LinkedIn',
                  'telegram' => 'Telegram', 'announcement_url' => 'رابط الإعلان'] as $k => $l) {
            if (($in[$k] ?? '') !== '' && (!str_starts_with($in[$k], 'https://') || strlen($in[$k]) > 300
                || !filter_var($in[$k], FILTER_VALIDATE_URL))) json_error("$l يجب أن يكون رابطًا كاملًا يبدأ بـ https://");
        }
        foreach (['latest_version' => 'أحدث إصدار', 'min_version' => 'أقل إصدار مسموح'] as $k => $l) {
            if (($in[$k] ?? '') !== '' && !preg_match('/^\d+(\.\d+){0,3}$/', $in[$k])) json_error("$l يجب أن يكون مثل 1.2.0");
        }
        if (($in['hotline'] ?? '') !== '' && !preg_match('/^\+?[0-9 ]{3,20}$/', $in['hotline'])) json_error('رقم الخط الساخن غير صالح.');
        if (isset($in['default_language']) && !in_array($in['default_language'], ['ar', 'en'], true)) json_error('لغة غير مدعومة.');
        if (isset($in['announcement_tone']) && !in_array($in['announcement_tone'], ['info', 'success', 'warning', 'danger'], true)) json_error('نوع إعلان غير معروف.');
        foreach (['app_name_ar', 'app_name_en'] as $k) {
            if (isset($in[$k]) && (mb_strlen($in[$k]) < 2 || mb_strlen($in[$k]) > 40)) json_error('اسم التطبيق بين 2 و 40 حرفًا.');
        }
        act(fn () => rpc('admin_save_app_config', ['p' => (object) $in]), 'تم حفظ إعدادات التطبيق.');
    });

    $r->post('/settings/logo', function () {
        require_admin();
        $data = (string) (body()['data'] ?? '');
        if (!preg_match('~^data:image/(png|jpeg|webp);base64,([A-Za-z0-9+/=]+)$~', $data, $m)) json_error('اختر صورة PNG أو JPG أو WEBP.');
        $bytes = base64_decode($m[2], true);
        if ($bytes === false || strlen($bytes) < 64) json_error('الصورة غير صالحة.');
        if (strlen($bytes) > 1048576) json_error('حجم الشعار يجب ألا يتجاوز 1 ميجابايت.');
        // Trust the bytes, not the label.
        $mime = match (true) {
            str_starts_with($bytes, "\x89PNG\r\n\x1a\n") => 'image/png',
            str_starts_with($bytes, "\xFF\xD8\xFF") => 'image/jpeg',
            str_starts_with($bytes, 'RIFF') && substr($bytes, 8, 4) === 'WEBP' => 'image/webp',
            default => json_error('نوع الصورة غير مدعوم.'),
        };
        act(function () use ($bytes, $mime) {
            storage_put('branding', 'logo', $bytes, $mime);
            rpc('admin_set_logo', ['p_present' => true]);
            return ['logo_url' => logo_url(load_app_config())];
        }, 'تم تحديث الشعار.');
    });

    $r->post('/settings/logo/remove', function () {
        require_admin();
        act(function () {
            try { storage_delete('branding', ['logo']); } catch (SupabaseError) { /* already gone */ }
            rpc('admin_set_logo', ['p_present' => false]);
        }, 'تمت إزالة الشعار.');
    });

    $r->post('/settings', function () {
        require_admin();
        $current = db_one('platform_settings', 'select=require_admin_mfa');
        $mfa = in_bool('require_admin_mfa');
        // Only a session verified with MFA may change the MFA requirement.
        if (($_SESSION['aal'] ?? '') !== 'aal2') $mfa = (bool) ($current['require_admin_mfa'] ?? false);
        act(function () use ($mfa) {
            rpc('admin_update_settings', [
                'p_dispensing_enabled' => in_bool('dispensing_enabled'),
                'p_require_admin_mfa' => $mfa, 'p_reason' => in_str('reason'),
            ]);
            $_SESSION['checked_at'] = 0;
        }, 'تم حفظ الإعدادات.');
    });
};
