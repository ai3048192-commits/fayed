// Real concurrency test for stock reservations (needs a real PostgreSQL, not
// PGlite, because PGlite has a single connection). Two staff sessions reserve
// the same boxes at the same moment; exactly one may win.
//
//   PG_URL=postgres://postgres@127.0.0.1:54329/postgres node race.test.mjs ../migrations/*.sql
//
// Use a throwaway database: the script creates roles and schemas (auth,
// storage stubs) and loads every migration. Never point it at Supabase.
import fs from 'node:fs';
import pg from 'pg';

// Migration files: the arguments, or every ../migrations/*.sql in order (npm on
// Windows runs scripts through cmd.exe, which does not expand globs).
function migrationPaths(args) {
  const given = args.filter((a) => !a.includes('*'));
  if (given.length) return given;
  const dir = new URL('../migrations/', import.meta.url);
  return fs.readdirSync(dir).filter((f) => f.endsWith('.sql')).sort().map((f) => decodeURIComponent(new URL(f, dir).pathname).replace(/^\/([A-Za-z]:)/, '$1'));
}
const url = process.env.PG_URL;
if (!url) { console.error('PG_URL is required (a throwaway local database)'); process.exit(2); }
const pool = new pg.Pool({ connectionString: url, max: 4 });
const ids = {};
const u = (n) => (ids[n] ??= crypto.randomUUID());

const setup = await pool.connect();
const q = (s, p) => setup.query(s, p);
await q(`
create role anon nologin; create role authenticated nologin; create role service_role nologin bypassrls;
create schema auth; create schema storage; create schema extensions;
grant usage on schema auth, storage, public to anon, authenticated, service_role;
create table auth.users (id uuid primary key, email text, phone text, phone_confirmed_at timestamptz, raw_user_meta_data jsonb default '{}');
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
create publication supabase_realtime;`);
for (const p of migrationPaths(process.argv.slice(2))) await q(fs.readFileSync(p, 'utf8'));

async function as(client, name, sql, params = []) {
  const claims = JSON.stringify({ sub: u(name), role: 'authenticated', aal: 'aal1' });
  await client.query('reset role'); await client.query(`select set_config('request.jwt.claims', $1, false)`, [claims]); await client.query('set role authenticated');
  try { return await client.query(sql, params); } finally { await client.query('reset role'); }
}
async function signup(name, meta, phone) {
  await q(`insert into auth.users (id, email, phone, phone_confirmed_at, raw_user_meta_data) values ($1,$2,$3,$4,$5)`,
    [u(name), name + '@x.test', phone ?? null, phone ? new Date() : null, JSON.stringify(meta)]);
}

// fixtures: one pharmacy, one donation of 3 boxes, two requests of 2 boxes
await signup('adm', { display_name: 'Admin' });
await signup('pharm', { display_name: 'Pharm', role: 'pharmacist' });
await signup('pharm_b', { display_name: 'Pharm B', role: 'pharmacist' });
await signup('donor', { display_name: 'Donor', role: 'donor' }, '201000000001');
await signup('ben1', { display_name: 'Ben1' }, '201000000002');
await signup('ben2', { display_name: 'Ben2' }, '201000000003');
await q(`update public.profiles set role='admin', account_status='active' where id=$1`, [u('adm')]);
await q(`select set_config('request.jwt.claims', '', false)`);
await q(`select private.bootstrap_super_admin($1, 'adm@x.test')`, [u('adm')]);
const fac = (await as(setup, 'pharm', `insert into public.facilities (name, type, governorate, address) values ('Ph','pharmacy','Cairo','Street 12345') returning id`)).rows[0].id;
await as(setup, 'adm', `select public.admin_set_facility_status($1,'approved','ok ok')`, [fac]);
for (const p of ['pharm', 'pharm_b']) {
  await q(`update public.profiles set role='pharmacist', account_status='pending' where id=$1`, [u(p)]);
  await as(setup, p, `insert into public.professionals (full_name, specialty, license_number, workplace, years_experience) values ($1,'pharmacy',$1,'Workplace',5)`, ['Lic ' + p]);
  await as(setup, 'adm', `select public.admin_verify_professional($1,true,'ok ok')`, [u(p)]);
  await as(setup, 'adm', `select public.admin_set_user($1,'pharmacist','active',$2,'ok ok')`, [u(p), fac]);
}
const don = crypto.randomUUID();
await as(setup, 'donor', `insert into storage.objects (bucket_id, name) values ('donation-photos', $1)`, [u('donor') + '/' + don + '/0']);
await as(setup, 'donor', `select public.create_donation($1,'Panadol',null,'500mg','tablet',3,null,2028,6,null,'Cairo',$2,1)`, [don, fac]);
for (const [to, checks] of [['under_review', null], ['accepted', '{"expiryOk":true,"packagingOk":true,"storageOk":true,"notRestricted":true}'], ['received', null], ['available', null]])
  await as(setup, 'pharm', `select public.review_donation($1,$2,null,$3::jsonb)`, [don, to, checks]);
