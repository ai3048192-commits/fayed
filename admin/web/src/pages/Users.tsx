import { useState } from 'react';
import { Link } from 'react-router-dom';
import { motion } from 'framer-motion';
import { Users as UsersIcon, BadgeCheck, ShieldOff, FileText, Ban, UserX, ClipboardList, HeartHandshake, Crown } from 'lucide-react';
import { useApi, useFilters } from '../lib/hooks';
import { useAction, useSession } from '../lib/session';
import { label, options } from '../lib/labels';
import { ago, fmtDate } from '../lib/format';
import type { Paged } from '../lib/api';
import {
  Avatar, Badge, Button, Card, Drawer, Empty, ErrorBox, Field, Info, Modal, ExportButton, PageHeader, Pager, SearchInput, Segmented, Select,
  SkeletonRows, rowAnim, useDetail,
} from '../components/ui';

type Row = {
  id: string; display_name: string; role: string; account_status: string; governorate: string | null;
  deletion_requested_at: string | null; created_at: string; facility: { name: string } | null; pro: { verified: boolean } | null;
};

export function Users() {
  const f = useFilters(['q', 'role', 'status', 'deletion'] as const);
  const v = f.values;
  const { data, error, loading } = useApi<Paged<Row>>('/users', { ...v, page: f.page });
  const d = useDetail('/users');
  return (
    <>
      <PageHeader title="المستخدمون" subtitle="فعّل الحسابات، وثّق التراخيص المهنية، وأدِر الأدوار والمنشآت." icon={<UsersIcon size={22} />} actions={<ExportButton name="users" rows={data?.rows} columns={[
        ['المعرّف', (r) => r.id], ['الاسم', (r) => r.display_name], ['الدور', (r) => label('role', r.role)], ['الحالة', (r) => label('account_status', r.account_status)],
        ['المحافظة', (r) => r.governorate], ['المنشأة', (r) => r.facility?.name], ['ترخيص موثّق', (r) => (r.pro ? (r.pro.verified ? 'نعم' : 'لا') : '')],
        ['طلب حذف', (r) => (r.deletion_requested_at ? 'نعم' : '')], ['تاريخ التسجيل', (r) => fmtDate(r.created_at)]]} />} />
      <div className="toolbar">
        <Segmented id="us" value={v.deletion ? 'del' : v.status} onChange={(s) => f.set(s === 'del' ? { deletion: '1', status: '' } : { status: s, deletion: '' })}
          items={[{ value: '', text: 'الكل' }, { value: 'pending', text: 'بانتظار المراجعة' }, { value: 'active', text: 'مفعّل' }, { value: 'suspended', text: 'موقوف' }, { value: 'del', text: 'طلبات الحذف' }]} />
        <SearchInput value={v.q} onChange={(q) => f.set({ q })} placeholder="بحث بالاسم" />
        <Select value={v.role} onChange={(role) => f.set({ role })} options={options('role')} all="كل الأدوار" />
      </div>
      {error && <ErrorBox text={error} />}
      <Card pad={false}>
        {loading ? <SkeletonRows /> : !data?.rows.length ? <Empty text="لا يوجد مستخدمون مطابقون" /> : (
          <div className="table-wrap">
            <table className="table">
              <thead><tr><th>المستخدم</th><th>الدور</th><th>الحالة</th><th>المحافظة</th><th>المنشأة</th><th>الترخيص</th><th>التسجيل</th></tr></thead>
              <tbody>
                {data.rows.map((u, i) => (
                  <motion.tr key={u.id} {...rowAnim(i)} className="clickable">
                    <td><Link to={d.link(u.id)} className="cell-main">
                      <Avatar name={u.display_name} size={34} />
                      <span><b>{u.display_name}</b>{u.deletion_requested_at && <small className="danger">طلب حذف الحساب</small>}</span>
                    </Link></td>
                    <td><Badge group="role" value={u.role} /></td>
                    <td><Badge group="account_status" value={u.account_status} /></td>
                    <td>{u.governorate ?? '—'}</td>
                    <td>{u.facility?.name ?? '—'}</td>
                    <td>{u.pro ? (u.pro.verified ? <span className="ok-text"><BadgeCheck size={15} /> موثّق</span> : <span className="warn-text">غير موثّق</span>) : <span className="muted">—</span>}</td>
                    <td className="muted nowrap">{ago(u.created_at)}</td>
                  </motion.tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
        {data && <Pager page={data.page} pages={data.pages} total={data.total} onPage={(p) => f.set({ page: String(p) })} />}
      </Card>
      <Drawer open={d.open} onClose={d.close} wide title="ملف المستخدم">{d.id && <UserDetail id={d.id} />}</Drawer>
    </>
  );
}

type Detail = {
  user: any; pro: any; licenses: string[]; facilities: { id: string; name: string; type: string; governorate: string }[];
  audit: any[]; requests: { rows: any[]; total: number | null }; donations: { rows: any[]; total: number | null }; is_me: boolean;
};

function UserDetail({ id }: { id: string }) {
  const { data, error, loading } = useApi<Detail>('/users/' + id);
  const { run, busy } = useAction();
  const [form, setForm] = useState<{ role: string; status: string; facility_id: string } | null>(null);
  const [reason, setReason] = useState('');
  const [proReason, setProReason] = useState('');
  const [banOpen, setBanOpen] = useState(false);
  const [banReason, setBanReason] = useState('');
  const [superReason, setSuperReason] = useState('');
  const { session } = useSession();
  if (error) return <ErrorBox text={error} />;
  if (loading || !data) return <SkeletonRows rows={8} cols={2} />;
  const u = data.user;
  const fv = form ?? { role: u.role, status: u.account_status, facility_id: u.facility_id ?? '' };

  return (
    <div className="detail">
      <motion.div className="profile-hero" initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }}>
        <Avatar name={u.display_name} size={64} />
        <div>
          <h3>{u.display_name}</h3>
          <div className="row-gap"><Badge group="role" value={u.role} /><Badge group="account_status" value={u.account_status} />{u.email && <span className="muted" dir="ltr">{u.email}</span>}</div>
        </div>
      </motion.div>
      {u.deletion_requested_at && (
        <div className="alert warn"><UserX size={18} /> طلب حذف الحساب في {fmtDate(u.deletion_requested_at)}. الحذف النهائي من لوحة Supabase (Authentication → Users)، ويمكنك إيقاف الحساب من هنا فورًا.</div>
      )}
      <div className="mini-cards">
        <Link to={'/requests?beneficiary=' + id}><ClipboardList size={18} /><span>الطلبات</span><b>{data.requests.total ?? 0}</b></Link>
        <Link to={'/donations?donor=' + id}><HeartHandshake size={18} /><span>التبرعات</span><b>{data.donations.total ?? 0}</b></Link>
        <div><UsersIcon size={18} /><span>عضو منذ</span><b>{ago(u.created_at)}</b></div>
      </div>
      <Info rows={[
        ['المحافظة', u.governorate ?? '—'], ['المنشأة', u.facility?.name ?? '—'], ['اللغة', u.locale],
        ['أكمل الإعداد', u.onboarded ? 'نعم' : 'لا'], ['تاريخ التسجيل', fmtDate(u.created_at)],
        ['المعرّف', <code dir="ltr">{id}</code>],
      ]} />

      <Card title="الدور والحالة" icon={<UsersIcon size={17} />}>
        {data.is_me ? <p className="muted">لا يمكنك تعديل دورك أو حالتك بنفسك.</p> : (
          <form className="stack" onSubmit={async (e) => {
            e.preventDefault();
            if (await run(`/users/${id}/set`, { ...fv, reason })) { setReason(''); setForm(null); }
          }}>
            <div className="grid-2f">
              <Field label="الدور"><Select value={fv.role} onChange={(role) => setForm({ ...fv, role })} options={options('role')} /></Field>
              <Field label="الحالة"><Select value={fv.status} onChange={(status) => setForm({ ...fv, status })} options={options('account_status')} /></Field>
            </div>
            <Field label="المنشأة (للصيدلي والجمعية فقط)">
              <Select value={fv.facility_id} onChange={(facility_id) => setForm({ ...fv, facility_id })} all="— بدون —"
                options={data.facilities.map((f) => ({ value: f.id, text: `${f.name} — ${label('facility_type', f.type)} — ${f.governorate}` }))} />
            </Field>
            <Field label="السبب"><input required minLength={3} maxLength={500} value={reason} onChange={(e) => setReason(e.target.value)} /></Field>
            <div className="row-gap">
              <Button variant="primary" loading={busy}>حفظ التغييرات</Button>
              {u.account_status === 'pending' && (
                <Button type="button" loading={busy} icon={<BadgeCheck size={16} />}
                  onClick={() => run(`/users/${id}/set`, { role: u.role, status: 'active', facility_id: u.facility_id ?? '', reason: reason || 'تمت مراجعة الحساب والموافقة عليه' })}>
                  تفعيل سريع
                </Button>
              )}
              <Button type="button" variant="danger" icon={<Ban size={16} />} onClick={() => setBanOpen(true)}>حظر</Button>
            </div>
          </form>
        )}
      </Card>

      {u.role === 'admin' && (
        <Card title="المدير الرئيسي" icon={<Crown size={17} />} actions={u.is_super_admin ? <Badge t="red">مدير رئيسي</Badge> : <Badge t="gray">{u.admin_scopes ? 'مدير مساعد' : 'مدير'}</Badge>}>
          {!session?.super_admin ? (
            <p className="muted">منح صلاحية المدير أو سحبها وتعديل حسابات المديرين متاحة للمدير الرئيسي فقط.</p>
          ) : (
            <form className="stack" onSubmit={async (e) => {
              e.preventDefault();
              if (await run(`/users/${id}/super-admin`, { on: !u.is_super_admin, reason: superReason })) setSuperReason('');
            }}>
              <p className="muted">المدير الرئيسي يستطيع إضافة مديرين وإيقافهم. لا يمكن إزالة آخر مدير رئيسي.</p>
              <Field label="السبب (يُسجَّل)"><input required minLength={3} maxLength={500} value={superReason} onChange={(e) => setSuperReason(e.target.value)} /></Field>
              <Button variant={u.is_super_admin ? 'danger' : 'primary'} loading={busy} icon={<Crown size={16} />}>
                {u.is_super_admin ? 'إزالة صفة المدير الرئيسي' : 'جعله مديرًا رئيسيًا'}
              </Button>
            </form>
          )}
        </Card>
      )}

      {u.role === 'admin' && !u.is_super_admin && session?.super_admin && <ScopesCard id={id} scopes={u.admin_scopes ?? null} />}

      {data.pro && (
        <Card title="الملف المهني" icon={<BadgeCheck size={17} />} actions={data.pro.verified ? <Badge t="green">موثّق</Badge> : <Badge t="amber">غير موثّق</Badge>}>
          <Info rows={[
            ['الاسم الكامل', data.pro.full_name], ['التخصص', data.pro.specialty], ['رقم الترخيص', data.pro.license_number],
            ['جهة العمل', data.pro.workplace], ['سنوات الخبرة', data.pro.years_experience], ['نبذة', data.pro.bio ?? '—'],
            ['روابط', <span dir="ltr">{data.pro.links ?? '—'}</span>],
          ]} />
          <h4 className="sub-title"><FileText size={16} /> ملفات الترخيص <small className="muted">(روابط صالحة 5 دقائق)</small></h4>
          <div className="thumbs">
            {data.licenses.map((l, i) => <a key={l} className="file-chip" href={l} target="_blank" rel="noopener noreferrer"><FileText size={15} /> ملف {i + 1}</a>)}
            {!data.licenses.length && <span className="muted">لا توجد ملفات.</span>}
          </div>
          <form className="row-gap top-gap" onSubmit={async (e) => {
            e.preventDefault();
            if (await run(`/users/${id}/verify`, { verified: !data.pro.verified, reason: proReason })) setProReason('');
          }}>
            <input className="grow" required minLength={3} maxLength={500} placeholder="السبب (إلزامي)" value={proReason} onChange={(e) => setProReason(e.target.value)} />
            <Button variant={data.pro.verified ? 'danger' : 'primary'} loading={busy} icon={data.pro.verified ? <ShieldOff size={16} /> : <BadgeCheck size={16} />}>
              {data.pro.verified ? 'إلغاء التوثيق' : 'توثيق الترخيص'}
            </Button>
          </form>
        </Card>
      )}

      <Card title="سجل العمليات على الحساب">
        {data.audit.length ? (
          <ol className="timeline">
            {data.audit.map((a) => <li key={a.id}><b dir="ltr">{a.action}</b> <small className="muted">{label('role', a.actor_role)} · {fmtDate(a.created_at)}</small>{a.reason && <p>{a.reason}</p>}</li>)}
          </ol>
        ) : <Empty text="لا توجد عمليات" />}
      </Card>

      <Modal open={banOpen} onClose={() => setBanOpen(false)} title={'حظر ' + u.display_name}>
        <form className="stack" onSubmit={async (e) => {
          e.preventDefault();
          if (await run(`/users/${id}/ban`, { reason: banReason })) { setBanOpen(false); setBanReason(''); }
        }}>
          <div className="alert err"><Ban size={18} /> سيُوقف الحساب، ولن يمكن التسجيل بهذا البريد الإلكتروني مرة أخرى حتى ترفع الحظر.</div>
          <Field label="سبب الحظر"><textarea required minLength={3} maxLength={500} rows={3} value={banReason} onChange={(e) => setBanReason(e.target.value)} /></Field>
          <Button variant="danger" loading={busy}>تأكيد الحظر</Button>
        </form>
      </Modal>
    </div>
  );
}

// Assistant admin areas (super admin only; the database enforces them).
const SCOPES: [string, string][] = [
  ['users', 'المستخدمون والتراخيص'], ['facilities', 'اعتماد المنشآت'], ['content', 'محتوى التطبيق'],
  ['settings', 'الإعدادات وتشغيل الصرف'], ['broadcast', 'إرسال الإشعارات'], ['moderation', 'البلاغات والشكاوى والحظر'],
  ['campaigns', 'حملات التبرع'],
];

function ScopesCard({ id, scopes }: { id: string; scopes: string[] | null }) {
  const { run, busy } = useAction();
  const [limited, setLimited] = useState(scopes !== null);
  const [sel, setSel] = useState<string[]>(scopes ?? []);
  const [reason, setReason] = useState('');
  return (
    <Card title="صلاحيات المدير" icon={<Crown size={17} />} actions={scopes ? <Badge t="amber">مدير مساعد</Badge> : <Badge t="green">كل الصلاحيات</Badge>}>
      <form className="stack" onSubmit={async (e) => {
        e.preventDefault();
        if (await run(`/users/${id}/scopes`, { scopes: limited ? sel : null, reason })) setReason('');
      }}>
        <p className="muted">المدير المساعد يتابع الطلبات والتبرعات والتقارير، ولا ينفّذ إلا المجالات المحددة هنا.</p>
        <label className="check"><input type="checkbox" checked={limited} onChange={(e) => setLimited(e.target.checked)} /> مدير مساعد بصلاحيات محددة</label>
        {limited && SCOPES.map(([k, t]) => (
          <label key={k} className="check">
            <input type="checkbox" checked={sel.includes(k)} onChange={(e) => setSel(e.target.checked ? [...sel, k] : sel.filter((x) => x !== k))} /> {t}
          </label>
        ))}
        <Field label="السبب (يُسجَّل)"><input required minLength={3} maxLength={500} value={reason} onChange={(e) => setReason(e.target.value)} /></Field>
        <Button variant="primary" loading={busy} icon={<Crown size={16} />}>حفظ الصلاحيات</Button>
      </form>
    </Card>
  );
}
