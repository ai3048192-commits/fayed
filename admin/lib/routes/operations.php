<?php
// Medicine requests, donations and the live catalog.
declare(strict_types=1);

/** Same rules as the database (private.request_role_transition + admin appeal handling). */
function admin_request_targets(string $from): array
{
    return match ($from) {
        'submitted'       => ['under_review'],
        'under_review'    => ['needs_info', 'medical_review', 'approved', 'rejected'],
        'medical_review'  => ['pharmacy_review', 'needs_info', 'rejected'],
        'pharmacy_review' => ['approved', 'rejected', 'needs_info'],
        'approved'        => ['fulfilled'],
        'appealed'        => ['under_review', 'rejected'],
        default           => [],
    };
}

/** Same rules as private.donation_transition. */
function donation_targets(string $from): array
{
    return match ($from) {
        'submitted'    => ['under_review', 'rejected'],
        'under_review' => ['accepted', 'rejected'],
        'accepted'     => ['received', 'rejected'],
        'received'     => ['available', 'rejected'],
        'available'    => ['withdrawn_by_facility', 'dispensed'],
        default        => [],
    };
}

function dispensing_enabled(): bool
{
    return (bool) (db_one('platform_settings', 'select=dispensing_enabled')['dispensing_enabled'] ?? false);
}

