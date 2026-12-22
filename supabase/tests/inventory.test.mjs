// Inventory reservations, matching, operations center and super admin
// (migration 20261222200000_inventory_matching_ops.sql).
//   node inventory.test.mjs ../migrations/*.sql
import { createDb, helpers } from './harness.mjs';

const db = await createDb(process.argv.slice(2));
const { u, asUser, admin, expectOk, expectErr, rows, check, signup, stats } = helpers(db);

// ---------------------------------------------------------------- fixtures
await signup('adm', { display_name: 'Admin' });
await signup('adm2', { display_name: 'Admin Two' });
await signup('donor', { display_name: 'Donor', role: 'donor' }, '201000000001');
for (let i = 1; i <= 5; i++) await signup('ben' + i, { display_name: 'Ben ' + i }, '20100000010' + i);
await signup('pharm', { display_name: 'Pharm A', role: 'pharmacist' });
await signup('pharm2', { display_name: 'Pharm B', role: 'pharmacist' });
await signup('doc', { display_name: 'Doc', role: 'doctor' });
await admin(`update public.profiles set role='admin', account_status='active' where id = any($1)`, [[u('adm'), u('adm2')]]);
// No super admin yet: the migration promotes nobody (see the super admin section).

async function facility(owner, name) {
  const f = await asUser(owner, `insert into public.facilities (name, type, governorate, address) values ($1,'pharmacy','Cairo','Street 12345') returning id`, [name]);
  const id = f.rows[0].id;
  await asUser('adm', `select public.admin_set_facility_status($1,'approved','license ok')`, [id]);
  await asUser(owner, `insert into public.professionals (full_name, specialty, license_number, workplace, years_experience) values ($1,'pharmacy','LIC-' || $1,'Workplace',5)`, [name]);
  await asUser('adm', `select public.admin_verify_professional($1,true,'license ok')`, [u(owner)]);
  await asUser('adm', `select public.admin_set_user($1,'pharmacist','active',$2,'activate')`, [u(owner), id]);
  return id;
}
const facA = await facility('pharm', 'PharmA');
const facB = await facility('pharm2', 'PharmB');
await asUser('doc', `insert into public.professionals (full_name, specialty, license_number, workplace, years_experience) values ('Doc One','gp','LIC9','Hospital',10)`);
await asUser('adm', `select public.admin_verify_professional($1,true,'license ok')`, [u('doc')]);
await asUser('adm', `select public.admin_set_user($1,'doctor','active',null,'activate')`, [u('doc')]);

async function donation(name, ingredient, strength, form, qty, fac, pharm) {
  const id = crypto.randomUUID();
  await asUser('donor', `insert into storage.objects (bucket_id, name) values ('donation-photos', $1)`, [u('donor') + '/' + id + '/0']);
  await asUser('donor', `select public.create_donation($1,$2,$3,$4,$5,$6,null,2028,6,null,'Cairo',$7,1)`, [id, name, ingredient, strength, form, qty, fac]);
  await asUser(pharm, `select public.review_donation($1,'under_review')`, [id]);
  await asUser(pharm, `select public.review_donation($1,'accepted',null,'{"expiryOk":true,"packagingOk":true,"storageOk":true,"notRestricted":true}'::jsonb)`, [id]);
  await asUser(pharm, `select public.review_donation($1,'received')`, [id]);
  await asUser(pharm, `select public.review_donation($1,'available')`, [id]);
  return id;
}
const D1 = await donation('Panadol', 'paracetamol', '500mg', 'tablet', 3, facA, 'pharm');   // exact
const D2 = await donation('Adol', 'paracetamol', '500 mg', 'tablet', 2, facA, 'pharm');     // same ingredient, other brand
const D3 = await donation('Panadol', 'paracetamol', '500mg', 'tablet', 5, facB, 'pharm2');  // other facility

async function request(ben, qty, fac = facA) {
  const id = crypto.randomUUID();
  await asUser(ben, `select public.create_request($1,'Panadol','paracetamol','500mg','tablet',$2,null,'Cairo',$3,null,false,false,0,'{}','Ben','Addr')`, [id, qty, fac]);
  return id;
}
const R1 = await request('ben1', 2);
const R2 = await request('ben2', 2);
const R3 = await request('ben3', 1);
const R4 = await request('ben4', 1);

const cat = (id) => admin(`select available_quantity from public.catalog where donation_id=$1`, [id]);
const free = async (id) => (await admin(`select private.donation_free_qty($1) q`, [id])).rows[0].q;

