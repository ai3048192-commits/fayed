<?php
// Thin Supabase client: Auth (GoTrue), PostgREST, RPC and Storage signed URLs.
// Every data call is made with the signed-in admin's own JWT, so Row Level
// Security and the admin checks inside the SQL functions stay in force.
// The panel never holds the service_role key.

declare(strict_types=1);

// Never show PHP errors (paths, tokens) to the browser; they go to the server log.
ini_set('display_errors', '0');
ini_set('log_errors', '1');

final class SupabaseError extends RuntimeException
{
    public function __construct(string $message, public readonly int $status = 0, public readonly ?string $sqlCode = null)
    {
        parent::__construct($message);
    }
}

function env_config(): array
{
    static $cfg = null;
    if ($cfg !== null) return $cfg;
    $cfg = [];
    // admin/.env first, then the project's .env.supabase; real env vars win.
    foreach ([__DIR__ . '/../.env', __DIR__ . '/../../.env.supabase'] as $file) {
        if (!is_readable($file)) continue;
        foreach (file($file, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES) as $line) {
            $line = trim($line);
            if ($line === '' || $line[0] === '#' || !str_contains($line, '=')) continue;
            [$k, $v] = explode('=', $line, 2);
            $cfg[trim($k)] ??= trim(trim($v), "\"'");
        }
    }
    foreach (['SUPABASE_URL', 'SUPABASE_ANON_KEY', 'SUPABASE_PUBLISHABLE_KEY'] as $k) {
        $v = getenv($k);
        if ($v !== false && $v !== '') $cfg[$k] = $v;
    }
    $cfg['SUPABASE_URL'] = rtrim($cfg['SUPABASE_URL'] ?? '', '/');
    $cfg['KEY'] = $cfg['SUPABASE_ANON_KEY'] ?? $cfg['SUPABASE_PUBLISHABLE_KEY'] ?? '';
    if ($cfg['SUPABASE_URL'] === '' || $cfg['KEY'] === '') {
        config_fail('Missing SUPABASE_URL / SUPABASE_ANON_KEY. Copy admin/.env.example to admin/.env.');
    }
    if (str_contains($cfg['KEY'], 'service_role') || str_starts_with($cfg['KEY'], 'sb_secret_')) {
        config_fail('Refusing to run with a service_role / secret key. Use the anon (publishable) key.');
    }
    return $cfg;
}

function config_fail(string $msg): never
{
    http_response_code(500);
    header('Content-Type: application/json; charset=utf-8');
    exit(json_encode(['error' => $msg]));
}

/** @return array{0:int,1:mixed,2:array<string,string>} status, decoded body, lower-cased headers */
function sb_http(string $method, string $path, mixed $body = null, ?string $token = null, array $extraHeaders = []): array
{
    $cfg = env_config();
    $headers = [
        'apikey: ' . $cfg['KEY'],
        'Authorization: Bearer ' . ($token ?? $cfg['KEY']),
        'Accept: application/json',
    ];
    if ($body !== null) $headers[] = 'Content-Type: application/json';
    foreach ($extraHeaders as $h) $headers[] = $h;

    $respHeaders = [];
    $ch = curl_init($cfg['SUPABASE_URL'] . $path);
    curl_setopt_array($ch, [
        CURLOPT_CUSTOMREQUEST  => $method,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_HTTPHEADER     => $headers,
        CURLOPT_TIMEOUT        => 20,
        CURLOPT_CONNECTTIMEOUT => 8,
        CURLOPT_HEADERFUNCTION => function ($ch, $line) use (&$respHeaders) {
            $p = strpos($line, ':');
            if ($p !== false) $respHeaders[strtolower(trim(substr($line, 0, $p)))] = trim(substr($line, $p + 1));
            return strlen($line);
        },
    ]);
    if ($body !== null) curl_setopt($ch, CURLOPT_POSTFIELDS, json_encode($body, JSON_UNESCAPED_UNICODE));
    $raw = curl_exec($ch);
    if ($raw === false) {
        $err = curl_error($ch);
        throw new SupabaseError('تعذّر الاتصال بالخادم: ' . $err);
    }
    $status = (int) curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
    $data = $raw === '' ? null : json_decode($raw, true);
    if ($status >= 400) {
        $msg = is_array($data)
            ? ($data['message'] ?? $data['msg'] ?? $data['error_description'] ?? $data['error'] ?? 'خطأ غير معروف')
            : 'خطأ ' . $status;
        throw new SupabaseError((string) $msg, $status, is_array($data) && isset($data['code']) ? (string) $data['code'] : null);
    }
    return [$status, $data, $respHeaders];
}

