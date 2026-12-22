<?php
// Bulk notifications: send one notification to every user, some roles, or one governorate.
// The database (admin_send_broadcast) re-checks the admin role, rate-limits and audits;
// each recipient gets a row in notifications, which the send-push function delivers by FCM.
declare(strict_types=1);

/** Validated audience from the request body: [roles|null, governorate|null]. */
function broadcast_audience(): array
{
    $roles = body()['roles'] ?? [];
    if (!is_array($roles)) json_error('الفئات غير صالحة.');
    $roles = array_values(array_unique(array_map('strval', $roles)));
    foreach ($roles as $r) if (!enum_ok('role', $r)) json_error('فئة غير معروفة.');
    $gov = in_str('governorate');
    if ($gov !== '' && mb_strlen($gov) > 40) json_error('المحافظة غير صالحة.');
    return [$roles ?: null, $gov !== '' ? $gov : null];
}

/** PostgREST wants a Postgres array literal for user_role[] arguments. */
function pg_array(?array $v): ?string
{
    return $v === null ? null : '{' . implode(',', $v) . '}';
}

return function (Router $r): void {
    $r->get('/broadcasts', function () {
        require_admin();
        try {
            $rows = db_select('broadcasts', 'select=*&order=created_at.desc&limit=50');
        } catch (SupabaseError) {
            send_json(['ready' => false, 'rows' => []]); // migration not applied yet
        }
        $names = names_for(array_column($rows, 'created_by'));
        foreach ($rows as &$row) $row['created_by_name'] = $names[$row['created_by']]['name'] ?? null;
        unset($row);
        send_json(['ready' => true, 'rows' => $rows]);
    });

    $r->post('/broadcasts/count', function () {
        require_admin();
        [$roles, $gov] = broadcast_audience();
        act(fn () => rpc('admin_broadcast_count', ['p_roles' => pg_array($roles), 'p_governorate' => $gov]), '');
    });

    $r->post('/broadcasts/send', function () {
        require_admin();
        [$roles, $gov] = broadcast_audience();
        $title = in_str('title');
        $text = in_str('body');
        if (mb_strlen($title) < 2 || mb_strlen($title) > 120) json_error('العنوان من 2 إلى 120 حرفًا.');
        if (mb_strlen($text) > 500) json_error('نص الإشعار حتى 500 حرف.');
        try {
            $n = (int) rpc('admin_send_broadcast', [
                'p_title' => $title, 'p_body' => $text, 'p_roles' => pg_array($roles), 'p_governorate' => $gov,
            ]);
        } catch (SupabaseError $e) {
            json_error($e->getMessage(), $e->status >= 400 && $e->status < 500 ? 422 : 502);
        }
        send_json(['ok' => true, 'message' => $n ? "تم الإرسال إلى $n مستخدم." : 'لا يوجد مستخدمون في هذه الفئة.', 'result' => $n]);
    });
};
