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
const sqlPaths = migrationPaths(process.argv.slice(2));
const db = new PGlite();

// ---- Supabase stubs -------------------------------------------------------
await db.exec(`
create role anon nologin; create role authenticated nologin; create role service_role nologin bypassrls;
create role postgres_admin;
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
// "postgres" role referenced by ALTER DEFAULT PRIVILEGES
try { await db.exec(`create role postgres`); } catch {}

for (const sqlPath of sqlPaths) {
  await db.exec(fs.readFileSync(sqlPath, 'utf8'));
  console.log('MIGRATION OK', sqlPath.split(/[\/]/).pop());
}

// ---- helpers --------------------------------------------------------------
const ids = {};
const u = (n) => (ids[n] ??= crypto.randomUUID());
async function asUser(name, q, params = [], extra = {}) {
  const claims = JSON.stringify({ sub: name ? u(name) : '', role: 'authenticated', aal: 'aal1', ...extra });
  await db.exec(`reset role; select set_config('request.jwt.claims', '${claims}', false); set role authenticated;`);
  try { return await db.query(q, params); } finally { await db.exec('reset role'); }
}
async function admin(q, params = []) {
  await db.exec(`reset role; select set_config('request.jwt.claims', '', false);`);
  return db.query(q, params);
}
let pass = 0, fail = 0;
async function expectOk(label, fn) {
  try { const r = await fn(); pass++; console.log('  ok   ', label); return r; }
  catch (e) { fail++; console.log('  FAIL ', label, '->', e.message); }
}
async function expectErr(label, fn, re) {
  try { await fn(); fail++; console.log('  FAIL ', label, '-> succeeded but should fail'); }
  catch (e) {
    if (re && !re.test(e.message)) { fail++; console.log('  FAIL ', label, '-> wrong error:', e.message); }
    else { pass++; console.log('  ok   ', label, '(' + e.message.slice(0, 70) + ')'); }
  }
}
async function rows(label, fn, n) {
  const r = await fn();
  if (r.rows.length === n) { pass++; console.log('  ok   ', label, n); }
  else { fail++; console.log('  FAIL ', label, 'expected', n, 'got', r.rows.length); }
  return r;
}

// ---- users ----------------------------------------------------------------
async function signup(name, meta, phone) {
  await admin(`insert into auth.users (id, email, phone, phone_confirmed_at, raw_user_meta_data)
               values ($1, $2, $3, $4, $5)`,
    [u(name), name + '@x.test', phone ?? null, phone ? new Date() : null, JSON.stringify(meta)]);
}
await signup('adm', { display_name: 'Admin', role: 'admin' });
await signup('adm2', { display_name: 'Admin2' });
await signup('donor', { display_name: 'Donor', role: 'donor' }, '201000000001');
await signup('ben', { display_name: 'Ben' }, '201000000002');
await signup('ben2', { display_name: 'Ben2' }, '201000000003');
await signup('nophone', { display_name: 'NoPhone' });
await signup('pharm', { display_name: 'Pharm', role: 'pharmacist' });
await signup('doc', { display_name: 'Doc', role: 'doctor' });
await signup('evil', { display_name: 'Evil', role: 'pharmacist' });

console.log('\n# signup / roles');
const p = await admin(`select role, account_status from public.profiles where id = $1`, [u('adm')]);
console.log('  admin metadata ignored ->', p.rows[0]);
if (p.rows[0].role !== 'beneficiary') fail++; else pass++;
await admin(`update public.profiles set role='admin', account_status='active' where id = any($1)`, [[u('adm'), u('adm2')]]);
await admin(`update public.profiles set role='beneficiary' where id = $1`, [u('nophone')]);

await expectErr('anon cannot read profiles', async () => {
  await db.exec(`set role anon`); try { await db.query('select * from public.profiles'); } finally { await db.exec('reset role'); }
}, /permission denied/);
await rows('user sees only own profile', () => asUser('ben', 'select * from public.profiles'), 1);
await rows('admin sees all profiles', () => asUser('adm', 'select * from public.profiles'), 9);
await expectErr('user cannot self-promote role', () => asUser('ben', `update public.profiles set role='admin' where id=auth.uid()`), /permission denied/);
await expectErr('user cannot change account_status', () => asUser('pharm', `update public.profiles set account_status='active' where id=auth.uid()`), /permission denied/);
await expectOk('user updates display name', () => asUser('ben', `update public.profiles set display_name='Ben B' where id=auth.uid()`));
await expectErr('switch role to admin refused', () => asUser('ben', `select public.switch_my_role('admin')`), /متبرع/);

console.log('\n# professionals & facilities');
await expectOk('pharmacist registers profile', () => asUser('pharm', `insert into public.professionals (full_name, specialty, license_number, workplace, years_experience, license_files) values ('Pharm One','pharmacy','LIC123','Workplace',5,1)`));
await expectOk('doctor registers profile (verified forced false)', () => asUser('doc', `insert into public.professionals (full_name, specialty, license_number, workplace, years_experience) values ('Doc One','gp','LIC9','Hospital',10)`));
await expectErr('client cannot set verified', () => asUser('doc', `update public.professionals set verified=true where user_id=auth.uid()`), /permission denied/);
await expectErr('beneficiary cannot create professional profile', () => asUser('ben', `insert into public.professionals (full_name, specialty, license_number, workplace, years_experience) values ('Ben X','gp','LIC9','Y',10)`), /مهني/);
const fac = await expectOk('pharmacist registers facility (forced pending)', () => asUser('pharm', `insert into public.facilities (name, type, governorate, address) values ('Ph1','pharmacy','Cairo','Street 12345') returning id, status`));
const facId = fac.rows[0].id; console.log('    status:', fac.rows[0].status);
await expectErr('pharmacist cannot register charity type', () => asUser('pharm', `insert into public.facilities (name, type, governorate, address) values ('C1','charity','Cairo','Street 12345')`), /نوع/);
await expectErr('beneficiary cannot register facility', () => asUser('ben', `insert into public.facilities (name, type, governorate, address) values ('X','pharmacy','Cairo','Street 12345')`), /للصيادلة/);
await rows('beneficiary cannot see pending facility', () => asUser('ben', 'select * from public.facilities'), 0);
await expectErr('non-admin cannot approve facility', () => asUser('pharm', `select public.admin_set_facility_status($1,'approved','ok ok')`, [facId]), /للمدير/);
await expectOk('admin approves facility', () => asUser('adm', `select public.admin_set_facility_status($1,'approved','checked license')`, [facId]));
await expectErr('admin cannot activate unverified pharmacist', () => asUser('adm', `select public.admin_set_user($1,'pharmacist','active',$2,'activate')`, [u('pharm'), facId]), /توثيق/);
await expectOk('admin verifies pharmacist', () => asUser('adm', `select public.admin_verify_professional($1,true,'license ok')`, [u('pharm')]));
await expectOk('admin activates pharmacist with facility', () => asUser('adm', `select public.admin_set_user($1,'pharmacist','active',$2,'activate')`, [u('pharm'), facId]));
await expectOk('admin verifies doctor', () => asUser('adm', `select public.admin_verify_professional($1,true,'license ok')`, [u('doc')]));
await expectOk('admin activates doctor', () => asUser('adm', `select public.admin_set_user($1,'doctor','active',null,'activate')`, [u('doc')]));
await expectErr('admin cannot change own role', () => asUser('adm', `select public.admin_set_user($1,'donor','active',null,'self')`, [u('adm')]), /بنفسه/);
await expectErr('license frozen after verification', () => asUser('doc', `update public.professionals set license_number='NEW99' where user_id=auth.uid()`), /مقفلة/);
await rows('beneficiary sees approved facility', () => asUser('ben', 'select * from public.facilities'), 1);

console.log('\n# donations');
const donId = crypto.randomUUID();
const donArgs = [donId, 'Panadol', null, '500mg', 'tablet', 2, null, 2030, 5, null, 'Cairo', facId, 1];
const donSql = `select public.create_donation($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13)`;
await expectErr('donation without photos refused', () => asUser('donor', donSql, donArgs), /صور/);
await expectErr('cannot upload photo to someone else folder', () => asUser('ben', `insert into storage.objects (bucket_id, name) values ('donation-photos', $1)`, [u('donor') + '/' + donId + '/0']), /row-level security/);
await expectOk('donor uploads photo', () => asUser('donor', `insert into storage.objects (bucket_id, name) values ('donation-photos', $1)`, [u('donor') + '/' + donId + '/0']));
await expectErr('beneficiary cannot donate', () => asUser('ben', donSql, donArgs), /المتبرعين/);
await expectErr('expiry too close refused', () => asUser('donor', donSql, [...donArgs.slice(0, 7), 2026, 12, ...donArgs.slice(9)]), /شهرين/);
await expectOk('donor creates donation', () => asUser('donor', donSql, donArgs));
await expectErr('direct insert into donations refused', () => asUser('donor', `insert into public.donations (donor_id, medicine_name, dosage_form, quantity, expiry_year, expiry_month, governorate, dropoff_facility_id, photo_count, search_name) values (auth.uid(),'X','tab',1,2030,1,'Cairo',$1,1,'x')`, [facId]), /permission denied/);
await expectErr('direct status update refused', () => asUser('donor', `update public.donations set status='available'`), /permission denied/);
await rows('beneficiary cannot see donation', () => asUser('ben', 'select * from public.donations'), 0);
await rows('pharmacist sees facility donation', () => asUser('pharm', 'select * from public.donations'), 1);
await expectErr('skip transition submitted->available refused', () => asUser('pharm', `select public.review_donation($1,'available')`, [donId]), /غير مسموح/);
await expectOk('pharmacist: under_review', () => asUser('pharm', `select public.review_donation($1,'under_review')`, [donId]));
await expectErr('accept without checks refused', () => asUser('pharm', `select public.review_donation($1,'accepted')`, [donId]), /الفحص/);
await expectOk('pharmacist: accepted with checks', () => asUser('pharm', `select public.review_donation($1,'accepted',null,'{"expiryOk":true,"packagingOk":true,"storageOk":true,"notRestricted":true}')`, [donId]));
await expectOk('pharmacist: received', () => asUser('pharm', `select public.review_donation($1,'received')`, [donId]));
await expectOk('pharmacist: available', () => asUser('pharm', `select public.review_donation($1,'available')`, [donId]));
const cat = await rows('catalog visible to beneficiary', () => asUser('ben', 'select * from public.catalog'), 1);
console.log('    catalog columns:', Object.keys(cat.rows[0] ?? {}).join(','));
await expectErr('dispense blocked while disabled', () => asUser('pharm', `select public.review_donation($1,'dispensed')`, [donId]), /الصرف/);
await rows('donor got notifications', () => asUser('donor', 'select * from public.notifications'), 4);

console.log('\n# requests');
const reqId = crypto.randomUUID();
const h1 = 'a'.repeat(64);
const reqSql = `select public.create_request($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15,$16)`;
const reqArgs = (id, hashes = [h1]) => [id, 'Panadol', null, null, 'tablet', 1, null, 'Cairo', facId, donId, false, true, hashes.length, hashes, 'Ben B', 'Addr'];
await expectErr('request without uploaded rx refused', () => asUser('ben', reqSql, reqArgs(reqId)), /الروشتة/);
await expectOk('ben uploads rx', () => asUser('ben', `insert into storage.objects (bucket_id, name) values ('prescriptions', $1)`, [u('ben') + '/' + reqId + '/0']));
await expectErr('rx bad filename refused', () => asUser('ben', `insert into storage.objects (bucket_id, name) values ('prescriptions', $1)`, [u('ben') + '/' + reqId + '/evil.php']), /row-level security/);
await expectErr('no phone verified refused', () => asUser('nophone', reqSql, reqArgs(crypto.randomUUID())), /الهاتف/);
await expectOk('ben creates request', () => asUser('ben', reqSql, reqArgs(reqId)));
const reqId2 = crypto.randomUUID();
await expectErr('rate limit 10 min', () => asUser('ben', reqSql, reqArgs(reqId2)), /10 دقائق/);
await expectErr('cannot upload rx after request exists', () => asUser('ben', `insert into storage.objects (bucket_id, name) values ('prescriptions', $1)`, [u('ben') + '/' + reqId + '/1']), /row-level security/);
// ben2 reuses same prescription hash
const reqId3 = crypto.randomUUID();
await asUser('ben2', `insert into storage.objects (bucket_id, name) values ('prescriptions', $1)`, [u('ben2') + '/' + reqId3 + '/0']);
await expectOk('ben2 creates request with same rx', () => asUser('ben2', reqSql, reqArgs(reqId3)));
const flags = await admin('select risk_flags from public.requests where id=$1', [reqId3]);
console.log('    risk flags:', flags.rows[0].risk_flags);
flags.rows[0].risk_flags.includes('duplicate_prescription_other_account') ? pass++ : fail++;

await rows('ben sees only own request', () => asUser('ben', 'select * from public.requests'), 1);
await rows('pharmacist sees facility requests', () => asUser('pharm', 'select * from public.requests'), 2);
await rows('doctor sees nothing before assignment', () => asUser('doc', 'select * from public.requests'), 0);
await rows('contact phone from auth', () => asUser('ben', `select * from public.request_contacts where phone = '+201000000002'`), 1);
await rows('ben2 cannot read ben request rx', () => asUser('ben2', `select * from storage.objects where bucket_id='prescriptions'`), 1);
await rows('pharmacist reads both rx', () => asUser('pharm', `select * from storage.objects where bucket_id='prescriptions'`), 2);

await expectOk('pharmacist: under_review', () => asUser('pharm', `select public.staff_transition_request($1,'under_review')`, [reqId]));
await expectErr('needs_info without text refused', () => asUser('pharm', `select public.staff_transition_request($1,'needs_info')`, [reqId]), /مطلوب/);
await expectOk('pharmacist: medical_review', () => asUser('pharm', `select public.staff_transition_request($1,'medical_review')`, [reqId]));
await expectErr('doctor not assigned cannot act', () => asUser('doc', `select public.staff_transition_request($1,'pharmacy_review')`, [reqId]), /غير مصرح/);
await expectOk('admin assigns doctor', () => asUser('adm', `select public.admin_assign_request($1,$2,null,'assign doc')`, [reqId, u('doc')]));
await rows('doctor sees assigned request', () => asUser('doc', 'select * from public.requests'), 1);
await rows('doctor CANNOT read contact', () => asUser('doc', 'select * from public.request_contacts'), 0);
await rows('doctor reads rx file', () => asUser('doc', `select * from storage.objects where bucket_id='prescriptions'`), 1);
await expectOk('doctor writes note', () => asUser('doc', `insert into public.request_notes (request_id, body) values ($1,'looks fine')`, [reqId]));
await expectErr('beneficiary cannot write note', () => asUser('ben', `insert into public.request_notes (request_id, body) values ($1,'hi')`, [reqId]), /row-level security/);
await rows('beneficiary cannot read notes', () => asUser('ben', 'select * from public.request_notes'), 0);
await expectErr('notes are immutable', () => admin('delete from public.request_notes'), /permission denied|غير قابل/);
await expectErr('doctor cannot approve directly', () => asUser('doc', `select public.staff_transition_request($1,'approved')`, [reqId]), /غير مسموح/);
await expectOk('doctor: pharmacy_review', () => asUser('doc', `select public.staff_transition_request($1,'pharmacy_review')`, [reqId]));
await expectOk('pharmacist: approved', () => asUser('pharm', `select public.staff_transition_request($1,'approved')`, [reqId]));
await expectErr('fulfil blocked while dispensing disabled', () => asUser('pharm', `select public.staff_transition_request($1,'fulfilled')`, [reqId]), /الصرف/);
await expectErr('MFA required to enforce MFA', () => asUser('adm', `select public.admin_update_settings(true,true,'go live')`), /MFA/);
await expectOk('admin enables dispensing', () => asUser('adm', `select public.admin_update_settings(true,false,'legal sign-off')`));
const engagement = sqlPaths.some((s) => s.includes('engagement'));
if (!engagement) {
  await expectOk('pharmacist: fulfilled', () => asUser('pharm', `select public.staff_transition_request($1,'fulfilled')`, [reqId]));
} else {
  // QR handover receipt: fulfilment only by scanning the beneficiary's code
  await expectErr('fulfil without QR refused', () => asUser('pharm', `select public.staff_transition_request($1,'fulfilled')`, [reqId]), /QR/);
  await rows('pharmacist cannot read handover code', () => asUser('pharm', 'select * from public.request_handovers'), 0);
  await rows('ben2 cannot read ben handover code', () => asUser('ben2', 'select * from public.request_handovers'), 0);
  const ho = await rows('ben reads own receipt code', () => asUser('ben', 'select code from public.request_handovers where request_id=$1', [reqId]), 1);
  const code = ho.rows[0]?.code;
  await expectErr('beneficiary cannot confirm handover', () => asUser('ben', 'select public.confirm_handover($1)', [code]), /صيدلي/);
  await expectErr('doctor cannot confirm handover', () => asUser('doc', 'select public.confirm_handover($1)', [code]), /صيدلي/);
  const bad = await asUser('pharm', `select public.confirm_handover('ABCDEF012345') r`);
  bad.rows[0].r.ok === false ? (pass++, console.log('  ok    wrong code rejected')) : (fail++, console.log('  FAIL  wrong code accepted'));
  const good = await asUser('pharm', 'select public.confirm_handover($1) r', ['fayed:handover:' + reqId + ':' + code]);
  good.rows[0].r.ok === true ? (pass++, console.log('  ok    QR payload confirms handover')) : (fail++, console.log('  FAIL  QR confirm', good.rows[0].r));
  const again = await asUser('pharm', 'select public.confirm_handover($1) r', [code]);
  again.rows[0].r.ok === false ? (pass++, console.log('  ok    code cannot be reused')) : (fail++, console.log('  FAIL  reused code'));
  await rows('request fulfilled + receipt confirmed', () => admin(`select 1 from public.requests r join public.request_handovers h on h.request_id=r.id where r.id=$1 and r.status='fulfilled' and h.confirmed_by=$2`, [reqId, u('pharm')]), 1);
  // 1 of the donation's 2 boxes was handed over: the other box stays listed
  // (before 20261222200000 the whole donation was wrongly marked dispensed).
  await rows('1 of 2 boxes consumed, donation still available', () => admin(`select 1 from public.donations d join public.catalog c on c.donation_id=d.id where d.id=$1 and d.status='available' and c.available_quantity=1`, [donId]), 1);
  await rows('consumed reservation recorded', () => admin(`select 1 from public.stock_reservations where request_id=$1 and status='consumed' and quantity=1`, [reqId]), 1);
  await rows('donor told the box reached a patient', () => asUser('donor', `select 1 from public.notifications where type='donation_dispensed'`), 1);
  await admin(`insert into public.handover_failures (user_id) select $1 from generate_series(1,8)`, [u('pharm')]);
  await expectErr('brute force throttled', () => asUser('pharm', `select public.confirm_handover('000000000000')`), /محاولات/);
  await admin(`delete from public.handover_failures`);
}
await rows('ben timeline events', () => asUser('ben', 'select * from public.request_events where request_id=$1', [reqId]), 6);

console.log('\n# reject / appeal');
await expectOk('pharmacist: under_review (ben2)', () => asUser('pharm', `select public.staff_transition_request($1,'under_review')`, [reqId3]));
await expectErr('reject without reason refused', () => asUser('pharm', `select public.staff_transition_request($1,'rejected')`, [reqId3]), /مطلوب/);
await expectOk('pharmacist rejects with reason', () => asUser('pharm', `select public.staff_transition_request($1,'rejected','duplicate prescription')`, [reqId3]));
await expectOk('ben2 appeals', () => asUser('ben2', `select public.appeal_request($1,'this is my own prescription')`, [reqId3]));
await expectErr('second appeal refused', () => asUser('ben2', `select public.appeal_request($1,'again again again')`, [reqId3]), /التظلم/);

console.log('\n# admin MFA / audit / misc');
await admin(`update public.platform_settings set require_admin_mfa = true`);
await rows('admin aal1 loses admin read when MFA enforced', () => asUser('adm', 'select * from public.audit_logs'), 0);
const al = await rows('admin aal2 reads audit log', () => asUser('adm', 'select * from public.audit_logs', [], { aal: 'aal2' }), (await admin('select * from public.audit_logs')).rows.length);
await expectErr('audit log immutable even for owner', () => admin('delete from public.audit_logs'), /غير قابل/);
await expectErr('client cannot insert audit log', () => asUser('adm', `insert into public.audit_logs (action, target_type, target_id) values ('x','user','y')`, [], { aal: 'aal2' }), /permission denied/);
await expectErr('client cannot insert notification', () => asUser('pharm', `insert into public.notifications (user_id, type, title) values ($1,'xx','spoof')`, [u('ben')]), /permission denied/);
await expectOk('user marks notification read', () => asUser('ben', `update public.notifications set read = true`));
await expectErr('user cannot edit notification text', () => asUser('ben', `update public.notifications set title='x'`), /permission denied/);
await expectOk('register device token', () => asUser('ben', `select public.register_device_token('fcm_token_aaaaaaaaaaaaaaaaaaaa:bbb','android')`));
await expectOk('token moves to new user on same device', () => asUser('ben2', `select public.register_device_token('fcm_token_aaaaaaaaaaaaaaaaaaaa:bbb','android')`));
await rows('old user no longer owns token', () => asUser('ben', 'select * from public.device_tokens'), 0);
await expectOk('user files report', () => asUser('ben', `insert into public.reports (target_type, target_id, reason) values ('app','','bug report')`));
await expectErr('report cannot set status', () => asUser('ben', `insert into public.reports (target_type, reason, status) values ('app','spam','resolved')`), /permission denied/);
await expectOk('admin_stats', () => asUser('adm', 'select public.admin_stats()', [], { aal: 'aal2' }));
await expectErr('non-admin admin_stats refused', () => asUser('ben', 'select public.admin_stats()'), /للمدير/);
await expectErr('authenticated cannot call private.audit', () => asUser('ben', `select private.audit('x','user','y',null)`), /permission denied/);
await expectOk('suspend user', () => asUser('adm', `select public.admin_set_user($1,'beneficiary','suspended',null,'abuse')`, [u('ben2')], { aal: 'aal2' }));
await rows('suspended user loses catalog', () => asUser('ben2', 'select * from public.catalog'), 0);

console.log('\n# onboarding (complete_profile)');
if (sqlPaths.length > 1) {
  await signup('fresh', {});
  await rows('fresh profile is not onboarded', () => admin(`select 1 from public.profiles where id = $1 and not onboarded`, [u('fresh')]), 1);
  await expectErr('cannot choose admin at onboarding', () => asUser('fresh', `select public.complete_profile('Fresh User','admin','القاهرة','ar')`), /نوع الحساب/);
  await expectErr('client cannot set onboarded directly', () => asUser('fresh', `update public.profiles set onboarded = true`), /permission denied/);
  await expectOk('fresh completes profile as doctor', () => asUser('fresh', `select public.complete_profile('Fresh User','doctor','القاهرة','en')`));
  const fp = await admin(`select role, account_status, onboarded from public.profiles where id = $1`, [u('fresh')]);
  if (fp.rows[0].role === 'doctor' && fp.rows[0].account_status === 'pending' && fp.rows[0].onboarded) { pass++; console.log('  ok    doctor starts pending'); }
  else { fail++; console.log('  FAIL  doctor must start pending', fp.rows[0]); }
  await expectErr('onboarding cannot run twice (role escalation)', () => asUser('fresh', `select public.complete_profile('Fresh User','donor','القاهرة','ar')`), /بالفعل/);
}

console.log('\n# content, feedback, bans, avatars, locations');
if (sqlPaths.length > 2) {
  await admin(`update public.platform_settings set require_admin_mfa = false`);
  const asAnon = async (q, params = []) => {
    await db.exec(`reset role; select set_config('request.jwt.claims', '', false); set role anon;`);
    try { return await db.query(q, params); } finally { await db.exec('reset role'); }
  };
  await rows('anon reads about pages', () => asAnon(`select * from public.app_pages where slug in ('about_us','about_app','privacy','security')`), 4);
  await expectOk('anon reads contact info', () => asAnon('select * from public.contact_info'));
  const faqCount = (await admin(`select count(*)::int n from public.help_items where kind='faq' and published`)).rows[0].n;
  await rows('anon reads published FAQ', () => asAnon(`select * from public.help_items where kind='faq'`), faqCount);
  await expectErr('anon cannot edit pages', () => asAnon(`update public.app_pages set body_ar='x'`), /permission denied/);
  await expectErr('anon cannot read feedback', () => asAnon('select * from public.feedback'), /permission denied/);
  await expectErr('anon cannot read banned emails', () => asAnon('select * from public.banned_emails'), /permission denied/);
  await expectErr('user cannot edit page directly', () => asUser('ben', `update public.app_pages set body_ar='x'`), /permission denied/);
  await expectErr('user cannot call admin_save_page', () => asUser('ben', `select public.admin_save_page('about_us','عنوان','نص')`), /للمدير/);
  await expectOk('admin edits about us', () => asUser('adm', `select public.admin_save_page('about_us','من نحن','نص جديد','About','New')`));
  await rows('page updated', () => admin(`select 1 from public.app_pages where slug='about_us' and body_ar='نص جديد'`), 1);
  await expectErr('unknown page slug refused', () => asUser('adm', `select public.admin_save_page('hack','عنوان','نص')`), /check/);
  const hi = await expectOk('admin adds hidden FAQ', () => asUser('adm', `select public.admin_save_help_item(null,'faq','سؤال مخفي','جواب','','',5,false) as id`));
  await rows('anon does not see hidden FAQ', () => asAnon(`select * from public.help_items where title_ar='سؤال مخفي'`), 0);
  await rows('admin sees hidden FAQ', () => asUser('adm', `select * from public.help_items where title_ar='سؤال مخفي'`), 1);
  await expectOk('admin deletes FAQ', () => asUser('adm', `select public.admin_delete_help_item($1)`, [hi.rows[0].id]));
  await expectOk('admin saves contact info', () => asUser('adm', `select public.admin_save_contact_info('info@fayed.app','+20 100 000 0000','+201000000000','القاهرة',null,'9 - 5',null,'https://fayed.app',null)`));
  await expectErr('contact website must be https', () => asUser('adm', `select public.admin_save_contact_info(null,null,null,null,null,null,null,'http://x.y',null)`), /check/);

  // feedback
  const fb = await expectOk('user sends complaint', () => asUser('ben', `select public.submit_feedback('complaint','تأخير الطلب','الطلب متأخر منذ أسبوع كامل') as id`));
  await expectErr('feedback message too short', () => asUser('ben', `select public.submit_feedback('suggestion','فكرة','قصير')`), /الرسالة/);
  await expectErr('user cannot insert feedback directly', () => asUser('ben', `insert into public.feedback (kind, subject, message) values ('complaint','abc','0123456789')`), /permission denied/);
  await rows('other user cannot see complaint', () => asUser('ben2', 'select * from public.feedback'), 0);
  await rows('author sees complaint', () => asUser('ben', 'select * from public.feedback'), 1);
  await rows('admins notified of feedback', () => admin(`select 1 from public.notifications where type='feedback_new'`), 2);
  await expectErr('user cannot reply to feedback', () => asUser('ben', `select public.admin_reply_feedback($1,'closed','تم')`, [fb.rows[0].id]), /للمدير/);
  await expectOk('admin replies to feedback', () => asUser('adm', `select public.admin_reply_feedback($1,'closed','تم حل المشكلة')`, [fb.rows[0].id]));
  await rows('author notified of reply', () => admin(`select 1 from public.notifications where user_id=$1 and type='feedback_reply'`, [u('ben')]), 1);

  // avatars
  await expectOk('user bumps avatar_version', () => asUser('ben', `update public.profiles set avatar_version = avatar_version + 1 where id = auth.uid()`));
  await expectOk('user uploads own avatar', () => asUser('ben', `insert into storage.objects (bucket_id, name) values ('avatars', $1)`, [u('ben') + '/avatar']));
  await expectErr('user cannot upload avatar for another user', () => asUser('ben', `insert into storage.objects (bucket_id, name) values ('avatars', $1)`, [u('ben2') + '/avatar']), /row-level security/);
  await expectErr('avatar name is fixed', () => asUser('ben', `insert into storage.objects (bucket_id, name) values ('avatars', $1)`, [u('ben') + '/evil.html']), /row-level security/);
  await rows('other user cannot read avatar', () => asUser('ben2', `select * from storage.objects where bucket_id='avatars'`), 0);

  // locations
  await expectOk('admin sets facility location', () => asUser('adm', `select public.set_facility_location($1, 30.05, 31.24, '9 ص - 10 م')`, [facId]));
  await expectErr('stranger cannot set facility location', () => asUser('ben', `select public.set_facility_location($1, 1, 1, null)`, [facId]), /غير مسموح/);
  const locs = await expectOk('anon lists facility locations', () => asAnon(`select * from public.facility_locations(null)`));
  if (locs && locs.rows.every((r) => !('owner_id' in r))) { pass++; console.log('  ok    locations expose no owner'); } else { fail++; console.log('  FAIL  locations leak owner'); }

  // bans
  await expectErr('beneficiary cannot request ban', () => asUser('ben2', `select public.staff_request_ban('request',$1,'سلوك مسيء ومتكرر جدا')`, [reqId]), /متاح/);
  await expectErr('doctor needs a reason of 10+ chars', () => asUser('doc', `select public.staff_request_ban('request',$1,'قصير')`, [reqId]), /سبب/);
  const br = await expectOk('assigned doctor requests ban of beneficiary', () => asUser('doc', `select public.staff_request_ban('request',$1,'روشتة مزورة بشكل واضح') as id`, [reqId]));
  await expectErr('duplicate pending ban request refused', () => asUser('doc', `select public.staff_request_ban('request',$1,'روشتة مزورة بشكل واضح')`, [reqId]), /بالفعل/);
  await expectErr('doctor cannot list ban requests with emails', () => asUser('doc', `select * from public.admin_ban_requests('pending')`), /للمدير/);
  await rows('doctor sees own ban request', () => asUser('doc', 'select * from public.ban_requests'), 1);
  await rows('admin lists pending ban requests with email', () => asUser('adm', `select * from public.admin_ban_requests('pending') where user_email = 'ben@x.test'`), 1);
  await expectOk('admin approves ban', () => asUser('adm', `select public.admin_decide_ban($1, true, 'تأكيد التزوير')`, [br.rows[0].id]));
  await rows('beneficiary suspended', () => admin(`select 1 from public.profiles where id=$1 and account_status='suspended'`, [u('ben')]), 1);
  await rows('email banned', () => admin(`select 1 from public.banned_emails where email='ben@x.test'`), 1);
  await expectErr('banned email cannot sign up again', () => admin(`insert into auth.users (id, email) values (gen_random_uuid(), 'BEN@x.test')`), /محظور/);
  await expectErr('banned email cannot sign up with +tag', () => admin(`insert into auth.users (id, email) values (gen_random_uuid(), 'ben+2@x.test')`), /محظور/);
  await expectErr('cannot change email to a banned one', () => admin(`update auth.users set email='ben@x.test' where id=$1`, [u('ben2')]), /محظور/);
  const chk = await asAnon(`select public.is_email_banned('ben@x.test') b, public.is_email_banned('ben2@x.test') c`);
  if (chk.rows[0].b === true && chk.rows[0].c === false) { pass++; console.log('  ok    is_email_banned'); } else { fail++; console.log('  FAIL  is_email_banned', chk.rows[0]); }
  await expectErr('admin cannot be banned', () => asUser('adm', `select public.admin_ban_user($1,'test reason')`, [u('adm2')]), /مدير/);
  await expectOk('admin bans gmail user directly', async () => {
    await admin(`insert into auth.users (id, email) values ($1, 'john.doe@gmail.com')`, [u('gm')]);
    return asUser('adm', `select public.admin_ban_user($1,'إساءة متكررة')`, [u('gm')]);
  });
  await expectErr('gmail dots/plus variants blocked', () => admin(`insert into auth.users (id, email) values (gen_random_uuid(), 'JohnDoe+new@googlemail.com')`), /محظور/);
  await expectErr('user cannot unban', () => asUser('ben2', `select public.admin_unban_email('ben@x.test','خطأ')`), /للمدير/);
  await expectOk('admin unbans email', () => asUser('adm', `select public.admin_unban_email('ben@x.test','قرار خاطئ')`));
  await rows('unbanned beneficiary active again', () => admin(`select 1 from public.profiles where id=$1 and account_status='active'`, [u('ben')]), 1);
  await expectOk('unbanned email can sign up again', () => admin(`insert into auth.users (id, email) values (gen_random_uuid(), 'ben+3@x.test')`));
  const st = await asUser('adm', 'select public.admin_stats() s');
  if ('pending_bans' in st.rows[0].s && 'open_feedback' in st.rows[0].s) { pass++; console.log('  ok    admin_stats has new counters'); } else { fail++; console.log('  FAIL  admin_stats'); }
}

if (sqlPaths.length > 3) {
  console.log('\n-- app config / branding');
  const asAnon = async (q, params = []) => {
    await db.exec(`reset role; select set_config('request.jwt.claims', '', false); set role anon;`);
    try { return await db.query(q, params); } finally { await db.exec('reset role'); }
  };
  await rows('anon reads app config', () => asAnon('select app_name_ar, primary_color from public.app_config'), 1);
  await expectErr('anon cannot edit app config', () => asAnon(`update public.app_config set app_name_ar='x'`), /permission denied/);
  await expectErr('user cannot edit app config directly', () => asUser('ben2', `update public.app_config set app_name_ar='xx'`), /permission denied/);
  await expectErr('user cannot save app config', () => asUser('ben2', `select public.admin_save_app_config('{"app_name_ar":"اسم"}')`), /للمدير/);
  await expectOk('admin saves app config', () => asUser('adm', `select public.admin_save_app_config($1)`, [JSON.stringify({
    app_name_ar: 'فايض الجديد', primary_color: '#0E7A55', hotline: '+20 15000', maintenance_mode: true,
    android_url: 'https://play.google.com/store/apps/details?id=x', tagline_ar: 'شعار', latest_version: '1.2.0' })]));
  const c = (await admin('select * from public.app_config')).rows[0];
  if (c.app_name_ar === 'فايض الجديد' && c.primary_color === '#0E7A55' && c.maintenance_mode === true && c.hotline === '+20 15000' && c.app_name_en === 'Life for Others') { pass++; console.log('  ok    app config saved, untouched keys kept'); }
  else { fail++; console.log('  FAIL  app config values', c); }
  await expectOk('empty string clears a field', () => asUser('adm', `select public.admin_save_app_config('{"tagline_ar":""}')`));
  await rows('tagline cleared, other values kept', () => admin('select 1 from public.app_config where tagline_ar is null and maintenance_mode'), 1);
  await expectErr('bad color refused', () => asUser('adm', `select public.admin_save_app_config('{"primary_color":"red"}')`), /check constraint/);
  await expectErr('http link refused', () => asUser('adm', `select public.admin_save_app_config('{"instagram":"http://x"}')`), /check constraint/);
  await expectErr('bad version refused', () => asUser('adm', `select public.admin_save_app_config('{"min_version":"v1"}')`), /check constraint/);
  await expectOk('unknown keys are ignored', () => asUser('adm', `select public.admin_save_app_config('{"updated_by":null,"id":false,"logo_path":"x"}')`));
  await rows('row intact after unknown keys', () => admin(`select 1 from public.app_config where id and logo_path is null`), 1);
  await expectErr('user cannot upload logo', () => asUser('ben2', `insert into storage.objects (bucket_id, name) values ('branding', 'logo')`), /row-level security/);
  await expectErr('admin logo name is fixed', () => asUser('adm', `insert into storage.objects (bucket_id, name) values ('branding', 'x.html')`), /row-level security/);
  await expectOk('admin uploads logo', () => asUser('adm', `insert into storage.objects (bucket_id, name) values ('branding', 'logo')`));
  await expectOk('admin sets logo', () => asUser('adm', 'select public.admin_set_logo(true)'));
  await rows('logo saved with new version', () => admin(`select 1 from public.app_config where logo_path='logo' and logo_version=1`), 1);
  await expectErr('user cannot set logo', () => asUser('ben2', 'select public.admin_set_logo(false)'), /للمدير/);
  await rows('settings changes are audited', () => admin(`select 1 from public.audit_logs where action in ('settings.app','settings.logo')`), 4);
}

if (sqlPaths.some((s) => s.includes('broadcasts'))) {
  console.log('\n# broadcasts');
  await admin(`update public.profiles set governorate='الجيزة' where id = $1`, [u('doc')]);
  await expectErr('user cannot count broadcast audience', () => asUser('ben', 'select public.admin_broadcast_count()'), /للمدير/);
  await expectErr('user cannot send broadcast', () => asUser('ben', `select public.admin_send_broadcast('عنوان', 'نص')`), /للمدير/);
  await expectErr('user cannot write broadcasts directly', () => asUser('ben', `insert into public.broadcasts (title) values ('xx')`), /permission denied/);
  const all = (await admin(`select count(*)::int n from public.profiles where account_status='active'`)).rows[0].n;
  const cnt = await expectOk('admin counts everyone', () => asUser('adm', 'select public.admin_broadcast_count() n'));
  if (cnt?.rows[0].n === all) { pass++; console.log('  ok    count = active users', all); } else { fail++; console.log('  FAIL  count', cnt?.rows[0], all); }
  const gz = await asUser('adm', `select public.admin_broadcast_count(null, 'الجيزة') n`);
  if (gz.rows[0].n === 1) { pass++; console.log('  ok    governorate filter'); } else { fail++; console.log('  FAIL  governorate filter', gz.rows[0]); }
  await expectErr('short title refused', () => asUser('adm', `select public.admin_send_broadcast('x', '')`), /العنوان/);
  await expectErr('bad role refused', () => asUser('adm', `select public.admin_send_broadcast('عنوان', '', '{hacker}')`), /invalid input value/);
  const before = (await admin(`select count(*)::int n from public.notifications where type='broadcast'`)).rows[0].n;
  const sent = await expectOk('admin sends to doctors', () => asUser('adm', `select public.admin_send_broadcast('تنبيه للأطباء', 'اجتماع غدًا', '{doctor}') n`));
  const after = (await admin(`select count(*)::int n from public.notifications where type='broadcast'`)).rows[0].n;
  if (sent?.rows[0].n === 1 && after - before === 1) { pass++; console.log('  ok    only the doctor got it'); } else { fail++; console.log('  FAIL  doctor broadcast', sent?.rows[0], after - before); }
  await rows('doctor sees the broadcast', () => asUser('doc', `select 1 from public.notifications where type='broadcast'`), 1);
  await rows('beneficiary does not', () => asUser('ben', `select 1 from public.notifications where type='broadcast'`), 0);
  await expectErr('second broadcast within 30s refused', () => asUser('adm', `select public.admin_send_broadcast('مرة أخرى', '')`), /لحظات/);
  await admin(`update public.broadcasts set created_at = now() - interval '1 minute'`);
  await expectOk('admin sends to everyone', () => asUser('adm', `select public.admin_send_broadcast('للجميع', 'مرحبًا')`));
  await rows('history recorded with recipient counts', () => asUser('adm', 'select 1 from public.broadcasts where recipients > 0'), 2);
  await rows('broadcasts audited', () => admin(`select 1 from public.audit_logs where action='broadcast.sent' and target_type='broadcast'`), 2);
  await rows('non-admin sees no history', () => asUser('ben', 'select * from public.broadcasts'), 0);
}

if (sqlPaths.some((s) => s.includes('engagement'))) {
  const CHECKS = '{"expiryOk":true,"packagingOk":true,"storageOk":true,"notRestricted":true}';
  // A donation that reaches the shelf (status 'available') without the photo/phone steps.
  async function shelve(name, qty, y, m, extra = {}) {
    const id = crypto.randomUUID();
    await admin(`insert into public.donations (id, donor_id, medicine_name, dosage_form, quantity, expiry_year, expiry_month,
                   governorate, dropoff_facility_id, photo_count, search_name, status, checks, campaign_id, active_ingredient)
                 values ($1,$2,$3,'tablet',$4,$5,$6,'Cairo',$7,1,lower($3),'received',$8,$9,$10)`,
      [id, u('donor'), name, qty, y, m, facId, CHECKS, extra.campaign ?? null, extra.ingredient ?? null]);
    if (extra.status !== 'received') await admin(`update public.donations set status='available' where id=$1`, [id]);
    return id;
  }
  await signup('ben3', { display_name: 'Ben3' }, '201000000009');
  const ym = (plus) => { const d = new Date(); d.setDate(1); d.setMonth(d.getMonth() + plus); return [d.getFullYear(), d.getMonth() + 1]; };

  console.log('\n# engagement: app_config toggles');
  await rows('dark/large-text toggles default on', () => asUser('ben', 'select 1 from public.app_config where dark_mode_enabled and large_text_enabled'), 1);
  await expectOk('admin turns large text off + sets box value', () => asUser('adm', `select public.admin_save_app_config('{"large_text_enabled":false,"avg_box_value_egp":200}')`));
  await rows('saved', () => admin('select 1 from public.app_config where not large_text_enabled and avg_box_value_egp=200'), 1);
  await expectErr('negative box value refused', () => asUser('adm', `select public.admin_save_app_config('{"avg_box_value_egp":-5}')`), /check constraint|violates/);

  console.log('\n# engagement: impact & invites');
  const imp = await expectOk('donor reads impact', () => asUser('donor', 'select public.my_impact() j'));
  const j = imp?.rows[0].j;
  console.log('    impact:', JSON.stringify({ boxes: j?.boxes, patients: j?.patients, value: j?.value_egp }));
  (j && j.boxes === 2 && j.patients === 1 && j.value_egp === 400 && j.badges.length === 8) ? pass++ : fail++;
  const benImp = await asUser('ben', 'select public.my_impact() j');
  benImp.rows[0].j.boxes === 0 ? pass++ : (fail++, console.log('  FAIL  ben impact not empty'));
  await expectErr('anon cannot read impact', () => asUser(null, 'select public.my_impact()'), /غير مصرح|permission denied/);
  const code = (await expectOk('donor gets invite code', () => asUser('donor', 'select public.my_invite_code() c')))?.rows[0].c;
  const code2 = (await asUser('donor', 'select public.my_invite_code() c')).rows[0].c;
  code && code === code2 && /^[A-Z0-9]{8}$/.test(code) ? pass++ : (fail++, console.log('  FAIL  invite code', code, code2));
  await expectErr('own invite code refused', () => asUser('donor', 'select public.redeem_invite($1)', [code]), /غير صحيح/);
  await expectErr('unknown invite code refused', () => asUser('ben3', `select public.redeem_invite('ZZZZZZZZ')`), /غير صحيح/);
  await expectOk('ben2 redeems invite (lowercase ok)', () => asUser('ben3', 'select public.redeem_invite($1)', [code.toLowerCase()]));
  await expectErr('second redeem refused', () => asUser('ben3', 'select public.redeem_invite($1)', [code]), /من قبل/);
  await expectErr('client cannot set invited_by', () => asUser('ben', `update public.profiles set invited_by=$1 where id=auth.uid()`, [u('donor')]), /permission denied/);
  await rows('inviter notified', () => asUser('donor', `select 1 from public.notifications where type='invite_joined'`), 1);
  const imp2 = await asUser('donor', 'select public.my_impact() j');
  imp2.rows[0].j.invites === 1 ? pass++ : (fail++, console.log('  FAIL  invite count'));

  console.log('\n# engagement: waitlist');
  await expectOk('ben joins waitlist', () => asUser('ben', `select public.join_waitlist('Concor 5', 'Cairo')`));
  await expectOk('ben2 waits for ingredient, any governorate', () => asUser('ben3', `select public.join_waitlist('bisoprolol')`));
  await expectOk('re-join is idempotent', () => asUser('ben', `select public.join_waitlist('concor 5', 'Cairo')`));
  await rows('one entry per medicine', () => asUser('ben', 'select * from public.medicine_waitlist'), 1);
  await rows('others cannot see my waitlist', () => asUser('ben3', 'select * from public.medicine_waitlist'), 1);
  await expectErr('direct insert refused', () => asUser('ben', `insert into public.medicine_waitlist (medicine_name, search_name) values ('xx','xx')`), /permission denied/);
  await shelve('Concor 5 mg', 1, ...ym(12), { ingredient: 'Bisoprolol' });
  await rows('ben notified when it became available', () => asUser('ben', `select 1 from public.notifications where type='availability_waitlist'`), 1);
  await rows('ben2 notified by active ingredient', () => asUser('ben3', `select 1 from public.notifications where type='availability_waitlist'`), 1);
  await shelve('Concor 5 mg', 1, ...ym(12));
  await rows('no repeat within 6 hours', () => asUser('ben', `select 1 from public.notifications where type='availability_waitlist'`), 1);
  const wl = (await asUser('ben', 'select id from public.medicine_waitlist')).rows[0].id;
  await expectErr('cannot leave someone else entry', () => asUser('ben3', 'select public.leave_waitlist($1)', [wl]), /غير موجود/);
  await expectOk('ben leaves waitlist', () => asUser('ben', 'select public.leave_waitlist($1)', [wl]));

  console.log('\n# engagement: campaigns');
  await signup('char', { display_name: 'Charity', role: 'charity' });
  await db.exec(`select set_config('request.jwt.claims', '{}', false)`);
  const cf = (await db.query(`insert into public.facilities (name, type, governorate, address, owner_id, status) values ('Ch1','charity','Cairo','Street 12345',$1,'approved') returning id`, [u('char')])).rows[0].id;
  await admin(`update public.profiles set account_status='active', facility_id=$2 where id=$1`, [u('char'), cf]);
  const today = new Date().toISOString().slice(0, 10);
  const later = new Date(Date.now() + 30 * 864e5).toISOString().slice(0, 10);
  const camSql = `select public.save_campaign(null, $1, 'desc', '{amlodipine, concor}', $2, null, $3, $4) id`;
  await expectErr('beneficiary cannot create campaign', () => asUser('ben', camSql, ['حملة', 10, today, later]), /للمدير والجمعيات/);
  await expectErr('pharmacist cannot create campaign', () => asUser('pharm', camSql, ['حملة', 10, today, later]), /للمدير والجمعيات/);
  await expectErr('end before start refused', () => asUser('adm', camSql, ['حملة الضغط', 10, later, today]), /نهاية/);
  const adminCam = (await expectOk('admin creates campaign (active)', () => asUser('adm', camSql, ['أدوية الضغط لرمضان', 10, today, later])))?.rows[0].id;
  const charCam = (await expectOk('charity creates campaign (pending)', () => asUser('char', camSql, ['حملة الجمعية', 5, today, later])))?.rows[0].id;
  await rows('admin notified of pending campaign', () => asUser('adm', `select 1 from public.notifications where type='campaign_new'`), 1);
  await rows('donor sees only running campaign', () => asUser('donor', 'select * from public.campaigns_list()'), 1);
  await rows('charity sees running + own', () => asUser('char', 'select * from public.campaigns_list()'), 2);
  await rows('admin p_all sees both', () => asUser('adm', 'select * from public.campaigns_list(true)'), 2);
  await expectErr('charity cannot approve own campaign', () => asUser('char', `select public.admin_set_campaign_status($1,'active')`, [charCam]), /للمدير/);
  await expectOk('admin approves', () => asUser('adm', `select public.admin_set_campaign_status($1,'active')`, [charCam]));
  await expectErr('charity cannot edit after approval', () => asUser('char', `select public.save_campaign($1,'x title','',null,5,null,null,$2)`, [charCam, later]), /غير مصرح/);
  const cd = await shelve('Amlodipine', 3, ...ym(12), { status: 'received' });
  await admin(`update public.donations set status='submitted', checks=null where id=$1`, [cd]);
  await expectErr('other donor cannot link', () => asUser('ben', 'select public.link_donation_campaign($1,$2)', [cd, adminCam]), /غير موجود/);
  await expectOk('donor links donation to campaign', () => asUser('donor', 'select public.link_donation_campaign($1,$2)', [cd, adminCam]));
  let pr = (await asUser('donor', 'select boxes_collected, boxes_pledged from public.campaigns_list() where id=$1', [adminCam])).rows[0];
  pr.boxes_pledged === 3 && pr.boxes_collected === 0 ? pass++ : (fail++, console.log('  FAIL  pledged', pr));
  await admin(`update public.donations set status='accepted', checks=$2 where id=$1`, [cd, CHECKS]);
  pr = (await asUser('donor', 'select boxes_collected from public.campaigns_list() where id=$1', [adminCam])).rows[0];
  pr.boxes_collected === 3 ? (pass++, console.log('  ok    progress counts accepted boxes')) : (fail++, console.log('  FAIL  progress', pr));
  await expectErr('cannot relink after acceptance', () => asUser('donor', 'select public.link_donation_campaign($1,null)', [cd]), /بعد قبول/);
  await expectOk('admin ends campaign', () => asUser('adm', `select public.admin_set_campaign_status($1,'ended')`, [adminCam]));
  await rows('ended campaign hidden from donors', () => asUser('donor', 'select * from public.campaigns_list() where id=$1', [adminCam]), 0);
  await rows('campaigns audited', () => admin(`select 1 from public.audit_logs where target_type='campaign'`), 4);

  console.log('\n# engagement: expiry reminders');
  const rSql = 'select public.save_expiry_reminder(null,$1,1,$2,$3,$4) id';
  await expectErr('past expiry refused', () => asUser('donor', rSql, ['Old', ...ym(-2), 4]), /غير صالح/);
  await expectOk('reminder due now', () => asUser('donor', rSql, ['Augmentin', ...ym(3), 4]));
  await expectOk('reminder not due yet', () => asUser('donor', rSql, ['Brufen', ...ym(10), 4]));
  await rows('reminders are private', () => asUser('ben', 'select * from public.expiry_reminders'), 0);
  const sent = (await asUser('donor', 'select public.run_my_expiry_reminders() n')).rows[0].n;
  sent === 1 ? (pass++, console.log('  ok    one due reminder sent')) : (fail++, console.log('  FAIL  reminders sent', sent));
  const again = (await asUser('donor', 'select public.run_my_expiry_reminders() n')).rows[0].n;
  again === 0 ? pass++ : (fail++, console.log('  FAIL  reminder repeated'));
  await rows('reminder notification', () => asUser('donor', `select 1 from public.notifications where type='donation_reminder'`), 1);
  await expectErr('user cannot run cron', () => asUser('donor', 'select public.cron_expiry_reminders()'), /permission denied/);
  const rid = (await asUser('donor', `select id from public.expiry_reminders where medicine_name='Brufen'`)).rows[0].id;
  await expectOk('other user delete is a no-op', () => asUser('ben', 'select public.delete_expiry_reminder($1)', [rid]));
  await rows('still there', () => admin('select 1 from public.expiry_reminders where id=$1', [rid]), 1);
  await expectOk('owner deletes', () => asUser('donor', 'select public.delete_expiry_reminder($1)', [rid]));

  console.log('\n# engagement: expiring stock');
  await shelve('Expiring syrup', 2, ...ym(1));
  await rows('pharmacist sees expiring stock of own facility', () => asUser('pharm', 'select * from public.expiring_stock(3)'), 1);
  await rows('admin sees it too', () => asUser('adm', 'select * from public.expiring_stock(3)'), 1);
  await expectErr('beneficiary cannot list stock', () => asUser('ben', 'select * from public.expiring_stock(3)'), /غير مصرح/);
  await rows('charity of another facility sees none', () => asUser('char', 'select * from public.expiring_stock(3)'), 0);
  const alerts = (await admin('select public.cron_expiring_stock_alerts() n')).rows[0].n;
  const alerts2 = (await admin('select public.cron_expiring_stock_alerts() n')).rows[0].n;
  alerts === 1 && alerts2 === 0 ? (pass++, console.log('  ok    stock alert sent once')) : (fail++, console.log('  FAIL  stock alerts', alerts, alerts2));
  await expectErr('non-admin cannot run expiry jobs', () => asUser('pharm', 'select public.admin_run_expiry_jobs()'), /للمدير/);
  const jobs = await expectOk('admin runs expiry jobs', () => asUser('adm', 'select public.admin_run_expiry_jobs() j'));
  jobs?.rows[0].j.stock_alerts === 0 ? pass++ : (fail++, console.log('  FAIL  jobs', jobs?.rows[0]));

  console.log('\n# engagement: reports & heatmap');
  const from = new Date(Date.now() - 365 * 864e5).toISOString().slice(0, 10);
  await expectErr('non-admin cannot read report', () => asUser('pharm', 'select public.admin_report($1,$2)', [from, today]), /للمدير/);
  const rep = await expectOk('admin report', () => asUser('adm', 'select public.admin_report($1,$2) j', [from, today]));
  const rj = rep?.rows[0].j;
  console.log('    totals:', JSON.stringify(rj?.totals));
  rj && rj.monthly.length >= 12 && rj.by_governorate.length >= 1 && rj.totals.donations >= 5 ? pass++ : (fail++, console.log('  FAIL  report shape'));
  await expectErr('reversed range refused', () => asUser('adm', 'select public.admin_report($1,$2)', [today, from]), /الفترة/);
  await expectOk('ben2 waits again (for heatmap)', () => asUser('ben3', `select public.join_waitlist('Panadol')`));
  const hm = await expectOk('admin heatmap', () => asUser('adm', 'select * from public.admin_demand_heatmap(90, 10)'));
  hm?.rows.some((r) => r.medicine === 'panadol' && r.requests >= 1) ? pass++ : (fail++, console.log('  FAIL  heatmap', hm?.rows));
  await expectErr('non-admin heatmap refused', () => asUser('ben', 'select * from public.admin_demand_heatmap()'), /للمدير/);
}

console.log(`\nRESULT: ${pass} passed, ${fail} failed`);
process.exit(fail ? 1 : 0);