// ---------------------------------------------------------------- Auth ------
function auth_password(string $email, string $password): array
{
    return sb_http('POST', '/auth/v1/token?grant_type=password', ['email' => $email, 'password' => $password])[1];
}

function auth_refresh(string $refreshToken): array
{
    return sb_http('POST', '/auth/v1/token?grant_type=refresh_token', ['refresh_token' => $refreshToken])[1];
}

function auth_logout(string $token): void
{
    try { sb_http('POST', '/auth/v1/logout', null, $token); } catch (Throwable) { /* best effort */ }
}

function auth_user(string $token): array
{
    return sb_http('GET', '/auth/v1/user', null, $token)[1];
}

function auth_mfa_enroll(string $token): array
{
    return sb_http('POST', '/auth/v1/factors', ['factor_type' => 'totp', 'friendly_name' => 'Life for Others admin ' . date('Y-m-d H:i')], $token)[1];
}

function auth_mfa_verify(string $token, string $factorId, string $code): array
{
    $challenge = sb_http('POST', '/auth/v1/factors/' . rawurlencode($factorId) . '/challenge', new stdClass(), $token)[1];
    return sb_http('POST', '/auth/v1/factors/' . rawurlencode($factorId) . '/verify',
        ['challenge_id' => $challenge['id'], 'code' => $code], $token)[1];
}

function auth_mfa_unenroll(string $token, string $factorId): void
{
    sb_http('DELETE', '/auth/v1/factors/' . rawurlencode($factorId), null, $token);
}

function jwt_claims(string $jwt): array
{
    $parts = explode('.', $jwt);
    if (count($parts) !== 3) return [];
    $json = base64_decode(strtr($parts[1], '-_', '+/'), true);
    return is_string($json) ? (json_decode($json, true) ?: []) : [];
}

// ------------------------------------------------------------ PostgREST -----
/** Select rows. $query is the PostgREST query string without the leading '?'. */
function db_select(string $table, string $query, ?int &$total = null): array
{
    $extra = func_num_args() >= 3 ? ['Prefer: count=exact'] : [];
    [, $data, $headers] = sb_http('GET', '/rest/v1/' . $table . '?' . $query, null, current_token(), $extra);
    if (isset($headers['content-range']) && preg_match('~/(\d+)$~', $headers['content-range'], $m)) {
        $total = (int) $m[1];
    }
    return is_array($data) ? $data : [];
}

/**
 * Run several PostgREST selects at once (curl_multi) - used by the overview
 * so a dozen queries cost one round-trip of latency instead of twelve.
 * @param array<string,array{0:string,1:string,2?:bool}> $specs key => [table, query, wantCount]
 * @return array<string,array{rows:array,total:?int}>
 */
function db_parallel(array $specs): array
{
    $cfg = env_config();
    $mh = curl_multi_init();
    $handles = [];
    $heads = [];
    foreach ($specs as $key => $spec) {
        [$table, $query] = $spec;
        $headers = ['apikey: ' . $cfg['KEY'], 'Authorization: Bearer ' . current_token(), 'Accept: application/json'];
        if (!empty($spec[2])) $headers[] = 'Prefer: count=exact';
        $heads[$key] = [];
        $ch = curl_init($cfg['SUPABASE_URL'] . '/rest/v1/' . $table . '?' . $query);
        curl_setopt_array($ch, [
            CURLOPT_RETURNTRANSFER => true, CURLOPT_HTTPHEADER => $headers,
            CURLOPT_TIMEOUT => 20, CURLOPT_CONNECTTIMEOUT => 8,
            CURLOPT_HEADERFUNCTION => function ($ch, $line) use (&$heads, $key) {
                $p = strpos($line, ':');
                if ($p !== false) $heads[$key][strtolower(trim(substr($line, 0, $p)))] = trim(substr($line, $p + 1));
                return strlen($line);
            },
        ]);
        curl_multi_add_handle($mh, $ch);
        $handles[$key] = $ch;
    }
    do {
        $status = curl_multi_exec($mh, $running);
        if ($running) curl_multi_select($mh, 1.0);
    } while ($running && $status === CURLM_OK);

    $out = [];
    foreach ($handles as $key => $ch) {
        $raw = curl_multi_getcontent($ch);
        $code = (int) curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
        curl_multi_remove_handle($mh, $ch);
        $data = $raw ? json_decode($raw, true) : null;
        if ($code === 0 || $code >= 400) {
            $msg = is_array($data) ? ($data['message'] ?? 'خطأ غير معروف') : 'تعذّر الاتصال بالخادم';
            throw new SupabaseError((string) $msg, $code);
        }
        $total = null;
        if (isset($heads[$key]['content-range']) && preg_match('~/(\d+)$~', $heads[$key]['content-range'], $m)) $total = (int) $m[1];
        $out[$key] = ['rows' => is_array($data) ? $data : [], 'total' => $total];
    }
    curl_multi_close($mh);
    return $out;
}

