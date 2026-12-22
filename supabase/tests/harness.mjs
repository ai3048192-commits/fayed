// Shared PGlite harness: Supabase stubs (auth, storage, roles), migrations,
// and assertion helpers. Used by inventory.test.mjs (security.test.mjs keeps
// its own inline copy of the same setup).
import { PGlite } from '@electric-sql/pglite';
import fs from 'node:fs';

// Migration files: the arguments, or every ../migrations/*.sql in order (npm on
// Windows runs scripts through cmd.exe, which does not expand globs).
function migrationPaths(args) {
  const given = args.filter((a) => !a.includes('*'));
  if (given.length) return given;
  const dir = new URL('../migrations/', import.meta.url);
  return fs.readdirSync(dir).filter((f) => f.endsWith('.sql')).sort().map((f) => decodeURIComponent(new URL(f, dir).pathname).replace(/^\/([A-Za-z]:)/, '$1'));
}

export async function createDb(args) {
  const sqlPaths = migrationPaths(args);
  const db = new PGlite();
  await db.exec(`
create role anon nologin; create role authenticated nologin; create role service_role nologin bypassrls;
create schema auth; create schema storage; create schema extensions;
grant usage on schema auth, storage, public to anon, authenticated, service_role;
create table auth.users (id uuid primary key, email text, phone text, phone_confirmed_at timestamptz,
  raw_user_meta_data jsonb default '{}');
create function auth.uid() returns uuid language sql stable as $$
  select nullif(nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub', '')::uuid $$;
create function auth.jwt() returns jsonb language sql stable as $$
  select coalesce(nullif(current_setting('request.jwt.claims', true), ''), '{}')::jsonb $$;
grant execute on function auth.uid(), auth.jwt() to anon, authenticated;
create table storage.buckets (id text primary key, name text, public boolean, file_size_limit bigint, allowed_mime_types text[]);
create table storage.objects (id uuid primary key default gen_random_uuid(), bucket_id text, name text, owner uuid);
alter table storage.objects enable row level security;
grant select, insert, update, delete on storage.objects to authenticated;
create function storage.foldername(name text) returns text[] language sql immutable as $$
  select (string_to_array(name, '/'))[1:array_length(string_to_array(name, '/'),1)-1] $$;
create function storage.filename(name text) returns text language sql immutable as $$
  select (string_to_array(name, '/'))[array_length(string_to_array(name, '/'),1)] $$;
grant execute on all functions in schema storage to authenticated;
create publication supabase_realtime;
`);
  try { await db.exec(`create role postgres`); } catch {}
  for (const p of sqlPaths) await db.exec(fs.readFileSync(p, 'utf8'));
  return db;
}

export function helpers(db) {
  const ids = {};
  const u = (n) => (ids[n] ??= crypto.randomUUID());
  const stats = { pass: 0, fail: 0 };
  async function asUser(name, q, params = [], extra = {}) {
    const claims = JSON.stringify({ sub: name ? u(name) : '', role: 'authenticated', aal: 'aal1', ...extra });
    await db.exec(`reset role; select set_config('request.jwt.claims', '${claims}', false); set role authenticated;`);
    try { return await db.query(q, params); } finally { await db.exec('reset role'); }
  }
  async function admin(q, params = []) {
    await db.exec(`reset role; select set_config('request.jwt.claims', '', false);`);
    return db.query(q, params);
  }
  const ok = (label) => { stats.pass++; console.log('  ok   ', label); };
  const bad = (label, why) => { stats.fail++; console.log('  FAIL ', label, '->', why); };
  async function expectOk(label, fn) {
    try { const r = await fn(); ok(label); return r; } catch (e) { bad(label, e.message); }
  }
  async function expectErr(label, fn, re) {
    try { await fn(); bad(label, 'succeeded but should fail'); }
    catch (e) {
      if (re && !re.test(e.message)) bad(label, 'wrong error: ' + e.message);
      else { stats.pass++; console.log('  ok   ', label, '(' + e.message.slice(0, 70) + ')'); }
    }
  }
  async function rows(label, fn, n) {
    const r = await fn();
    r.rows.length === n ? ok(label + ' ' + n) : bad(label, `expected ${n} got ${r.rows.length}`);
    return r;
  }
  function check(label, cond, detail = '') { cond ? ok(label) : bad(label, detail); }
  async function signup(name, meta, phone) {
    await admin(`insert into auth.users (id, email, phone, phone_confirmed_at, raw_user_meta_data) values ($1,$2,$3,$4,$5)`,
      [u(name), name + '@x.test', phone ?? null, phone ? new Date() : null, JSON.stringify(meta)]);
  }
  return { u, asUser, admin, expectOk, expectErr, rows, check, signup, stats };
}
