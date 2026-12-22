// Assistant admin scopes, facility inventory / report / staff, "Our team" page
// (migration 20261222400000_staff_tools_admin_scopes.sql).
//   node staff_tools.test.mjs
import { createDb, helpers } from './harness.mjs';

const db = await createDb(process.argv.slice(2));
const { u, asUser, admin, expectOk, expectErr, rows, check, signup, stats } = helpers(db);

// ---------------------------------------------------------------- fixtures
await signup('owner', { display_name: 'Owner' });
await signup('asst', { display_name: 'Assistant' });
await signup('full', { display_name: 'Full admin' });
await signup('donor', { display_name: 'Donor', role: 'donor' }, '201000000001');
await signup('ben1', { display_name: 'Ben 1' }, '201000000101');
await signup('ben2', { display_name: 'Ben 2' }, '201000000102');
await signup('pharm', { display_name: 'Pharm A', role: 'pharmacist' });
await signup('pharm2', { display_name: 'Pharm B', role: 'pharmacist' });
await admin(`update public.profiles set role='admin', account_status='active' where id = any($1)`, [[u('owner'), u('asst'), u('full')]]);
await admin(`select set_config('request.jwt.claims', '', false)`);
await admin(`select private.bootstrap_super_admin($1, 'owner@x.test')`, [u('owner')]);

async function facility(owner, name) {
  const f = await asUser(owner, `insert into public.facilities (name, type, governorate, address) values ($1,'pharmacy','Cairo','Street 12345') returning id`, [name]);
  const id = f.rows[0].id;
  await asUser('full', `select public.admin_set_facility_status($1,'approved','license ok')`, [id]);
  await asUser(owner, `insert into public.professionals (full_name, specialty, license_number, workplace, years_experience) values ($1,'pharmacy','LIC-' || $1,'Workplace',5)`, [name]);
  await asUser('full', `select public.admin_verify_professional($1,true,'license ok')`, [u(owner)]);
  await asUser('full', `select public.admin_set_user($1,'pharmacist','active',$2,'activate')`, [u(owner), id]);
  return id;
}
const facA = await facility('pharm', 'PharmA');
const facB = await facility('pharm2', 'PharmB');

async function donation(name, qty, fac, pharm, year = 2028, upTo = 'available') {
  const id = crypto.randomUUID();
  await asUser('donor', `insert into storage.objects (bucket_id, name) values ('donation-photos', $1)`, [u('donor') + '/' + id + '/0']);
  await asUser('donor', `select public.create_donation($1,$2,'paracetamol','500mg','tablet',$3,null,$4,6,null,'Cairo',$5,1)`, [id, name, qty, year, fac]);
  await asUser(pharm, `select public.review_donation($1,'under_review')`, [id]);
  await asUser(pharm, `select public.review_donation($1,'accepted',null,'{"expiryOk":true,"packagingOk":true,"storageOk":true,"notRestricted":true}'::jsonb)`, [id]);
  if (upTo === 'accepted') return id;
  await asUser(pharm, `select public.review_donation($1,'received')`, [id]);
  await asUser(pharm, `select public.review_donation($1,'available')`, [id]);
  return id;
}
const D1 = await donation('Panadol', 4, facA, 'pharm');
const D2 = await donation('Adol', 2, facA, 'pharm', 2027, 'accepted');
await donation('Cetal', 3, facB, 'pharm2');

// ---------------------------------------------------------------- scopes
console.log('\n# assistant admin scopes');
await rows('existing admins have no scopes (= full admin, unchanged)', () => admin(`select 1 from public.profiles where role='admin' and admin_scopes is null`), 3);
await expectErr('ordinary admin cannot set scopes', () => asUser('full', `select public.admin_set_admin_scopes($1,array['content'],'limit')`, [u('asst')]), /الرئيسي فقط/);
await expectErr('unknown scope refused', () => asUser('owner', `select public.admin_set_admin_scopes($1,array['everything'],'limit')`, [u('asst')]), /غير معروفة/);
await expectErr('scopes only for admins', () => asUser('owner', `select public.admin_set_admin_scopes($1,array['content'],'limit')`, [u('pharm')]), /للمدراء فقط/);
await expectErr('super admin cannot be scoped', () => asUser('owner', `select public.admin_set_admin_scopes($1,array['content'],'limit')`, [u('owner')]), /كل الصلاحيات/);
await expectOk('super admin makes an assistant limited to content', () => asUser('owner', `select public.admin_set_admin_scopes($1,array['content','content'],'assistant for pages')`, [u('asst')]));
check('scopes stored de-duplicated', JSON.stringify((await admin(`select admin_scopes from public.profiles where id=$1`, [u('asst')])).rows[0].admin_scopes) === '["content"]');
await expectErr('client cannot write admin_scopes', () => asUser('asst', `update public.profiles set admin_scopes=null where id=auth.uid()`), /permission denied/);
await expectErr('even postgres cannot write admin_scopes directly', () => admin(`update public.profiles set admin_scopes=null where id=$1`, [u('asst')]), /admin_set_admin_scopes/);
await expectOk('assistant edits content (in scope)', () => asUser('asst', `select public.admin_save_page('team','فريقنا','نص الفريق')`));
await expectErr('assistant cannot change platform settings', () => asUser('asst', `select public.admin_update_settings(true,false,'enable dispensing')`), /مدير مساعد/);
await expectErr('assistant cannot send broadcasts', () => asUser('asst', `select public.admin_send_broadcast('title here','body text here')`), /مدير مساعد/);
await expectErr('assistant cannot manage users', () => asUser('asst', `select public.admin_set_user($1,'donor','suspended',null,'test')`, [u('ben1')]), /مدير مساعد/);
await expectErr('assistant cannot approve facilities', () => asUser('asst', `select public.admin_set_facility_status($1,'suspended','test')`, [facB]), /مدير مساعد/);
await expectErr('assistant cannot ban', () => asUser('asst', `select public.admin_ban_user($1,'spam spam')`, [u('ben1')]), /مدير مساعد/);
await expectOk('assistant still reads the operations center', () => asUser('asst', `select public.admin_operations_center()`));
await expectOk('full admin (no scopes) still changes settings', () => asUser('full', `select public.admin_update_settings(false,false,'keep off')`));
await expectErr('non-admin still gets the plain refusal', () => asUser('pharm', `select public.admin_update_settings(true,false,'x x x')`), /للمدير فقط/);
await expectOk('demoting the assistant (super admin)', () => asUser('owner', `select public.admin_set_user($1,'donor','active',null,'left the team')`, [u('asst')]));
check('scopes cleared when no longer admin', (await admin(`select admin_scopes from public.profiles where id=$1`, [u('asst')])).rows[0].admin_scopes === null);
await rows('scope change audited', () => admin(`select 1 from public.audit_logs where action='user.admin_scopes'`), 1);