const reqs = [];
for (const b of ['ben1', 'ben2']) {
  const id = crypto.randomUUID();
  await as(setup, b, `select public.create_request($1,'Panadol',null,'500mg','tablet',2,null,'Cairo',$2,null,false,false,0,'{}','Ben','Addr')`, [id, fac]);
  await as(setup, 'pharm', `select public.staff_transition_request($1,'under_review')`, [id]);
  reqs.push(id);
}
setup.release();

// race: two sessions, two staff members, same donation, overlapping transactions
let pass = 0, fail = 0;
const check = (label, c, d = '') => { c ? (pass++, console.log('  ok   ', label)) : (fail++, console.log('  FAIL ', label, d)); };
console.log('\n# race: two pharmacists reserve 2 of the same 3 boxes at once');
const [a, b] = [await pool.connect(), await pool.connect()];
async function attempt(client, who, reqId, holdMs) {
  const claims = JSON.stringify({ sub: u(who), role: 'authenticated', aal: 'aal1' });
  await client.query('begin');
  try {
    await client.query(`select set_config('request.jwt.claims', $1, true)`, [claims]); await client.query('set local role authenticated');
    const r = await client.query(`select public.staff_reserve_stock($1,$2,2) x`, [reqId, don]);
    if (holdMs) await client.query(`select pg_sleep($1)`, [holdMs / 1000]); // keep the lock while the other one tries
    await client.query('commit');
    return { ok: true, x: r.rows[0].x, at: Date.now() };
  } catch (e) {
    await client.query('rollback');
    return { ok: false, error: e.message, at: Date.now() };
  }
}
const t0 = Date.now();
const [ra, rb] = await Promise.all([attempt(a, 'pharm', reqs[0], 800), attempt(b, 'pharm_b', reqs[1], 0)]);
console.log('    session A:', JSON.stringify(ra));
console.log('    session B:', JSON.stringify(rb));
check('exactly one reservation succeeded', [ra, rb].filter((r) => r.ok).length === 1);
const loser = ra.ok ? rb : ra;
check('the other waited for the lock and saw the real free quantity', /1 فقط/.test(loser.error ?? ''), loser.error);
check('loser waited for the winner to commit (row lock held)', loser.at - t0 >= 700, `${loser.at - t0} ms`);
const tot = await pool.query(`select coalesce(sum(quantity),0)::int s from public.stock_reservations where donation_id=$1 and status='reserved'`, [don]);
check('reserved total never exceeds the 3 boxes', tot.rows[0].s === 2, JSON.stringify(tot.rows[0]));
const cat = await pool.query(`select available_quantity from public.catalog where donation_id=$1`, [don]);
check('catalog shows 1 free box', cat.rows[0]?.available_quantity === 1, JSON.stringify(cat.rows));

console.log('\n# race: 10 parallel single-box reservations on 1 free box');
const extra = [];
for (let i = 0; i < 10; i++) {
  await q2(`insert into auth.users (id, email, phone, phone_confirmed_at, raw_user_meta_data) values ($1,$2,$3,now(),'{"display_name":"B"}')`,
    [u('x' + i), 'x' + i + '@x.test', '20100000020' + i]);
  const id = crypto.randomUUID();
  const c = await pool.connect();
  try {
    await as(c, 'x' + i, `select public.create_request($1,'Panadol',null,'500mg','tablet',1,null,'Cairo',$2,null,false,false,0,'{}','Ben','Addr')`, [id, fac]);
    await as(c, 'pharm', `select public.staff_transition_request($1,'under_review')`, [id]);
  } finally { c.release(); }
  extra.push(id);
}
async function q2(s, p) { return pool.query(s, p); }
const big = new pg.Pool({ connectionString: url, max: 10 });
const results = await Promise.all(extra.map(async (id) => {
  const c = await big.connect();
  try {
    await c.query('begin');
    await c.query(`select set_config('request.jwt.claims', $1, true)`,
      [JSON.stringify({ sub: u('pharm'), role: 'authenticated', aal: 'aal1' })]);
    await c.query('set local role authenticated');
    await c.query(`select public.staff_reserve_stock($1,$2,1)`, [id, don]);
    await c.query('commit');
    return true;
  } catch { await c.query('rollback'); return false; } finally { c.release(); }
}));
check('exactly 1 of 10 parallel reservations won the last box', results.filter(Boolean).length === 1, JSON.stringify(results));
const tot2 = await pool.query(`select coalesce(sum(quantity),0)::int s from public.stock_reservations where donation_id=$1 and status='reserved'`, [don]);
check('reserved total is exactly 3 of 3', tot2.rows[0].s === 3, JSON.stringify(tot2.rows[0]));

