<?php
// Dashboard home: live counters, daily trends, distributions, queues and recent activity.
declare(strict_types=1);

return function (Router $r): void {
    $r->get('/overview', function () {
        require_admin();
        $days = in_array((int) qs('days', '30'), [7, 30, 90], true) ? (int) qs('days', '30') : 30;
        $tz = new DateTimeZone('Africa/Cairo');
        $today = new DateTimeImmutable('today', $tz);
        $start = $today->modify('-' . ($days - 1) . ' days');           // current window
        $prevStart = $start->modify("-$days days");                      // previous window (for the % change)
        $since = rawurlencode($prevStart->setTimezone(new DateTimeZone('UTC'))->format('Y-m-d\TH:i:s\Z'));

        $stats = rpc('admin_stats') ?: [];
        $q = db_parallel([
            'req'      => ['requests', "select=created_at,status&created_at=gte.$since&limit=10000"],
            'don'      => ['donations', "select=created_at,status,quantity&created_at=gte.$since&limit=10000"],
            'users'    => ['profiles', "select=created_at&created_at=gte.$since&limit=10000"],
            'reqAll'   => ['requests', 'select=status,governorate&limit=20000'],
            'donAll'   => ['donations', 'select=status,quantity&limit=20000'],
            'roles'    => ['profiles', 'select=role&limit=20000'],
            'risk'     => ['requests', 'select=id,medicine_name,status,risk_flags,governorate,created_at'
                           . '&risk_flags=neq.{}&status=not.in.(fulfilled,rejected,cancelled)&order=created_at.desc&limit=6'],
            'pending'  => ['profiles', 'select=id,display_name,role,governorate,created_at&account_status=eq.pending&order=created_at.asc&limit=6'],
            'pendFac'  => ['facilities', 'select=id,name,type,governorate,created_at&status=eq.pending&order=created_at.asc&limit=6'],
            'activity' => ['audit_logs', 'select=id,action,target_type,target_id,actor_id,actor_role,reason,created_at&order=id.desc&limit=12'],
        ]);

        // ---- daily series for the current window, plus totals for both windows
        $series = [];
        for ($d = $start; $d <= $today; $d = $d->modify('+1 day')) {
            $series[$d->format('Y-m-d')] = ['date' => $d->format('Y-m-d'), 'requests' => 0, 'donations' => 0, 'users' => 0, 'fulfilled' => 0];
        }
        $totals = ['requests' => [0, 0], 'donations' => [0, 0], 'users' => [0, 0], 'fulfilled' => [0, 0]];
        $bucket = function (string $ts, string $key) use (&$series, &$totals, $tz, $start) {
            $day = (new DateTimeImmutable($ts))->setTimezone($tz);
            $cur = $day >= $start;
            $totals[$key][$cur ? 0 : 1]++;
            if ($cur && isset($series[$day->format('Y-m-d')])) $series[$day->format('Y-m-d')][$key]++;
        };
        foreach ($q['req']['rows'] as $row) {
            $bucket($row['created_at'], 'requests');
            if ($row['status'] === 'fulfilled') $bucket($row['created_at'], 'fulfilled');
        }
        foreach ($q['don']['rows'] as $row) $bucket($row['created_at'], 'donations');
        foreach ($q['users']['rows'] as $row) $bucket($row['created_at'], 'users');
        $trend = [];
        foreach ($totals as $k => [$cur, $prev]) {
            $trend[$k] = ['current' => $cur, 'previous' => $prev,
                          'change' => $prev > 0 ? round(($cur - $prev) / $prev * 100, 1) : null];
        }

        $count = function (array $rows, string $col): array {
            $out = [];
            foreach ($rows as $row) {
                $k = trim((string) ($row[$col] ?? '')) ?: '—';
                $out[$k] = ($out[$k] ?? 0) + 1;
            }
            arsort($out);
            return $out;
        };
        $units = 0;
        $unitsAvailable = 0;
        foreach ($q['donAll']['rows'] as $row) {
            if (in_array($row['status'], ['received', 'available', 'dispensed'], true)) $units += (int) $row['quantity'];
            if ($row['status'] === 'available') $unitsAvailable += (int) $row['quantity'];
        }
        $reqStatus = $count($q['reqAll']['rows'], 'status');
        $closed = ($reqStatus['fulfilled'] ?? 0) + ($reqStatus['rejected'] ?? 0);

        $activity = $q['activity']['rows'];
        $names = names_for(array_column($activity, 'actor_id'));
        foreach ($activity as &$a) $a['actor_name'] = $names[$a['actor_id']]['name'] ?? null;
        unset($a);

        send_json([
            'days' => $days,
            'generated_at' => gmdate('c'),
            'stats' => $stats,
            'trend' => $trend,
            'series' => array_values($series),
            'request_status' => $reqStatus,
            'donation_status' => $count($q['donAll']['rows'], 'status'),
            'roles' => $count($q['roles']['rows'], 'role'),
            'governorates' => array_slice($count($q['reqAll']['rows'], 'governorate'), 0, 8, true),
            'units_collected' => $units,
            'units_available' => $unitsAvailable,
            'fulfillment_rate' => $closed > 0 ? round(($reqStatus['fulfilled'] ?? 0) / $closed * 100) : null,
            'risk' => $q['risk']['rows'],
            'pending_accounts' => $q['pending']['rows'],
            'pending_facilities' => $q['pendFac']['rows'],
            'activity' => $activity,
        ]);
    });

    // Lightweight poll for the top bar badges (every few seconds).
    $r->get('/pulse', function () {
        require_admin();
        $last = db_one('audit_logs', 'select=id,created_at&order=id.desc');
        send_json(['stats' => rpc('admin_stats') ?: [], 'last_audit' => $last['id'] ?? 0]);
    });
};