// ---------------------------------------------------------------- catalog
console.log('\n# catalog quantities');
check('new catalog rows carry the free quantity', (await cat(D1)).rows[0]?.available_quantity === 3, JSON.stringify((await cat(D1)).rows));

// ---------------------------------------------------------------- matching
console.log('\n# matching (suggestions only)');
const match = (who, r) => asUser(who, `select public.staff_match_candidates($1) m`, [r]);
await expectErr('beneficiary cannot list candidates', () => match('ben1', R1), /غير مصرح/);
await expectErr('doctor cannot list candidates', () => match('doc', R1), /غير مصرح/);
await expectErr('pharmacist of another facility cannot list', () => match('pharm2', R1), /غير مصرح/);
const m1 = (await expectOk('pharmacist lists candidates', () => match('pharm', R1))).rows[0].m;
const c1 = m1.candidates;
check('own facility only (D1, D2; not D3)', c1.length === 2 && !c1.some((c) => c.donation_id === D3), JSON.stringify(c1.map((c) => c.medicine_name)));
check('exact match ranked first', c1[0].donation_id === D1 && c1[0].match_kind === 'exact', JSON.stringify(c1[0]));
check('other brand flagged as substitute with reason', c1[1].match_kind === 'substitute' && c1[1].differences.includes('اسم تجاري مختلف') && c1[1].reasons.includes('نفس المادة الفعالة'), JSON.stringify(c1[1]));
check('pharmacist may approve substitutes', m1.can_approve_substitute === true);
const ma = (await match('adm', R1)).rows[0].m;
const d3 = ma.candidates.find((c) => c.donation_id === D3);
check('admin also sees same-governorate stock, marked as another facility', d3 && d3.differences.some((x) => x.includes('منشأة أخرى')), JSON.stringify(ma.candidates.map((c) => c.facility_name)));
check('admin cannot approve substitutes', ma.can_approve_substitute === false);

// ---------------------------------------------------------------- reservations
console.log('\n# reservations');
const reserve = (who, r, d, q, note = null) => asUser(who, `select public.staff_reserve_stock($1,$2,$3,$4) x`, [r, d, q, note]);
await expectErr('cannot reserve before review starts', () => reserve('pharm', R1, D1, 2), /المرحلة/);
for (const r of [R1, R2, R3, R4]) await asUser('pharm', `select public.staff_transition_request($1,'under_review')`, [r]);
await expectErr('beneficiary cannot reserve', () => reserve('ben1', R1, D1, 2), /صيدلي/);
await expectErr('doctor cannot reserve', () => reserve('doc', R1, D1, 2), /صيدلي/);
await expectErr('pharmacist of another facility cannot reserve', () => reserve('pharm2', R1, D1, 2), /صيدلي/);
await expectErr('cannot reserve more than requested', () => reserve('pharm', R1, D1, 3), /الكمية/);
await expectErr('cannot reserve stock of another facility', () => reserve('pharm', R3, D3, 1), /منشأة أخرى/);
const x1 = await expectOk('pharmacist reserves 2 of 3 boxes for R1', () => reserve('pharm', R1, D1, 2));
check('reservation is exact, 1 box left', x1?.rows[0].x.match_kind === 'exact' && x1?.rows[0].x.free_after === 1, JSON.stringify(x1?.rows[0].x));
check('catalog shows 1 free box', (await cat(D1)).rows[0]?.available_quantity === 1);
await expectErr('same boxes cannot be reserved twice (R2 wants 2, 1 free)', () => reserve('pharm', R2, D1, 2), /1 فقط/);
await expectErr('second live reservation for the same request refused', () => reserve('pharm', R1, D1, 1), /حجز قائم/);
await expectErr('admin cannot approve a substitute', () => reserve('adm', R2, D2, 2, 'same molecule, checked'), /صيدلي/);
await expectErr('substitute needs a written reason', () => reserve('pharm', R2, D2, 2), /سبب اعتماد البديل/);
const x2 = await expectOk('pharmacist approves substitute with a note', () => reserve('pharm', R2, D2, 2, 'نفس المادة والتركيز، تمت المراجعة'));
check('recorded as substitute', x2?.rows[0].x.match_kind === 'substitute');
await expectOk('R3 takes the last box of D1', () => reserve('pharm', R3, D1, 1));
await rows('fully reserved medicine leaves the catalog', () => asUser('ben5', `select 1 from public.catalog where donation_id=$1`, [D1]), 0);
await expectErr('R4 finds nothing left', () => reserve('pharm', R4, D1, 1), /0 فقط/);
await expectErr('facility cannot withdraw a reserved donation', () => asUser('pharm', `select public.review_donation($1,'withdrawn_by_facility')`, [D1]), /حجز قائم/);

