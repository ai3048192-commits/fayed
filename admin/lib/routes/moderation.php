<?php
// Reports, complaints & suggestions, and bans.
declare(strict_types=1);

return function (Router $r): void {
    $r->get('/reports', function () {
        require_admin();
        [$size, $offset, $page] = paging();
        $f = ['select=*,reporter:profiles!reports_reporter_id_fkey(id,display_name)'];
        if (($v = qs('status')) !== '' && enum_ok('report_status', $v)) $f[] = 'status=eq.' . $v;
        if (($v = qs('target')) !== '' && enum_ok('report_target', $v)) $f[] = 'target_type=eq.' . $v;
        $f[] = "order=created_at.desc&limit=$size&offset=$offset";
        $total = 0;
        send_json(paged(db_select('reports', implode('&', $f), $total), $total, $page, $size));
    });

    $r->post('/reports/{id}', fn (string $id) => admin_act(fn () => rpc('admin_resolve_report', [
        'p_id' => $id, 'p_status' => in_str('status'), 'p_resolution' => in_str('resolution') ?: null,
    ]), 'تم تحديث البلاغ.'));

    // ------------------------------------------------------------- feedback
    $r->get('/feedback', function () {
        require_admin();
        [$size, $offset, $page] = paging();
        $f = ['select=*,user:profiles!feedback_user_id_fkey(id,display_name,role)'];
        if (($v = qs('status')) !== '' && enum_ok('feedback_status', $v)) $f[] = 'status=eq.' . $v;
        if (($v = qs('kind')) !== '' && enum_ok('feedback_kind', $v)) $f[] = 'kind=eq.' . $v;
        $f[] = "order=created_at.desc&limit=$size&offset=$offset";
        $total = 0;
        send_json(paged(db_select('feedback', implode('&', $f), $total), $total, $page, $size));
    });

    $r->post('/feedback/{id}', fn (string $id) => admin_act(fn () => rpc('admin_reply_feedback', [
        'p_id' => $id, 'p_status' => in_str('status'), 'p_reply' => in_str('reply') ?: null,
    ]), 'تم حفظ الرد.'));

    // ----------------------------------------------------------------- bans
    $r->get('/bans', function () {
        require_admin();
        $status = qs('status', 'pending');
        $requests = rpc('admin_ban_requests', ['p_status' => enum_ok('ban_request_status', $status) ? $status : null]) ?: [];
        $banned = db_select('banned_emails', 'select=*&order=created_at.desc&limit=200');
        send_json(['requests' => $requests, 'banned' => $banned]);
    });

    $r->post('/bans/{id}/decide', fn (string $id) => admin_act(fn () => rpc('admin_decide_ban', [
        'p_id' => $id, 'p_approve' => in_bool('approve'), 'p_note' => in_str('note') ?: null,
    ]), 'تم تسجيل القرار.'));

    $r->post('/bans/unban', fn () => admin_act(fn () => rpc('admin_unban_email', [
        'p_email' => in_str('email'), 'p_reason' => in_str('reason'),
    ]), 'تم رفع الحظر.'));
};