console.log('\n# race: two QR handovers of legacy requests linked to the same last box');
{
  const c = await pool.connect();
  try {
    await as(c, 'adm', `select public.admin_update_settings(true,false,'legal sign-off')`);
    const one = crypto.randomUUID();
    await as(c, 'donor', `insert into storage.objects (bucket_id, name) values ('donation-photos', $1)`, [u('donor') + '/' + one + '/0']);
    await as(c, 'donor', `select public.create_donation($1,'Brufen',null,'400mg','tablet',1,null,2028,6,null,'Cairo',$2,1)`, [one, fac]);
    for (const [to, checks] of [['under_review', null], ['accepted', '{"expiryOk":true,"packagingOk":true,"storageOk":true,"notRestricted":true}'], ['received', null], ['available', null]])
      await as(c, 'pharm', `select public.review_donation($1,$2,null,$3::jsonb)`, [one, to, checks]);
    const codes = [];
    for (let i = 0; i < 2; i++) {
      await c.query(`reset role`);
      await c.query(`insert into auth.users (id, email, phone, phone_confirmed_at, raw_user_meta_data) values ($1,$2,$3,now(),'{"display_name":"L"}')`,
        [u('legacy' + i), 'legacy' + i + '@x.test', '20100000030' + i]);
      const id = crypto.randomUUID();
      // old app: the beneficiary picks the catalog item; no reservation is made
      await as(c, 'legacy' + i, `select public.create_request($1,'Brufen',null,'400mg','tablet',1,null,'Cairo',$2,$3,false,false,0,'{}','Ben','Addr')`, [id, fac, one]);
      await as(c, 'pharm', `select public.staff_transition_request($1,'under_review')`, [id]);
      await as(c, 'pharm', `select public.staff_transition_request($1,'approved')`, [id]);
      codes.push((await as(c, 'legacy' + i, `select code from public.request_handovers where request_id=$1`, [id])).rows[0].code);
    }
    async function scan(client, who, code, holdMs) {
      await client.query('begin');
      try {
        await client.query(`select set_config('request.jwt.claims', $1, true)`, [JSON.stringify({ sub: u(who), role: 'authenticated', aal: 'aal1' })]);
        await client.query('set local role authenticated');
        const r = (await client.query(`select public.confirm_handover($1) r`, [code])).rows[0].r;
        if (holdMs) await client.query(`select pg_sleep($1)`, [holdMs / 1000]);
        await client.query('commit');
        return r;
      } catch (e) { await client.query('rollback'); return { ok: false, error: e.message }; }
    }
    const [h1, h2] = await Promise.all([scan(a, 'pharm', codes[0], 800), scan(b, 'pharm_b', codes[1], 0)]);
    console.log('    scan A:', JSON.stringify(h1));
    console.log('    scan B:', JSON.stringify(h2));
    check('exactly one handover succeeded', [h1, h2].filter((h) => h.ok === true).length === 1);
    const lost = h1.ok === true ? h2 : h1;
    check('the other was refused, not fulfilled with nothing in stock', /لم يعد متاحًا/.test(lost.error ?? ''), lost.error);
    const used = await pool.query(`select coalesce(sum(quantity),0)::int s from public.stock_reservations where donation_id=$1 and status='consumed'`, [one]);
    check('exactly the 1 box was consumed', used.rows[0].s === 1, JSON.stringify(used.rows[0]));
    const st = await pool.query(`select status from public.donations where id=$1`, [one]);
    check('donation dispensed once', st.rows[0].status === 'dispensed', st.rows[0].status);
  } finally { c.release(); }
}

a.release(); b.release(); await big.end(); await pool.end();
console.log(`\nRESULT: ${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);
