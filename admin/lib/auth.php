<?php
// Session, CSRF and the "admin only" gate for the JSON API.
// The browser never sees a Supabase token: it lives in the PHP session only.
declare(strict_types=1);

require_once __DIR__ . '/supabase.php';

function start_session(): void
{
    if (session_status() === PHP_SESSION_ACTIVE) return;
    $https = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off')
        || (($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') === 'https');
    session_name('fayed_admin');
    session_set_cookie_params([
        'lifetime' => 0, 'path' => '/', 'secure' => $https, 'httponly' => true, 'samesite' => 'Strict',
    ]);
    ini_set('session.use_strict_mode', '1');
    session_start();
}

function csrf_token(): string
{
    return $_SESSION['csrf'] ??= bin2hex(random_bytes(32));
}

/** Every state-changing call must echo the token in the X-CSRF-Token header. */
function check_csrf(): void
{
    if ($_SERVER['REQUEST_METHOD'] === 'GET') return;
    $sent = (string) ($_SERVER['HTTP_X_CSRF_TOKEN'] ?? '');
    if (!hash_equals($_SESSION['csrf'] ?? '', $sent)) {
        json_error('انتهت صلاحية الجلسة. حدّث الصفحة وأعد المحاولة.', 419);
    }
}

function store_tokens(array $t): void
{
    $_SESSION['access_token'] = $t['access_token'];
    $_SESSION['refresh_token'] = $t['refresh_token'];
    $_SESSION['expires_at'] = (int) ($t['expires_at'] ?? (time() + (int) ($t['expires_in'] ?? 3600)));
    $_SESSION['aal'] = jwt_claims($t['access_token'])['aal'] ?? 'aal1';
}

function current_token(): ?string
{
    return $_SESSION['access_token'] ?? null;
}

function sign_out(): void
{
    if (!empty($_SESSION['access_token'])) auth_logout($_SESSION['access_token']);
    $_SESSION = [];
    session_regenerate_id(true);
}

/** Fetch the profile and confirm it is an active admin. Returns the profile or null. */
function load_admin_profile(string $userId): ?array
{
    $p = db_one('profiles', 'select=id,display_name,role,account_status&id=eq.' . q($userId));
    return ($p && $p['role'] === 'admin' && $p['account_status'] === 'active') ? $p : null;
}

/**
 * Whether the signed-in admin is a super admin (may grant or remove the admin
 * role) and, for an assistant admin, the areas they may act on (null = all).
 * Read separately so the panel keeps working before the migrations that add
 * the columns; the database enforces the rules either way.
 */
function session_admin_level(): void
{
    if (empty($_SESSION['user_id'])) return;
    if (($_SESSION['super_checked_at'] ?? 0) >= time() - 60) return;
    $_SESSION['super_admin'] = false;
    $_SESSION['admin_scopes'] = null;
    try {
        $p = db_one('profiles', 'select=is_super_admin,admin_scopes&id=eq.' . q($_SESSION['user_id']));
        $_SESSION['super_admin'] = (bool) ($p['is_super_admin'] ?? false);
        $_SESSION['admin_scopes'] = is_array($p['admin_scopes'] ?? null) ? array_values($p['admin_scopes']) : null;
    } catch (SupabaseError) {
        try {
            $p = db_one('profiles', 'select=is_super_admin&id=eq.' . q($_SESSION['user_id']));
            $_SESSION['super_admin'] = (bool) ($p['is_super_admin'] ?? false);
        } catch (SupabaseError) { /* database before 20261222200000 */ }
    }
    $_SESSION['super_checked_at'] = time();
}

function session_is_super_admin(): bool
{
    session_admin_level();
    return (bool) ($_SESSION['super_admin'] ?? false);
}

/** @return list<string>|null null = full admin */
function session_admin_scopes(): ?array
{
    session_admin_level();
    return ($_SESSION['super_admin'] ?? false) ? null : ($_SESSION['admin_scopes'] ?? null);
}

function mfa_required(): bool
{
    $s = db_one('platform_settings', 'select=require_admin_mfa');
    return (bool) ($s['require_admin_mfa'] ?? false);
}

function session_payload(): array
{
    return [
        'user' => [
            'id' => $_SESSION['user_id'],
            'name' => $_SESSION['profile']['display_name'] ?? '',
            'email' => $_SESSION['email'] ?? '',
        ],
        'super_admin' => session_is_super_admin(),
        'admin_scopes' => session_admin_scopes(),
        'mfa_required' => (bool) ($_SESSION['mfa_required'] ?? false),
        'aal' => $_SESSION['aal'] ?? 'aal1',
        'csrf' => csrf_token(),
    ];
}

/**
 * Gate for every API route except login. Refreshes the Supabase token,
 * re-checks the admin role once a minute, and enforces MFA when required.
 */
function require_admin(bool $allowMissingMfa = false): array
{
    if (empty($_SESSION['access_token'])) json_error('سجّل الدخول أولًا.', 401);

    try {
        if ($_SESSION['expires_at'] - 60 < time()) {
            store_tokens(auth_refresh($_SESSION['refresh_token']));
        }
        if (($_SESSION['checked_at'] ?? 0) < time() - 60) {
            $profile = load_admin_profile($_SESSION['user_id']);
            if (!$profile) {
                sign_out();
                json_error('لم يعد لهذا الحساب صلاحية المدير.', 401);
            }
            $_SESSION['profile'] = $profile;
            $_SESSION['mfa_required'] = mfa_required();
            $_SESSION['checked_at'] = time();
        }
    } catch (SupabaseError) {
        sign_out();
        json_error('انتهت الجلسة. سجّل الدخول مرة أخرى.', 401);
    }

    if (!$allowMissingMfa && $_SESSION['mfa_required'] && ($_SESSION['aal'] ?? '') !== 'aal2') {
        json_error('يلزم التحقق بخطوتين.', 403, ['code' => 'mfa_required']);
    }
    check_csrf();
    return $_SESSION['profile'];
}