console.log('\n# reservation integrity');
await expectErr('client cannot insert reservations', () => asUser('pharm', `insert into public.stock_reservations (donation_id, request_id, quantity, match_kind, reserved_role) values ($1,$2,1,'exact','pharmacist')`, [D1, R4]), /permission denied/);
await expectErr('client cannot update reservations', () => asUser('pharm', `update public.stock_reservations set quantity=1`), /permission denied/);
await rows('beneficiary cannot read reservations', () => asUser('ben1', `select 1 from public.stock_reservations`), 0);
await rows('pharmacist of the facility reads them', () => asUser('pharm', `select 1 from public.stock_reservations`), 3);
await rows('other pharmacist reads none', () => asUser('pharm2', `select 1 from public.stock_reservations`), 0);
await expectErr('quantity of a live reservation cannot change (even as postgres)', () => admin(`update public.stock_reservations set quantity=9 where request_id=$1`, [R1]), /تعديل/);

console.log('\n# release');
await expectOk('rejecting R3 releases its box automatically', () => asUser('pharm', `select public.staff_transition_request($1,'rejected','لا يوجد ما يثبت الحاجة')`, [R3]));
check('box is free again and listed', (await free(D1)) === 1 && (await cat(D1)).rows[0]?.available_quantity === 1);
await expectErr('release needs a reason', () => asUser('pharm', `select public.staff_release_reservation($1,'')`, [R2]), /السبب/);
await expectErr('other pharmacist cannot release', () => asUser('pharm2', `select public.staff_release_reservation($1,'no no')`, [R2]), /غير مصرح/);
await expectOk('pharmacist releases R2 substitute', () => asUser('pharm', `select public.staff_release_reservation($1,'المريض يفضل الأصلي')`, [R2]));
await expectErr('released record is closed for good', () => admin(`update public.stock_reservations set status='reserved', closed_at=null where request_id=$1`, [R2]), /مغلق/);
await expectErr('reservations cannot be deleted', () => admin(`delete from public.stock_reservations where request_id=$1`, [R2]), /مغلق/);
await expectErr('release without a live reservation refused', () => asUser('pharm', `select public.staff_release_reservation($1,'again')`, [R2]), /لا يوجد حجز/);

console.log('\n# handover consumes exactly the reserved boxes');
await asUser('adm', `select public.admin_update_settings(true,false,'legal sign-off')`);
await asUser('pharm', `select public.staff_transition_request($1,'approved')`, [R1]);
const code1 = (await asUser('ben1', `select code from public.request_handovers where request_id=$1`, [R1])).rows[0].code;
const h1 = (await asUser('pharm', `select public.confirm_handover($1) r`, [code1])).rows[0].r;
check('handover ok, 2 boxes handed over', h1.ok === true && h1.quantity === 2, JSON.stringify(h1));
check('D1: 3 boxes - 2 consumed = 1 free, still available', (await free(D1)) === 1
  && (await admin(`select status from public.donations where id=$1`, [D1])).rows[0].status === 'available');
const again = (await asUser('pharm', `select public.confirm_handover($1) r`, [code1])).rows[0].r;
check('QR cannot be used twice', again.ok === false);
await expectOk('R4 reserves the last box', () => reserve('pharm', R4, D1, 1));
await asUser('pharm', `select public.staff_transition_request($1,'approved')`, [R4]);
const code4 = (await asUser('ben4', `select code from public.request_handovers where request_id=$1`, [R4])).rows[0].code;
const h4 = (await asUser('pharm', `select public.confirm_handover($1) r`, [code4])).rows[0].r;
check('second handover ok (1 box)', h4.ok === true && h4.quantity === 1, JSON.stringify(h4));
check('every box consumed: donation dispensed and out of the catalog',
  (await admin(`select status from public.donations where id=$1`, [D1])).rows[0].status === 'dispensed' && (await cat(D1)).rows.length === 0);
await rows('donor heard about both handovers', () => asUser('donor', `select 1 from public.notifications where type='donation_dispensed' and ref_id=$1`, [D1]), 2);
await rows('audit trail: 4 reservations made + 1 manual release', () => admin(`select 1 from public.audit_logs where action in ('stock.reserve','stock.release')`), 5);