// ---------------------------------------------------------------- inventory
console.log('\n# facility inventory');
const R1 = crypto.randomUUID();
await asUser('ben1', `select public.create_request($1,'Panadol','paracetamol','500mg','tablet',3,null,'Cairo',$2,null,false,false,0,'{}','Ben','Addr')`, [R1, facA]);
await asUser('pharm', `select public.staff_transition_request($1,'under_review')`, [R1]);
await asUser('pharm', `select public.staff_reserve_stock($1,$2,3)`, [R1, D1]);
const inv = (await expectOk('pharmacist reads own inventory', () => asUser('pharm', `select public.staff_inventory() i`))).rows[0].i;
const it1 = inv.items.find((x) => x.donation_id === D1);
check('quantities: 4 boxes, 3 reserved, 1 free', it1 && it1.quantity === 4 && it1.reserved === 3 && it1.free === 1 && it1.reservations.length === 1, JSON.stringify(it1));
check('only available stock by default, own facility only', inv.items.length === 1 && inv.facility.id === facA, JSON.stringify(inv.items.map((x) => x.medicine_name)));
check('no donor data', !JSON.stringify(inv).includes(u('donor')) && !JSON.stringify(inv).includes('donor_id'));
const inc = (await asUser('pharm', `select public.staff_inventory(null,'incoming') i`)).rows[0].i;
check('incoming view lists accepted donations', inc.items.length === 1 && inc.items[0].donation_id === D2, JSON.stringify(inc.items));
await expectErr('unknown view refused', () => asUser('pharm', `select public.staff_inventory(null,'secret')`), /غير معروف/);
await expectErr('pharmacist cannot read another facility', () => asUser('pharm2', `select public.staff_inventory($1)`, [facA]), /غير مصرح/);
await expectErr('beneficiary refused', () => asUser('ben1', `select public.staff_inventory()`), /غير مصرح/);
await expectErr('donor refused', () => asUser('donor', `select public.staff_inventory($1)`, [facA]), /غير مصرح/);
await expectErr('admin must choose a facility', () => asUser('full', `select public.staff_inventory()`), /اختر المنشأة/);
const invB = (await expectOk('admin reads any facility', () => asUser('full', `select public.staff_inventory($1) i`, [facB]))).rows[0].i;
check('admin sees facility B stock', invB.items.length === 1 && invB.totals.free === 3, JSON.stringify(invB.totals));

// ---------------------------------------------------------------- report
console.log('\n# facility report');
await asUser('full', `select public.admin_update_settings(true,false,'legal sign-off')`);
await asUser('pharm', `select public.staff_transition_request($1,'approved')`, [R1]);
const code = (await asUser('ben1', `select code from public.request_handovers where request_id=$1`, [R1])).rows[0].code;
await asUser('pharm', `select public.confirm_handover($1)`, [code]);
const rep = (await expectOk('pharmacist reads own report', () => asUser('pharm', `select public.staff_facility_report(null, 30) r`))).rows[0].r;
check('report counts', rep.donations.received === 2 && rep.requests.received === 1 && rep.handovers.count === 1
  && rep.stock.boxes_handed_over === 3 && rep.inventory.free === 1 && rep.staff_active === 1, JSON.stringify(rep));
await expectErr('other pharmacist cannot read it', () => asUser('pharm2', `select public.staff_facility_report($1)`, [facA]), /غير مصرح/);
await expectOk('admin reads any facility report', () => asUser('full', `select public.staff_facility_report($1, 7)`, [facB]));

// ---------------------------------------------------------------- staff
console.log('\n# facility staff (admin)');
const staff = (await expectOk('admin lists facility staff', () => asUser('full', `select public.admin_facility_staff($1) s`, [facA]))).rows[0].s;
check('one verified pharmacist with recent actions', staff.length === 1 && staff[0].verified === true && staff[0].actions_30d > 0, JSON.stringify(staff));
await expectErr('pharmacist cannot list staff', () => asUser('pharm', `select public.admin_facility_staff($1)`, [facA]), /للمدير/);

// ---------------------------------------------------------------- team page
console.log('\n# our team page');
await rows('team page row exists, empty until the admin writes it', () => admin(`select 1 from public.app_pages where slug='team'`), 1);
await rows('readable by visitors', async () => {
  await db.exec(`reset role; select set_config('request.jwt.claims', '', false); set role anon;`);
  try { return await db.query(`select 1 from public.app_pages where slug='team'`); } finally { await db.exec('reset role'); }
}, 1);

console.log(`\nRESULT: ${stats.pass} passed, ${stats.fail} failed`);
process.exit(stats.fail ? 1 : 0);
