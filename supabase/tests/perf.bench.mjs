// Query-latency benchmark for the app's hottest reads, run as real users so
// Row Level Security is in the measured path. Synthetic data only.
//
//   node perf.bench.mjs <migration.sql> [<migration.sql> ...]
//
// Prints P50 / P95 / P99 (ms) per query. Runs on PGlite (Postgres compiled to
// WASM, single process), so absolute numbers are slower than a real Supabase
// instance; compare runs with and without a migration, not against production.
import { PGlite } from '@electric-sql/pglite';
import fs from 'node:fs';

const sqlPaths = process.argv.slice(2).filter((a) => !a.startsWith('--'));
const ITER = Number(process.env.BENCH_ITER ?? 60);
const SCALE = Number(process.env.BENCH_SCALE ?? 1);
const db = new PGlite();

// ---- Supabase stubs (same as security.test.mjs) ---------------------------
await db.exec(`
create role anon nologin; create role authenticated nologin; create role service_role nologin bypassrls;
create schema auth; create schema storage; create schema extensions;
grant usage on schema auth, storage, public to anon, authenticated, service_role;
create table auth.users (id uuid primary key, email text, phone text, phone_confirmed_at timestamptz,
  raw_user_meta_data jsonb default '{}');
create function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claims', true)::jsonb ->> 'sub', '')::uuid $$;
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
const migrated = sqlPaths.map((p) => p.split(/[\\/]/).pop());

// ---- synthetic data -------------------------------------------------------
// 40 facilities, 2,000 beneficiaries, 400 donors; 20k requests, 8k donations,
// ~3k catalog rows (× BENCH_SCALE). Triggers are bypassed for bulk loading.
const N = {
  facilities: 40, bens: 2000 * SCALE, donors: 400 * SCALE,
  requests: 20000 * SCALE, donations: 8000 * SCALE,
};
const t0 = performance.now();
await db.exec(`
set session_replication_role = replica;
insert into auth.users (id, email, phone, phone_confirmed_at)
select gen_random_uuid(), 'u' || g || '@bench.test', '2010' || lpad(g::text, 7, '0'), now()
from generate_series(1, ${N.bens + N.donors + 80}) g;

with u as (select id, row_number() over (order by email) n from auth.users)
insert into public.profiles (id, display_name, role, account_status, governorate, onboarded)
select id, 'User ' || n,
       case when n <= ${N.bens} then 'beneficiary'::public.user_role
            when n <= ${N.bens + N.donors} then 'donor'
            when n <= ${N.bens + N.donors + 40} then 'pharmacist'
            when n <= ${N.bens + N.donors + 78} then 'doctor'
            else 'admin' end,
       'active', (array['Cairo','Giza','Alex','Aswan','Luxor'])[1 + n % 5], true
from u;

insert into public.facilities (id, name, type, governorate, address, owner_id, status)
select gen_random_uuid(), 'Pharmacy ' || g, 'pharmacy', (array['Cairo','Giza','Alex','Aswan','Luxor'])[1 + g % 5],
       'Street ' || g || ' long address', (select id from public.profiles where role = 'pharmacist' order by id offset g - 1 limit 1),
       'approved'
from generate_series(1, ${N.facilities}) g;

with f as (select id, row_number() over (order by id) n from public.facilities),
     p as (select id, row_number() over (order by id) n from public.profiles where role = 'pharmacist')
update public.profiles pr set facility_id = f.id from p join f on f.n = p.n where pr.id = p.id;

insert into public.professionals (user_id, full_name, specialty, license_number, workplace, years_experience, verified)
select id, 'Doctor ' || left(id::text, 6), 'gp', 'LIC' || left(id::text, 6), 'Hospital', 5, true
from public.profiles where role in ('doctor', 'pharmacist');

create temp table meds as
select g as mg, (array['panadol','augmentin','concor','glucophage','lipitor','nexium','zithromax','brufen',
                 'voltaren','cataflam','flagyl','ventolin','insulin','lasix','aspocid','plavix'])[1 + g % 16]
       || ' ' || (100 + g % 40) as name
from generate_series(0, 639) g;

with d as (select id, row_number() over (order by id) n from public.profiles where role = 'donor'),
     f as (select id, governorate, row_number() over (order by id) n from public.facilities)
insert into public.donations (id, donor_id, medicine_name, dosage_form, quantity, expiry_year, expiry_month,
                              governorate, dropoff_facility_id, photo_count, search_name, status, checks,
                              rejection_reason, created_at, updated_at)
select gen_random_uuid(), d.id, m.name, 'tablet', 1 + g % 5, 2028, 1 + g % 12, f.governorate, f.id, 1, m.name,
       (array['submitted','under_review','accepted','received','available','available','available','dispensed',
              'rejected','withdrawn'])[1 + g % 10]::public.donation_status,
       '{"expiryOk":"true","packagingOk":"true","storageOk":"true","notRestricted":"true"}'::jsonb,
       case when g % 10 = 8 then 'bench reason' end,
       now() - (g || ' minutes')::interval, now() - (g || ' minutes')::interval
from generate_series(1, ${N.donations}) g
join d on d.n = 1 + g % ${N.donors}
join f on f.n = 1 + g % ${N.facilities}
join meds m on m.mg = g % 640;

insert into public.catalog (donation_id, medicine_name, dosage_form, expiry_year, expiry_month, facility_id,
                            facility_name, governorate, search_name, listed_at)
select d.id, d.medicine_name, d.dosage_form, d.expiry_year, d.expiry_month, f.id, f.name, f.governorate,
       d.search_name, d.created_at
from public.donations d join public.facilities f on f.id = d.dropoff_facility_id
where d.status = 'available';

with b as (select id, row_number() over (order by id) n from public.profiles where role = 'beneficiary'),
     f as (select id, governorate, row_number() over (order by id) n from public.facilities),
     doc as (select id, row_number() over (order by id) n from public.profiles where role = 'doctor'),
     av as (select id, row_number() over (order by id) n from public.donations where status in ('available','dispensed'))
insert into public.requests (id, beneficiary_id, medicine_name, dosage_form, quantity, governorate, facility_id,
                             catalog_item_id, requires_prescription, prescription_files, prescription_hashes,
                             status, assigned_doctor_id, rejection_reason, info_request, created_at, updated_at)
select gen_random_uuid(), b.id, m.name, 'tablet', 1, f.governorate, f.id,
       case when g % 3 = 0 then av.id end, false, 0, '{}',
       (array['submitted','under_review','medical_review','pharmacy_review','approved','fulfilled','fulfilled',
              'rejected','cancelled','needs_info'])[1 + g % 10]::public.request_status,
       case when g % 4 = 0 then doc.id end,
       case when g % 10 = 7 then 'bench reason' end, case when g % 10 = 9 then 'need more info' end,
       now() - (g || ' minutes')::interval, now() - (g || ' minutes')::interval
from generate_series(1, ${N.requests}) g
join b on b.n = 1 + g % ${N.bens}
join f on f.n = 1 + g % ${N.facilities}
join doc on doc.n = 1 + g % 38
join meds m on m.mg = (g * 7) % 640
left join av on av.n = 1 + g % greatest((select count(*) from av), 1);

insert into public.notifications (user_id, type, title, body, created_at)
select r.beneficiary_id, 'request_status', 'bench', 'bench body', r.created_at from public.requests r;

set session_replication_role = origin;
analyze;
`);
const counts = (await db.query(`select (select count(*) from public.requests) requests,
  (select count(*) from public.donations) donations, (select count(*) from public.catalog) catalog,
  (select count(*) from public.notifications) notifications, (select count(*) from public.profiles) profiles`)).rows[0];

// ---- pick actors ----------------------------------------------------------
const one = async (sql) => (await db.query(sql)).rows[0];
const pharm = await one(`select p.id, p.facility_id from public.profiles p where role = 'pharmacist' order by id limit 1`);
const doc = await one(`select assigned_doctor_id id from public.requests where assigned_doctor_id is not null
                       group by 1 order by count(*) desc limit 1`);
const ben = await one(`select beneficiary_id id from public.requests group by 1 order by count(*) desc limit 1`);
const donor = await one(`select donor_id id from public.donations group by 1 order by count(*) desc limit 1`);
const adm = await one(`select id from public.profiles where role = 'admin' limit 1`);

async function as(uid, sql, params = []) {
  const claims = JSON.stringify({ sub: uid, role: 'authenticated', aal: 'aal1' });
  await db.exec(`reset role; select set_config('request.jwt.claims', '${claims}', false); set role authenticated;`);
  try { return await db.query(sql, params); } finally { await db.exec('reset role'); }
}

// The same shapes PostgREST builds for the app's screens.
const cases = [
  ['pharmacist: facility requests (top 200)', pharm.id,
    `select * from public.requests where facility_id = $1 order by updated_at desc limit 200`, [pharm.facility_id]],
  ['pharmacist: facility donations (top 200)', pharm.id,
    `select * from public.donations where dropoff_facility_id = $1 order by updated_at desc limit 200`, [pharm.facility_id]],
  ['doctor: assigned requests (top 200)', doc.id,
    `select * from public.requests where assigned_doctor_id = $1 order by updated_at desc limit 200`, [doc.id]],
  ['beneficiary: my requests (top 100)', ben.id,
    `select * from public.requests where beneficiary_id = $1 order by created_at desc limit 100`, [ben.id]],
  ['donor: my donations (top 100)', donor.id,
    `select * from public.donations where donor_id = $1 order by created_at desc limit 100`, [donor.id]],
  ['beneficiary: catalog newest (60)', ben.id,
    `select * from public.catalog order by listed_at desc limit 60`],
  ['beneficiary: catalog by governorate (60)', ben.id,
    `select * from public.catalog where governorate = 'Cairo' order by listed_at desc limit 60`],
  ['beneficiary: catalog search "pan" (60)', ben.id,
    `select * from public.catalog where search_name ilike '%pan%' order by listed_at desc limit 60`],
  ['beneficiary: notifications (top 100)', ben.id,
    `select * from public.notifications where user_id = $1 order by created_at desc limit 100`, [ben.id]],
  ['donor: my_impact()', donor.id, `select public.my_impact()`],
  ['admin: requests by status (top 100)', adm.id,
    `select * from public.requests where status = 'submitted' order by updated_at desc limit 100`],
  ['admin: donations newest page (20)', adm.id,
    `select * from public.donations order by created_at desc limit 20 offset 40`],
];

const pct = (xs, p) => xs[Math.min(xs.length - 1, Math.ceil((p / 100) * xs.length) - 1)];
const results = [];
for (const [label, uid, sql, params] of cases) {
  for (let i = 0; i < 5; i++) await as(uid, sql, params); // warm-up
  const times = [];
  let rowsOut = 0;
  for (let i = 0; i < ITER; i++) {
    const s = performance.now();
    const r = await as(uid, sql, params);
    times.push(performance.now() - s);
    rowsOut = r.rows.length;
  }
  times.sort((a, b) => a - b);
  results.push({ label, rows: rowsOut, p50: pct(times, 50), p95: pct(times, 95), p99: pct(times, 99) });
}

console.log(`# perf.bench — migrations: ${migrated.length} (last: ${migrated.at(-1)})`);
console.log(`# data: ${JSON.stringify(counts)}  seeded in ${((performance.now() - t0) / 1000).toFixed(1)}s, ${ITER} runs/query`);
console.log('| query | rows | P50 ms | P95 ms | P99 ms |');
console.log('|---|---:|---:|---:|---:|');
for (const r of results) {
  console.log(`| ${r.label} | ${r.rows} | ${r.p50.toFixed(2)} | ${r.p95.toFixed(2)} | ${r.p99.toFixed(2)} |`);
}
if (process.argv.includes('--json')) fs.writeFileSync(process.env.BENCH_OUT ?? 'bench.json', JSON.stringify({ counts, results }, null, 2));
