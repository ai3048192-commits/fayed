<?php
// Users, professional licenses and facilities.
declare(strict_types=1);

return function (Router $r): void {
    $r->get('/users', function () {
        require_admin();
        [$size, $offset, $page] = paging();
        $f = ['select=id,display_name,role,account_status,governorate,deletion_requested_at,created_at,avatar_version,'
            . 'facility:facilities(name),pro:professionals!professionals_user_id_fkey(verified)'];
        if (($v = qs('role')) !== '' && enum_ok('role', $v)) $f[] = 'role=eq.' . $v;
        if (($v = qs('status')) !== '' && enum_ok('account_status', $v)) $f[] = 'account_status=eq.' . $v;
        if (qs('deletion') === '1') $f[] = 'deletion_requested_at=not.is.null';
        if (($v = qs('q')) !== '') $f[] = 'display_name=ilike.' . ilike_term($v);
        $f[] = "order=created_at.desc&limit=$size&offset=$offset";
        $total = 0;
        $rows = db_select('profiles', implode('&', $f), $total);
        send_json(paged($rows, $total, $page, $size));
    });

    $r->get('/users/{id}', function (string $id) {
        $me = require_admin();
        $u = db_one('profiles', 'select=*,facility:facilities(id,name,type)&id=eq.' . $id);
        if (!$u) json_error('المستخدم غير موجود', 404);
        $q = db_parallel([
            'pro'   => ['professionals', 'select=*&user_id=eq.' . $id . '&limit=1'],
            'fac'   => ['facilities', 'select=id,name,type,governorate&status=eq.approved&order=name&limit=500'],
            'audit' => ['audit_logs', 'select=id,action,reason,actor_role,created_at&target_id=eq.' . $id . '&order=created_at.desc&limit=25'],
            'req'   => ['requests', 'select=id,medicine_name,status,created_at&beneficiary_id=eq.' . $id . '&order=created_at.desc&limit=5', true],
            'don'   => ['donations', 'select=id,medicine_name,status,created_at&donor_id=eq.' . $id . '&order=created_at.desc&limit=5', true],
        ]);
        $pro = $q['pro']['rows'][0] ?? null;
        $licenses = ($pro && $pro['license_files'] > 0)
            ? signed_urls('licenses', array_map(fn ($i) => "$id/$i", range(0, $pro['license_files'] - 1))) : [];
        log_document_access('license', $id, count($licenses));
        $email = null;
        try {
            foreach (rpc('admin_search_users', ['p_query' => $u['display_name']]) ?: [] as $row) {
                if ($row['id'] === $id) { $email = $row['email']; break; }
            }
        } catch (SupabaseError) { /* older database without the function */ }
        send_json([
            'user' => $u + ['email' => $email], 'pro' => $pro, 'licenses' => $licenses,
            'facilities' => $q['fac']['rows'], 'audit' => $q['audit']['rows'],
            'requests' => $q['req'], 'donations' => $q['don'], 'is_me' => $id === $me['id'],
        ]);
    });

    $r->post('/users/{id}/set', fn (string $id) => admin_act(fn () => rpc('admin_set_user', [
        'p_user_id' => $id, 'p_role' => in_str('role'), 'p_status' => in_str('status'),
        'p_facility_id' => opt_uuid(in_str('facility_id')), 'p_reason' => in_str('reason'),
    ]), 'تم تحديث الحساب.'));

    // Super admin only (checked again by the database).
    $r->post('/users/{id}/super-admin', fn (string $id) => admin_act(fn () => rpc('admin_set_super_admin', [
        'p_user_id' => $id, 'p_on' => in_bool('on'), 'p_reason' => in_str('reason'),
    ]), 'تم تحديث صلاحية المدير الرئيسي.'));

    // Assistant admin areas (super admin only; null = full admin).
    $r->post('/users/{id}/scopes', function (string $id) {
        require_admin();
        $raw = body()['scopes'] ?? null;
        if ($raw !== null && (!is_array($raw) || array_filter($raw, fn ($s) => !is_string($s)))) json_error('صلاحيات غير صالحة.');
        act(fn () => rpc('admin_set_admin_scopes', [
            'p_user_id' => $id, 'p_scopes' => $raw === null ? null : array_values($raw), 'p_reason' => in_str('reason'),
        ]), 'تم تحديث صلاحيات المدير.');
    });

    $r->post('/users/{id}/verify', fn (string $id) => admin_act(fn () => rpc('admin_verify_professional', [
        'p_user_id' => $id, 'p_verified' => in_bool('verified'), 'p_reason' => in_str('reason'),
    ]), 'تم تحديث حالة الترخيص.'));

    $r->post('/users/{id}/ban', fn (string $id) => admin_act(fn () => rpc('admin_ban_user', [
        'p_user_id' => $id, 'p_reason' => in_str('reason'),
    ]), 'تم حظر المستخدم وبريده الإلكتروني.'));

    // ------------------------------------------------------------ facilities
    $r->get('/facilities', function () {
        require_admin();
        [$size, $offset, $page] = paging(24);
        $f = ['select=*'];
        if (($v = qs('status')) !== '' && enum_ok('facility_status', $v)) $f[] = 'status=eq.' . $v;
        if (($v = qs('type')) !== '' && enum_ok('facility_type', $v)) $f[] = 'type=eq.' . $v;
        if (($v = qs('q')) !== '') $f[] = 'name=ilike.' . ilike_term($v);
        $f[] = "order=created_at.desc&limit=$size&offset=$offset";
        $total = 0;
        $rows = db_select('facilities', implode('&', $f), $total);
        $ids = array_column($rows, 'id');
        $staff = [];
        if ($ids) {
            foreach (db_select('profiles', 'select=facility_id&facility_id=in.(' . implode(',', $ids) . ')') as $p) {
                $staff[$p['facility_id']] = ($staff[$p['facility_id']] ?? 0) + 1;
            }
        }
        foreach ($rows as &$row) $row['staff'] = $staff[$row['id']] ?? 0;
        unset($row);
        send_json(paged($rows, $total, $page, $size));
    });

    // Facility staff, activity report and stock (20261222400000).
    $r->get('/facilities/{id}/staff', function (string $id) {
        require_admin();
        act(fn () => rpc('admin_facility_staff', ['p_facility' => $id]), '');
    });

    $r->get('/facilities/{id}/report', function (string $id) {
        require_admin();
        $days = max(1, min(365, (int) qs('days', '30')));
        act(fn () => rpc('staff_facility_report', ['p_facility' => $id, 'p_days' => $days]), '');
    });

    $r->get('/facilities/{id}/inventory', function (string $id) {
        require_admin();
        $view = qs('view', 'available');
        if (!in_array($view, ['available', 'incoming', 'expiring', 'all'], true)) $view = 'available';
        act(fn () => rpc('staff_inventory', ['p_facility' => $id, 'p_view' => $view]), '');
    });

    $r->post('/facilities/{id}/status', fn (string $id) => admin_act(fn () => rpc('admin_set_facility_status', [
        'p_id' => $id, 'p_status' => in_str('status'), 'p_reason' => in_str('reason'),
    ]), 'تم تحديث حالة المنشأة.'));

    $r->post('/facilities/{id}/location', function (string $id) {
        require_admin();
        $num = fn (string $k) => in_str($k) === '' ? null : (float) in_str($k);
        act(fn () => rpc('set_facility_location', [
            'p_id' => $id, 'p_latitude' => $num('latitude'), 'p_longitude' => $num('longitude'),
            'p_working_hours' => in_str('working_hours') ?: null,
        ]), 'تم حفظ الموقع ومواعيد العمل.');
    });
};