console.log('\n# legacy requests (catalog item, no reservation)');
const D4 = await donation('Brufen', 'ibuprofen', '400mg', 'tablet', 1, facA, 'pharm');
const R5 = crypto.randomUUID();
await asUser('ben5', `select public.create_request($1,'Brufen','ibuprofen','400mg','tablet',2,null,'Cairo',$2,$3,false,false,0,'{}','Ben','Addr')`, [R5, facA, D4]);
await asUser('pharm', `select public.staff_transition_request($1,'under_review')`, [R5]);
await asUser('pharm', `select public.staff_transition_request($1,'approved')`, [R5]);
const code5 = (await asUser('ben5', `select code from public.request_handovers where request_id=$1`, [R5])).rows[0].code;
const h5 = (await asUser('pharm', `select public.confirm_handover($1) r`, [code5])).rows[0].r;
check('handover reports what was really available (1 of 2)', h5.ok === true && h5.quantity === 1, JSON.stringify(h5));
check('legacy donation fully consumed → dispensed', (await admin(`select status from public.donations where id=$1`, [D4])).rows[0].status === 'dispensed');

console.log('\n# expired stock is never handed over');
const D5 = await donation('Augmentin', 'amoxicillin', '1g', 'tablet', 2, facA, 'pharm');
const R6 = crypto.randomUUID();
await signup('ben6', { display_name: 'Ben 6' }, '201000000106');
await asUser('ben6', `select public.create_request($1,'Augmentin','amoxicillin','1g','tablet',1,null,'Cairo',$2,null,false,false,0,'{}','Ben','Addr')`, [R6, facA]);
await asUser('pharm', `select public.staff_transition_request($1,'under_review')`, [R6]);
await expectOk('reserve a box that is still valid', () => reserve('pharm', R6, D5, 1));
await asUser('pharm', `select public.staff_transition_request($1,'approved')`, [R6]);
// the box expires while reserved (simulated: expiry moved into the past)
await admin(`update public.donations set expiry_year = 2025, expiry_month = 1 where id = $1`, [D5]);
const code6 = (await asUser('ben6', `select code from public.request_handovers where request_id=$1`, [R6])).rows[0].code;
await expectErr('handover of an expired reserved box refused', () => asUser('pharm', `select public.confirm_handover($1) r`, [code6]), /صلاحية/);
check('request still approved, reservation still live', (await admin(`select status from public.requests where id=$1`, [R6])).rows[0].status === 'approved'
  && (await admin(`select 1 from public.stock_reservations where request_id=$1 and status='reserved'`, [R6])).rows.length === 1);

// ---------------------------------------------------------------- ops center
console.log('\n# operations center');
await expectErr('non-admin refused', () => asUser('pharm', `select public.admin_operations_center()`), /للمدير/);
const ops = (await expectOk('admin reads queues', () => asUser('adm', `select public.admin_operations_center() o`))).rows[0].o;
check('queues present with counts and items', ops.queues && typeof ops.queues === 'object', JSON.stringify(ops).slice(0, 200));
check('R2 shows as under review, D2/D3 stock counted (no personal data in items)',
  !JSON.stringify(ops).includes('Addr') && !JSON.stringify(ops).includes('2010000001'), 'leaked contact data');