return function (Router $r): void {
    // ------------------------------------------------------------- requests
    $r->get('/requests', function () {
        require_admin();
        [$size, $offset, $page] = paging();
        $f = ['select=id,medicine_name,quantity,governorate,status,risk_flags,requires_prescription,appeal_count,created_at,'
            . 'beneficiary:profiles!requests_beneficiary_id_fkey(display_name),facility:facilities(name),'
            . 'doctor:profiles!requests_assigned_doctor_id_fkey(display_name)'];
        if (($v = qs('status')) !== '' && enum_ok('request_status', $v)) $f[] = 'status=eq.' . $v;
        if (qs('open') === '1') $f[] = 'status=not.in.(fulfilled,rejected,cancelled)';
        if (qs('risk') === '1') $f[] = 'risk_flags=neq.{}';
        if (($v = qs('beneficiary')) !== '' && is_uuid($v)) $f[] = 'beneficiary_id=eq.' . $v;
        if (($v = qs('q')) !== '') $f[] = 'medicine_name=ilike.' . ilike_term($v);
        if (($v = qs('gov')) !== '') $f[] = 'governorate=ilike.' . ilike_term($v);
        $f[] = "order=created_at.desc&limit=$size&offset=$offset";
        $total = 0;
        send_json(paged(db_select('requests', implode('&', $f), $total), $total, $page, $size));
    });

    $r->get('/requests/{id}', function (string $id) {
        require_admin();
        $req = db_one('requests', 'select=*,beneficiary:profiles!requests_beneficiary_id_fkey(id,display_name,governorate),'
            . 'facility:facilities(id,name,governorate),doctor:profiles!requests_assigned_doctor_id_fkey(id,display_name)&id=eq.' . $id);
        if (!$req) json_error('الطلب غير موجود', 404);
        $q = db_parallel([
            'contact' => ['request_contacts', 'select=*&request_id=eq.' . $id . '&limit=1'],
            'events'  => ['request_events', 'select=*&request_id=eq.' . $id . '&order=created_at.asc'],
            'notes'   => ['request_notes', 'select=*,author:profiles(display_name)&request_id=eq.' . $id . '&order=created_at.asc'],
            'doctors' => ['profiles', 'select=id,display_name,governorate,pro:professionals!professionals_user_id_fkey!inner(specialty,verified)'
                          . '&role=eq.doctor&account_status=eq.active&pro.verified=eq.true&order=display_name&limit=500'],
            'fac'     => ['facilities', 'select=id,name,type,governorate&status=eq.approved&order=name&limit=500'],
        ]);
        $rx = $req['prescription_files'] > 0
            ? signed_urls('prescriptions', array_map(fn ($i) => $req['beneficiary_id'] . "/$id/$i", range(0, $req['prescription_files'] - 1)))
            : [];
        log_document_access('prescription', $id, count($rx));
        $targets = admin_request_targets($req['status']);
        if (!dispensing_enabled()) $targets = array_values(array_diff($targets, ['fulfilled']));
        send_json([
            'request' => $req, 'contact' => $q['contact']['rows'][0] ?? null, 'events' => $q['events']['rows'],
            'notes' => $q['notes']['rows'], 'prescriptions' => $rx, 'targets' => $targets,
            'doctors' => $q['doctors']['rows'], 'facilities' => $q['fac']['rows'],
        ]);
    });

    $r->post('/requests/{id}/transition', function (string $id) {
        require_admin();
        $to = in_str('to');
        $text = in_str('text');
        $flagsRaw = in_str('risk_flags');
        $flags = array_values(array_filter(array_map('trim', explode(',', $flagsRaw))));
        act(fn () => rpc('staff_transition_request', [
            'p_id' => $id, 'p_to' => $to,
            'p_reason' => $to === 'rejected' ? $text : (in_str('reason') ?: null),
            'p_info_request' => $to === 'needs_info' ? $text : null,
            'p_message' => in_array($to, ['rejected', 'needs_info'], true) ? null : ($text ?: null),
            'p_risk_flags' => $flagsRaw === '' ? null : $flags,
        ]), 'تم تحديث حالة الطلب.');
    });

    $r->post('/requests/{id}/assign', fn (string $id) => admin_act(fn () => rpc('admin_assign_request', [
        'p_id' => $id, 'p_doctor_id' => opt_uuid(in_str('doctor_id')),
        'p_facility_id' => opt_uuid(in_str('facility_id')), 'p_reason' => in_str('reason'),
    ]), 'تم الإسناد.'));

    // ------------------------------------------- matching & reservations
    // Suggestions only: the database never substitutes a medicine by itself,
    // and an admin can reserve exact matches only (substitutes need the
    // facility's pharmacist). See staff_match_candidates / staff_reserve_stock.
    $r->get('/requests/{id}/match', function (string $id) {
        require_admin();
        if (!is_uuid($id)) json_error('معرّف غير صالح');
        try {
            send_json(rpc('staff_match_candidates', ['p_request' => $id, 'p_limit' => 20]));
        } catch (SupabaseError $e) {
            json_error($e->getMessage(), $e->status >= 400 && $e->status < 500 ? 422 : 502);
        }
    });

    $r->post('/requests/{id}/reserve', fn (string $id) => admin_act(fn () => rpc('staff_reserve_stock', [
        'p_request' => $id, 'p_donation' => opt_uuid(in_str('donation_id')),
        'p_quantity' => (int) in_str('quantity', '0'), 'p_substitution_note' => null,
    ]), 'تم حجز الكمية للطلب.'));

    $r->post('/requests/{id}/release', fn (string $id) => admin_act(fn () => rpc('staff_release_reservation', [
        'p_request' => $id, 'p_reason' => in_str('reason'),
    ]), 'تم إلغاء الحجز وإعادة الكمية للمخزون.'));

    // ------------------------------------------------- operations center
    $r->get('/operations-center', function () {
        require_admin();
        try {
            send_json(rpc('admin_operations_center'));
        } catch (SupabaseError $e) {
            // Before migration 20261222200000 the function does not exist yet.
            json_error($e->status === 404 ? 'شغّل ملف قاعدة البيانات 20261222200000_inventory_matching_ops.sql أولًا.' : $e->getMessage(),
                $e->status >= 400 && $e->status < 500 ? 422 : 502);
        }
    });

    $r->post('/requests/{id}/note', fn (string $id) => admin_act(
        fn () => db_insert('request_notes', ['request_id' => $id, 'body' => in_str('body')]), 'تمت إضافة الملاحظة.'));

    // ------------------------------------------------------------ donations
    $r->get('/donations', function () {
        require_admin();
        [$size, $offset, $page] = paging();
        $f = ['select=id,medicine_name,quantity,dosage_form,expiry_year,expiry_month,governorate,status,created_at,photo_count,'
            . 'donor:profiles!donations_donor_id_fkey(display_name),facility:facilities(name)'];
        if (($v = qs('status')) !== '' && enum_ok('donation_status', $v)) $f[] = 'status=eq.' . $v;
        if (qs('pending') === '1') $f[] = 'status=in.(submitted,under_review)';
        if (($v = qs('donor')) !== '' && is_uuid($v)) $f[] = 'donor_id=eq.' . $v;
        if (($v = qs('q')) !== '') $f[] = 'medicine_name=ilike.' . ilike_term($v);
        $f[] = "order=created_at.desc&limit=$size&offset=$offset";
        $total = 0;
        send_json(paged(db_select('donations', implode('&', $f), $total), $total, $page, $size));
    });

    $r->get('/donations/{id}', function (string $id) {
        require_admin();
        $d = db_one('donations', 'select=*,donor:profiles!donations_donor_id_fkey(id,display_name),'
            . 'reviewer:profiles!donations_reviewer_id_fkey(display_name),facility:facilities(name,governorate,address)&id=eq.' . $id);
        if (!$d) json_error('التبرع غير موجود', 404);
        $photos = $d['photo_count'] > 0
            ? signed_urls('donation-photos', array_map(fn ($i) => $d['donor_id'] . "/$id/$i", range(0, $d['photo_count'] - 1)))
            : [];
        log_document_access('donation_photo', $id, count($photos));
        $audit = db_select('audit_logs', 'select=id,action,reason,actor_role,created_at&target_type=eq.donation&target_id=eq.' . $id . '&order=created_at.desc');
        $targets = donation_targets($d['status']);
        if (!dispensing_enabled()) $targets = array_values(array_diff($targets, ['dispensed']));
        send_json(['donation' => $d, 'photos' => $photos, 'audit' => $audit, 'targets' => $targets]);
    });

    $r->post('/donations/{id}/review', function (string $id) {
        require_admin();
        $to = in_str('to');
        $checks = null;
        if ($to === 'accepted') {
            $sent = is_array(body()['checks'] ?? null) ? body()['checks'] : [];
            $checks = [];
            foreach (['expiryOk', 'packagingOk', 'storageOk', 'notRestricted'] as $k) $checks[$k] = !empty($sent[$k]);
        }
        act(fn () => rpc('review_donation', [
            'p_id' => $id, 'p_to' => $to, 'p_reason' => in_str('reason') ?: null,
            'p_checks' => $checks, 'p_batch_number' => in_str('batch') ?: null,
        ]), 'تم تحديث حالة التبرع.');
    });

    // -------------------------------------------------------------- catalog
    $r->get('/catalog', function () {
        require_admin();
        [$size, $offset, $page] = paging(24);
        $f = ['select=*'];
        if (($v = qs('q')) !== '') $f[] = 'search_name=ilike.' . ilike_term(mb_strtolower($v));
        if (($v = qs('gov')) !== '') $f[] = 'governorate=ilike.' . ilike_term($v);
        $f[] = "order=listed_at.desc&limit=$size&offset=$offset";
        $total = 0;
        send_json(paged(db_select('catalog', implode('&', $f), $total), $total, $page, $size));
    });
};
