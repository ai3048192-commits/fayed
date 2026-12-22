<?php
// FAYED admin API - the only PHP entry point. The React dashboard (index.html) calls it:
//   GET  api.php/overview      POST api.php/users/{id}/set   ...
// Every call runs with the signed-in admin's own Supabase session; the database
// re-checks the admin role and writes the audit log.
declare(strict_types=1);

require_once __DIR__ . '/../lib/api.php';

$method = $_SERVER['REQUEST_METHOD'];
$path = $_SERVER['PATH_INFO'] ?? ($_GET['r'] ?? '/');

// JSON only: a cross-site HTML form cannot send application/json without a CORS preflight.
if ($method === 'POST' && !str_starts_with(strtolower($_SERVER['CONTENT_TYPE'] ?? ''), 'application/json')) {
    json_error('Unsupported content type', 415);
}

start_session();
$router = new Router();
foreach (['session', 'overview', 'people', 'operations', 'moderation', 'system', 'broadcast', 'insights'] as $module) {
    (require __DIR__ . "/../lib/routes/$module.php")($router);
}
$router->dispatch($method, (string) $path);