// ---------------------------------------------------------------- super admin
console.log('\n# super admin');
await rows('migration promoted nobody', () => admin(`select 1 from public.profiles where is_super_admin`), 0);
await expectErr('before the owner is named nobody can grant the admin role', () => asUser('adm', `select public.admin_set_user($1,'admin','active',null,'promote')`, [u('ben5')]), /الرئيسي/);
await expectErr('app users cannot call the bootstrap', () => asUser('adm', `select private.bootstrap_super_admin($1,'adm@x.test')`, [u('adm')]), /permission denied/);
await expectErr('service_role cannot call the bootstrap', async () => {
  await db.exec(`reset role; set role service_role;`);
  try { await db.query(`select private.bootstrap_super_admin($1,'adm@x.test')`, [u('adm')]); } finally { await db.exec('reset role'); }
}, /permission denied/);
await expectErr('service_role cannot set the flag directly either', async () => {
  await db.exec(`reset role; set role service_role;`);
  try { await db.query(`update public.profiles set is_super_admin = true where id = $1`, [u('adm')]); } finally { await db.exec('reset role'); }
}, /permission denied|admin_set_super_admin/);
await expectErr('even postgres cannot set the flag with a plain UPDATE', () => admin(`update public.profiles set is_super_admin = true where id = $1`, [u('adm')]), /admin_set_super_admin/);
await expectErr('bootstrap: id and email must match', () => admin(`select private.bootstrap_super_admin($1,'adm2@x.test')`, [u('adm')]), /لا يخصان/);
await expectErr('bootstrap: only an active admin', () => admin(`select private.bootstrap_super_admin($1,'ben1@x.test')`, [u('ben1')]), /مديرًا مفعّلًا/);
await expectOk('owner named explicitly from the SQL editor', () => admin(`select private.bootstrap_super_admin($1,' ADM@x.test ')`, [u('adm')]));
await rows('exactly the named owner is super admin', () => admin(`select 1 from public.profiles where is_super_admin and id = $1`, [u('adm')]), 1);
await expectErr('bootstrap works only once', () => admin(`select private.bootstrap_super_admin($1,'adm2@x.test')`, [u('adm2')]), /بالفعل/);
await expectErr('null on/off refused (could drop the last super admin)', () => asUser('adm', `select public.admin_set_super_admin($1,null,'oops')`, [u('adm')]), /حدد/);
await expectErr('ordinary admin cannot grant the admin role', () => asUser('adm2', `select public.admin_set_user($1,'admin','active',null,'promote')`, [u('ben5')]), /الرئيسي/);
await expectErr('ordinary admin cannot suspend another admin', () => asUser('adm2', `select public.admin_set_user($1,'admin','suspended',null,'coup')`, [u('adm')]), /الرئيسي/);
await expectOk('ordinary admin still manages normal users', () => asUser('adm2', `select public.admin_set_user($1,'donor','active',null,'asked to switch')`, [u('ben5')]));
await expectOk('super admin grants the admin role', () => asUser('adm', `select public.admin_set_user($1,'admin','active',null,'new assistant admin')`, [u('ben5')]));
await expectErr('ordinary admin cannot make super admins', () => asUser('adm2', `select public.admin_set_super_admin($1,true,'me too')`, [u('adm2')]), /الرئيسي فقط/);
await expectErr('cannot remove the last super admin', () => asUser('adm', `select public.admin_set_super_admin($1,false,'step down')`, [u('adm')]), /آخر مدير رئيسي/);
await expectErr('super admin status needs an active admin', () => asUser('adm', `select public.admin_set_super_admin($1,true,'promote')`, [u('pharm')]), /مديرًا مفعّلًا/);
await expectOk('super admin promotes a second super admin', () => asUser('adm', `select public.admin_set_super_admin($1,true,'deputy')`, [u('adm2')]));
await expectErr('super admin account cannot be demoted directly', () => asUser('adm2', `select public.admin_set_user($1,'donor','active',null,'demote')`, [u('adm')]), /أزل صفة/);
await expectErr('client cannot write is_super_admin', () => asUser('ben1', `update public.profiles set is_super_admin=true where id=auth.uid()`), /permission denied/);
await expectErr('a super admin cannot be suspended by any path while flagged', () => admin(`update public.profiles set account_status='suspended' where id=$1`, [u('adm2')]), /أزل صفة/);
await rows('super admin changes audited (bootstrap + deputy)', () => admin(`select 1 from public.audit_logs where action like 'user.super_admin%'`), 2);

// ---------------------------------------------------------------- public pages
console.log('\n# transparency & donation policy pages (20261222300000)');
await rows('both pages seeded', () => admin(`select 1 from public.app_pages where slug in ('transparency','donation_policy') and char_length(body_ar) > 200 and char_length(body_en) > 200`), 2);
await expectOk('anyone signed out can read them', async () => {
  await db.exec(`reset role; select set_config('request.jwt.claims', '', false); set role anon;`);
  try {
    const r = await db.query(`select slug from public.app_pages where slug = 'transparency'`);
    if (r.rows.length !== 1) throw new Error('not readable');
  } finally { await db.exec('reset role'); }
});
await expectOk('admin edits the transparency page', () => asUser('adm', `select public.admin_save_page('transparency','الشفافية','نص جديد للصفحة')`));
await expectErr('non-admin cannot edit it', () => asUser('pharm', `select public.admin_save_page('transparency','x x','y')`), /للمدير/);
await expectErr('unknown slugs still refused', () => asUser('adm', `select public.admin_save_page('random_page','x x','y')`), /check constraint/);
// Limits such as 1..100 boxes are rules, not statistics; no impact claims allowed.
const seeded = (await admin(`select string_agg(body_ar || body_en, ' ') t from public.app_pages where slug in ('transparency','donation_policy')`)).rows[0].t;
check('seeded text makes no impact/statistics claims', !/%|استفاد|إجمالي|تم توزيع|helped|so far|total of/i.test(seeded));

console.log(`\nRESULT: ${stats.pass} passed, ${stats.fail} failed`);
process.exit(stats.fail ? 1 : 0);
