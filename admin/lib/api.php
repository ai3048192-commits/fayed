<?php
// JSON helpers, input validation and a tiny router for the admin API.
declare(strict_types=1);

require_once __DIR__ . '/auth.php';

/** Allowed enum values (mirror the database types; the DB re-checks everything). */
const ENUMS = [
    'role' => ['donor', 'beneficiary', 'pharmacist', 'doctor', 'charity', 'admin'],
    'account_status' => ['active', 'pending', 'suspended', 'rejected'],
    'facility_type' => ['pharmacy', 'charity'],
    'facility_status' => ['pending', 'approved', 'suspended', 'rejected'],
    'donation_status' => ['submitted', 'under_review', 'accepted', 'received', 'available', 'dispensed',
                          'rejected', 'withdrawn', 'withdrawn_by_facility'],
    'request_status' => ['submitted', 'under_review', 'needs_info', 'medical_review', 'pharmacy_review',
                         'approved', 'fulfilled', 'rejected', 'appealed', 'cancelled'],
    'report_status' => ['open', 'investigating', 'resolved', 'dismissed'],
    'report_target' => ['medicine', 'facility', 'request', 'donation', 'user', 'app'],
    'feedback_status' => ['open', 'in_progress', 'closed'],
    'feedback_kind' => ['complaint', 'suggestion'],
    'ban_request_status' => ['pending', 'approved', 'rejected'],
    'audit_target' => ['request', 'donation', 'user', 'professional', 'facility', 'report', 'settings',
                       'catalog', 'content', 'ban', 'broadcast', 'campaign'],
    'page_slug' => ['about_us', 'about_app', 'privacy', 'security', 'terms', 'medical', 'transparency', 'donation_policy'],
];

function send_json(mixed $data, int $status = 200): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-store');
    header('X-Content-Type-Options: nosniff');
    header('X-Frame-Options: DENY');
    header('Referrer-Policy: no-referrer');
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_PRESERVE_ZERO_FRACTION);
    exit;
}

function json_error(string $message, int $status = 400, array $extra = []): never
{
    send_json(['error' => $message] + $extra, $status);
}

/** Decoded JSON request body. */
function body(): array
{
    static $b = null;
    if ($b !== null) return $b;
    $raw = file_get_contents('php://input') ?: '';
    $b = $raw === '' ? [] : json_decode($raw, true);
    if (!is_array($b)) json_error('طلب غير صالح.');
    return $b;
}

function in_str(string $k, string $default = ''): string
{
    $v = body()[$k] ?? $default;
    return is_scalar($v) ? trim((string) $v) : $default;
}

function in_bool(string $k): bool
{
    return filter_var(body()[$k] ?? false, FILTER_VALIDATE_BOOLEAN);
}

function qs(string $k, string $default = ''): string
{
    $v = $_GET[$k] ?? $default;
    return is_string($v) ? trim($v) : $default;
}

function is_uuid(string $v): bool
{
    return (bool) preg_match('/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i', $v);
}

function opt_uuid(string $v): ?string
{
    if ($v === '') return null;
    if (!is_uuid($v)) json_error('معرّف غير صالح.');
    return strtolower($v);
}

function enum_ok(string $group, string $v): bool
{
    return in_array($v, ENUMS[$group], true);
}

/** [limit, offset, page] from ?page= */
function paging(int $size = 20): array
{
    $page = max(1, (int) qs('page', '1'));
    return [$size, ($page - 1) * $size, $page];
}

function paged(array $rows, ?int $total, int $page, int $size): array
{
    return ['rows' => $rows, 'total' => $total ?? count($rows), 'page' => $page, 'pages' => max(1, (int) ceil(($total ?? 0) / $size))];
}

/** Run an RPC/insert and answer {ok:true} or the database's (Arabic) error message. */
function act(callable $fn, string $message): never
{
    try {
        $result = $fn();
    } catch (SupabaseError $e) {
        json_error($e->getMessage(), $e->status >= 400 && $e->status < 500 ? 422 : 502);
    }
    send_json(['ok' => true, 'message' => $message, 'result' => $result ?? null]);
}

/** Admin gate + act() in one call, for one-line action routes. */
function admin_act(callable $fn, string $message): never
{
    require_admin();
    act($fn, $message);
}

/** Fetch display names for a set of profile ids. */
function names_for(array $ids): array
{
    $ids = array_values(array_unique(array_filter($ids, fn ($i) => is_string($i) && is_uuid($i))));
    if (!$ids) return [];
    $out = [];
    foreach (db_select('profiles', 'select=id,display_name,role&id=in.(' . implode(',', $ids) . ')') as $p) {
        $out[$p['id']] = ['name' => $p['display_name'], 'role' => $p['role']];
    }
    return $out;
}

final class Router
{
    /** @var list<array{0:string,1:string,2:callable}> */
    private array $routes = [];

    public function get(string $pattern, callable $fn): void { $this->routes[] = ['GET', $pattern, $fn]; }
    public function post(string $pattern, callable $fn): void { $this->routes[] = ['POST', $pattern, $fn]; }

    public function dispatch(string $method, string $path): never
    {
        $path = '/' . trim($path, '/');
        $allowed = false;
        foreach ($this->routes as [$m, $pattern, $fn]) {
            $re = '~^' . preg_replace('~\{(\w+)\}~', '(?P<$1>[0-9a-fA-F-]{36})', $pattern) . '$~';
            if (!preg_match($re, $path, $match)) continue;
            $allowed = true;
            if ($m !== $method) continue;
            $params = array_filter($match, 'is_string', ARRAY_FILTER_USE_KEY);
            try {
                $fn(...array_map('strtolower', $params));
            } catch (SupabaseError $e) {
                json_error($e->getMessage(), $e->status === 404 ? 404 : 502);
            }
            json_error('No response', 500);
        }
        json_error($allowed ? 'Method not allowed' : 'Not found', $allowed ? 405 : 404);
    }
}
