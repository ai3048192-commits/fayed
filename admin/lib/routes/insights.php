<?php
// Reports for official bodies and funders, the demand heatmap, expiring stock and
// donation campaigns. Every call runs with the admin's own session; the database
// functions (migration 20261207400000_engagement.sql) re-check the admin role.
declare(strict_types=1);

/** A YYYY-MM-DD query parameter, or the default. */
function qs_date(string $k, string $default): string
{
    $v = qs($k, $default);
    $d = DateTimeImmutable::createFromFormat('!Y-m-d', $v);
    if (!$d || $d->format('Y-m-d') !== $v) json_error('تاريخ غير صالح.');
    return $v;
}

/** Runs a read RPC; answers {ready:false} if the migration is not applied yet. */
function insight(string $fn, array $args): never
{
    try {
        $data = rpc($fn, $args);
    } catch (SupabaseError $e) {
        if ($e->status === 404 || str_contains($e->getMessage(), 'Could not find the function')) {
            send_json(['ready' => false, 'data' => null]);
        }
        json_error($e->getMessage(), $e->status >= 400 && $e->status < 500 ? 422 : 502);
    }
    send_json(['ready' => true, 'data' => $data]);
}

return function (Router $r): void {
    $r->get('/insights/report', function () {
        require_admin();
        $from = qs_date('from', date('Y-m-01', strtotime('-11 months')));
        $to = qs_date('to', date('Y-m-d'));
        if ($to < $from) json_error('تاريخ النهاية قبل تاريخ البداية.');
        insight('admin_report', ['p_from' => $from, 'p_to' => $to]);
    });

    $r->get('/insights/heatmap', function () {
        require_admin();
        $days = max(1, min(730, (int) qs('days', '90')));
        $top = max(1, min(30, (int) qs('top', '12')));
        insight('admin_demand_heatmap', ['p_days' => $days, 'p_top' => $top]);
    });

    $r->get('/insights/expiring', function () {
        require_admin();
        $months = max(0, min(24, (int) qs('months', '3')));
        insight('expiring_stock', ['p_months' => $months]);
    });

    $r->post('/insights/expiry-jobs', function () {
        require_admin();
        try {
            $res = rpc('admin_run_expiry_jobs');
        } catch (SupabaseError $e) {
            json_error($e->getMessage(), $e->status >= 400 && $e->status < 500 ? 422 : 502);
        }
        $rem = (int) ($res['reminders'] ?? 0);
        $stock = (int) ($res['stock_alerts'] ?? 0);
        send_json(['ok' => true, 'result' => $res,
            'message' => "تم إرسال $rem تذكير للمتبرعين و $stock تنبيه للصيدليات."]);
    });

    // ------------------------------------------------------------ campaigns
    $r->get('/campaigns', function () {
        require_admin();
        insight('campaigns_list', ['p_all' => true]);
    });

    $r->post('/campaigns/save', function () {
        require_admin();
        $id = opt_uuid(in_str('id'));
        $title = in_str('title');
        $target = filter_var(body()['target_boxes'] ?? null, FILTER_VALIDATE_INT);
        $starts = in_str('starts_on');
        $ends = in_str('ends_on');
        $kw = body()['keywords'] ?? [];
        if (mb_strlen($title) < 3 || mb_strlen($title) > 120) json_error('اسم الحملة من 3 إلى 120 حرفًا.');
        if ($target === false || $target < 1 || $target > 100000) json_error('الهدف رقم من 1 إلى 100000.');
        foreach ([$starts, $ends] as $d) {
            if (!preg_match('/^\d{4}-\d{2}-\d{2}$/', $d)) json_error('تاريخ غير صالح.');
        }
        if (!is_array($kw)) json_error('الأدوية المطلوبة غير صالحة.');
        $kw = array_values(array_filter(array_map(fn ($k) => mb_substr(trim((string) $k), 0, 60), $kw), fn ($k) => $k !== ''));
        $gov = in_str('governorate');
        act(fn () => rpc('save_campaign', [
            'p_id' => $id, 'p_title' => $title, 'p_description' => in_str('description'),
            'p_keywords' => '{' . implode(',', array_map(fn ($k) => '"' . str_replace(['\\', '"'], ['\\\\', '\\"'], $k) . '"', $kw)) . '}',
            'p_target_boxes' => $target, 'p_governorate' => $gov !== '' ? $gov : null,
            'p_starts_on' => $starts, 'p_ends_on' => $ends,
        ]), 'تم حفظ الحملة.');
    });

    $r->post('/campaigns/{id}/status', function (string $id) {
        $status = in_str('status');
        if (!in_array($status, ['active', 'ended', 'rejected'], true)) json_error('حالة غير صالحة.');
        $reason = in_str('reason');
        if ($status === 'rejected' && mb_strlen($reason) < 3) json_error('اكتب سبب الرفض.');
        admin_act(fn () => rpc('admin_set_campaign_status', [
            'p_id' => $id, 'p_status' => $status, 'p_reason' => $reason !== '' ? $reason : null,
        ]), match ($status) { 'active' => 'تم نشر الحملة.', 'ended' => 'تم إنهاء الحملة.', default => 'تم رفض الحملة.' });
    });
};
