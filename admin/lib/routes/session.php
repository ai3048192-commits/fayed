<?php
// Login, logout, current session and two-step verification (TOTP).
declare(strict_types=1);

return function (Router $r): void {
    $r->get('/session', function () {
        if (empty($_SESSION['access_token']) || empty($_SESSION['profile'])) {
            send_json(['user' => null, 'csrf' => csrf_token()], 401);
        }
        require_admin(allowMissingMfa: true);
        send_json(session_payload());
    });

    $r->post('/login', function () {
        // Slow down guessing from one browser session (Supabase also rate-limits per IP).
        $_SESSION['login_fails'] = array_filter($_SESSION['login_fails'] ?? [], fn ($t) => $t > time() - 900);
        if (count($_SESSION['login_fails']) >= 5) {
            json_error('محاولات كثيرة. انتظر 15 دقيقة ثم حاول مرة أخرى.', 429);
        }
        $email = strtolower(in_str('email'));
        $password = (string) (body()['password'] ?? '');
        try {
            if (!filter_var($email, FILTER_VALIDATE_EMAIL) || $password === '') throw new SupabaseError('x');
            $tokens = auth_password($email, $password);
        } catch (SupabaseError $e) {
            $_SESSION['login_fails'][] = time();
            json_error($e->getMessage() === 'Email not confirmed'
                ? 'البريد الإلكتروني لم يتم تأكيده بعد.'
                : 'البريد الإلكتروني أو كلمة المرور غير صحيحة.', 401);
        }
        session_regenerate_id(true);
        store_tokens($tokens);
        $_SESSION['user_id'] = $tokens['user']['id'];
        $_SESSION['email'] = $tokens['user']['email'] ?? $email;

        $profile = load_admin_profile($_SESSION['user_id']);
        if (!$profile) {
            $fails = $_SESSION['login_fails'] ?? [];
            sign_out();
            $_SESSION['login_fails'] = [...$fails, time()];
            json_error('هذا الحساب ليس حساب مدير. الدخول للمديرين فقط.', 403);
        }
        $_SESSION['profile'] = $profile;
        $_SESSION['mfa_required'] = mfa_required();
        $_SESSION['checked_at'] = time();
        unset($_SESSION['login_fails'], $_SESSION['csrf']);
        send_json(session_payload());
    });

    $r->post('/logout', function () {
        check_csrf();
        sign_out();
        send_json(['ok' => true, 'csrf' => csrf_token()]);
    });

    $r->get('/mfa', function () {
        require_admin(allowMissingMfa: true);
        $token = current_token();
        $user = auth_user($token);
        $verified = array_values(array_filter($user['factors'] ?? [],
            fn ($f) => ($f['factor_type'] ?? '') === 'totp' && ($f['status'] ?? '') === 'verified'));
        if (($_SESSION['aal'] ?? '') === 'aal2') send_json(['state' => 'done']);
        if ($verified) send_json(['state' => 'verify']);

        if (empty($_SESSION['enroll'])) {
            try {
                foreach ($user['factors'] ?? [] as $f) {
                    if (($f['status'] ?? '') !== 'verified') auth_mfa_unenroll($token, $f['id']);
                }
                $e = auth_mfa_enroll($token);
                $_SESSION['enroll'] = ['id' => $e['id'], 'qr' => $e['totp']['qr_code'] ?? '', 'secret' => $e['totp']['secret'] ?? ''];
            } catch (SupabaseError $e) {
                json_error('تعذّر بدء الإعداد: ' . $e->getMessage()
                    . ' (فعّل MFA → TOTP من لوحة Supabase: Authentication → Sign In / Providers → Multi-Factor).', 502);
            }
        }
        send_json(['state' => 'enroll', 'qr' => $_SESSION['enroll']['qr'], 'secret' => $_SESSION['enroll']['secret']]);
    });

    $r->post('/mfa', function () {
        require_admin(allowMissingMfa: true);
        $token = current_token();
        $code = preg_replace('/\D/', '', in_str('code'));
        if (strlen($code) !== 6) json_error('أدخل الرمز المكوّن من 6 أرقام.');
        $user = auth_user($token);
        $verified = array_values(array_filter($user['factors'] ?? [],
            fn ($f) => ($f['factor_type'] ?? '') === 'totp' && ($f['status'] ?? '') === 'verified'));
        $factorId = $verified[0]['id'] ?? ($_SESSION['enroll']['id'] ?? null);
        if (!$factorId) json_error('ابدأ الإعداد أولًا.');
        try {
            store_tokens(auth_mfa_verify($token, $factorId, $code));
        } catch (SupabaseError) {
            json_error('الرمز غير صحيح أو انتهت صلاحيته.', 422);
        }
        unset($_SESSION['enroll']);
        send_json(session_payload());
    });
};