function db_one(string $table, string $query): ?array
{
    $rows = db_select($table, $query . '&limit=1');
    return $rows[0] ?? null;
}

function db_insert(string $table, array $row): void
{
    sb_http('POST', '/rest/v1/' . $table, $row, current_token(), ['Prefer: return=minimal']);
}

function rpc(string $fn, array $args = []): mixed
{
    return sb_http('POST', '/rest/v1/rpc/' . $fn, (object) $args, current_token())[1];
}

/**
 * Record that the admin opened someone's medical / identity documents
 * (log_document_access: owner views are skipped, repeats within 10 minutes
 * collapse). Best effort: a logging failure never blocks the page, and older
 * databases without the function are ignored.
 */
function log_document_access(string $kind, string $ref, int $files): void
{
    if ($files <= 0) return;
    try {
        rpc('log_document_access', ['p_kind' => $kind, 'p_ref' => $ref, 'p_files' => $files]);
    } catch (SupabaseError) { /* not fatal */ }
}

// --------------------------------------------------------------- Storage ----
/** @return list<string> signed URLs (5 minutes) for the files the admin may read */
function signed_urls(string $bucket, array $paths): array
{
    if (!$paths) return [];
    $cfg = env_config();
    try {
        [, $data] = sb_http('POST', '/storage/v1/object/sign/' . rawurlencode($bucket),
            ['expiresIn' => 300, 'paths' => array_values($paths)], current_token());
    } catch (SupabaseError) {
        return [];
    }
    $out = [];
    foreach ((array) $data as $item) {
        if (!empty($item['signedURL'])) $out[] = $cfg['SUPABASE_URL'] . '/storage/v1' . $item['signedURL'];
    }
    return $out;
}

/** Upload (upsert) raw bytes to Storage with the admin's token. */
function storage_put(string $bucket, string $path, string $bytes, string $mime): void
{
    $cfg = env_config();
    $ch = curl_init($cfg['SUPABASE_URL'] . '/storage/v1/object/' . rawurlencode($bucket) . '/' . $path);
    curl_setopt_array($ch, [
        CURLOPT_CUSTOMREQUEST  => 'POST',
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_POSTFIELDS     => $bytes,
        CURLOPT_TIMEOUT        => 30,
        CURLOPT_CONNECTTIMEOUT => 8,
        CURLOPT_HTTPHEADER     => [
            'apikey: ' . $cfg['KEY'], 'Authorization: Bearer ' . current_token(),
            'Content-Type: ' . $mime, 'x-upsert: true', 'Cache-Control: max-age=60',
        ],
    ]);
    $raw = curl_exec($ch);
    $status = (int) curl_getinfo($ch, CURLINFO_RESPONSE_CODE);
    if ($raw === false || $status >= 400) {
        $data = is_string($raw) ? json_decode($raw, true) : null;
        throw new SupabaseError('تعذّر رفع الملف: ' . (is_array($data) ? ($data['message'] ?? $data['error'] ?? $status) : curl_error($ch)), $status ?: 502);
    }
}

function storage_delete(string $bucket, array $paths): void
{
    sb_http('DELETE', '/storage/v1/object/' . rawurlencode($bucket), ['prefixes' => array_values($paths)], current_token());
}

function public_url(string $bucket, string $path): string
{
    return env_config()['SUPABASE_URL'] . '/storage/v1/object/public/' . rawurlencode($bucket) . '/' . $path;
}

/** PostgREST-safe value for eq./ilike filters. */
function q(string $v): string
{
    return rawurlencode($v);
}

function ilike_term(string $v): string
{
    $v = preg_replace('/[,()*%\\\\"]/u', ' ', $v);
    return rawurlencode('*' . trim((string) $v) . '*');
}
