import { useState } from 'react';
import { Link } from 'react-router-dom';
import { AnimatePresence, motion } from 'framer-motion';
import { ClipboardList, AlertTriangle, FileImage, Phone, Send, UserCog, StickyNote, Route as RouteIcon, ShieldAlert } from 'lucide-react';
import { useApi, useFilters } from '../lib/hooks';
import { useAction } from '../lib/session';
import { label, options } from '../lib/labels';
import { ago, fmtDate } from '../lib/format';
import type { Paged } from '../lib/api';
import {
  Avatar, Badge, Button, Card, Drawer, Empty, ErrorBox, Field, Info, ExportButton, PageHeader, Pager, SearchInput, Segmented, Select,
  SkeletonRows, rowAnim, useDetail,
} from '../components/ui';

type Row = {
  id: string; medicine_name: string; quantity: number; governorate: string; status: string; risk_flags: string[];
  requires_prescription: boolean; appeal_count: number; created_at: string;
  beneficiary: { display_name: string } | null; facility: { name: string } | null; doctor: { display_name: string } | null;
};

const QUICK = [
  { value: '', text: 'الكل' },
  { value: 'open', text: 'المفتوحة' },
  { value: 'risk', text: 'خطرة' },
  { value: 'appealed', text: 'تظلّمات' },
];

export function Requests() {
  const f = useFilters(['q', 'gov', 'status', 'open', 'risk', 'beneficiary'] as const);
  const v = f.values;
  const { data, error, loading } = useApi<Paged<Row>>('/requests', { ...v, page: f.page });
  const d = useDetail('/requests');
  const quick = v.risk ? 'risk' : v.open ? 'open' : v.status === 'appealed' ? 'appealed' : '';

  return (
    <>
      <PageHeader title="طلبات الأدوية" subtitle="تابع كل طلب من الإرسال حتى الصرف، وتدخّل عند الحاجة." icon={<ClipboardList size={22} />} actions={<ExportButton name="requests" rows={data?.rows} columns={[
        ['المعرّف', (r) => r.id], ['الدواء', (r) => r.medicine_name], ['الكمية', (r) => r.quantity], ['المحافظة', (r) => r.governorate],
        ['الحالة', (r) => label('request_status', r.status)], ['المستفيد', (r) => r.beneficiary?.display_name], ['المنشأة', (r) => r.facility?.name],
        ['الطبيب', (r) => r.doctor?.display_name], ['مؤشرات الخطر', (r) => r.risk_flags], ['التاريخ', (r) => fmtDate(r.created_at)]]} />} />
      <div className="toolbar">
        <Segmented id="rq" value={quick} onChange={(q) => f.set({ open: q === 'open' || q === 'risk' ? '1' : '', risk: q === 'risk' ? '1' : '', status: q === 'appealed' ? 'appealed' : '' })} items={QUICK} />
        <SearchInput value={v.q} onChange={(q) => f.set({ q })} placeholder="اسم الدواء" />
        <SearchInput value={v.gov} onChange={(gov) => f.set({ gov })} placeholder="المحافظة" />
        <Select value={v.status} onChange={(status) => f.set({ status })} options={options('request_status')} all="كل الحالات" />
      </div>
      {error && <ErrorBox text={error} />}
      <Card pad={false}>
        {loading ? <SkeletonRows /> : !data?.rows.length ? <Empty text="لا توجد طلبات مطابقة" /> : (
          <div className="table-wrap">
            <table className="table">
              <thead><tr><th>الدواء</th><th>المستفيد</th><th>المنشأة / الطبيب</th><th>المحافظة</th><th>الحالة</th><th>المخاطر</th><th>منذ</th></tr></thead>
              <tbody>
                {data.rows.map((r, i) => (
                  <motion.tr key={r.id} {...rowAnim(i)} className={'clickable' + (r.risk_flags.length ? ' risk' : '')}>
                    <td><Link to={d.link(r.id)} className="cell-main">
                      <span className="cell-icon"><ClipboardList size={16} /></span>
                      <span><b>{r.medicine_name}</b><small className="muted">× {r.quantity}{r.requires_prescription ? ' · يحتاج روشتة' : ''}</small></span>
                    </Link></td>
                    <td><span className="who"><Avatar name={r.beneficiary?.display_name} size={26} />{r.beneficiary?.display_name ?? '—'}</span></td>
                    <td><span>{r.facility?.name ?? '—'}</span><small className="muted block">{r.doctor?.display_name ? 'د. ' + r.doctor.display_name : ''}</small></td>
                    <td>{r.governorate}</td>
                    <td><Badge group="request_status" value={r.status} />{r.appeal_count > 0 && <small className="muted"> (تظلّم)</small>}</td>
                    <td>{r.risk_flags.length ? <span className="risk-tag"><AlertTriangle size={13} />{r.risk_flags.join('، ')}</span> : <span className="muted">—</span>}</td>
                    <td className="muted nowrap">{ago(r.created_at)}</td>
                  </motion.tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
        {data && <Pager page={data.page} pages={data.pages} total={data.total} onPage={(p) => f.set({ page: String(p) })} />}
      </Card>
      <Drawer open={d.open} onClose={d.close} wide title="تفاصيل الطلب">
        {d.id && <RequestDetail id={d.id} />}
      </Drawer>
    </>
  );
}

type Detail = {
  request: any; contact: any; events: any[]; notes: any[]; prescriptions: string[]; targets: string[];
  doctors: { id: string; display_name: string; governorate: string | null; pro: { specialty: string } }[];
  facilities: { id: string; name: string; governorate: string }[];
};

function RequestDetail({ id }: { id: string }) {
  const { data, error, loading } = useApi<Detail>('/requests/' + id);
  const [tab, setTab] = useState('info');
  if (error) return <ErrorBox text={error} />;
  if (loading || !data) return <SkeletonRows rows={8} cols={2} />;
  const r = data.request;
  return (
    <div className="detail">
      <motion.div className="detail-hero" initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }}>
        <span className="detail-icon"><ClipboardList size={24} /></span>
        <div>
          <h3>{r.medicine_name} <small className="muted">{r.strength ?? ''}</small></h3>
          <div className="row-gap"><Badge group="request_status" value={r.status} /><span className="muted">{fmtDate(r.created_at)}</span></div>
        </div>
      </motion.div>
      {r.risk_flags.length > 0 && <div className="alert warn"><ShieldAlert size={18} /> مؤشرات خطر: {r.risk_flags.join('، ')}</div>}
      <Segmented id="rqd" value={tab} onChange={setTab} items={[
        { value: 'info', text: 'التفاصيل' }, { value: 'act', text: 'الإجراءات' },
        { value: 'flow', text: 'المسار', count: data.events.length }, { value: 'notes', text: 'ملاحظات', count: data.notes.length },
      ]} />
      <AnimatePresence mode="wait">
        <motion.div key={tab} initial={{ opacity: 0, y: 8 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, y: -8 }} transition={{ duration: 0.18 }}>
          {tab === 'info' && <RequestInfo data={data} />}
          {tab === 'act' && <RequestActions data={data} />}
          {tab === 'flow' && (
            <ol className="timeline">
              {data.events.map((e, i) => (
                <motion.li key={e.id} initial={{ opacity: 0, x: 16 }} animate={{ opacity: 1, x: 0 }} transition={{ delay: i * 0.06 }}>
                  <Badge group="request_status" value={e.status} />
                  <small className="muted"> {fmtDate(e.created_at)} — {label('role', e.actor_role)}</small>
                  {e.message && <p>{e.message}</p>}
                </motion.li>
              ))}
              {!data.events.length && <Empty text="لا توجد أحداث" />}
            </ol>
          )}
          {tab === 'notes' && <Notes id={id} notes={data.notes} />}
        </motion.div>
      </AnimatePresence>
    </div>
  );
}

function RequestInfo({ data }: { data: Detail }) {
  const r = data.request;
  const c = data.contact;
  return (
    <>
      <Info rows={[
        ['الدواء', `${r.medicine_name} ${r.strength ?? ''} — ${r.dosage_form}`],
        ['المادة الفعالة', r.active_ingredient ?? '—'],
        ['الكمية', r.quantity],
        ['المستفيد', <Link to={'/users/' + r.beneficiary_id}>{r.beneficiary?.display_name ?? '—'}</Link>],
        ['المحافظة', r.governorate],
        ['المنشأة', r.facility?.name ?? '—'],
        ['الطبيب المُسند', r.doctor?.display_name ?? '—'],
        ['لشخص آخر', r.for_someone_else ? 'نعم' : 'لا'],
        ['يحتاج روشتة', r.requires_prescription ? 'نعم' : 'لا'],
        ['ملاحظات', r.notes ?? '—'],
        ...(r.info_request ? [['معلومات مطلوبة', r.info_request] as [string, string]] : []),
        ...(r.info_response ? [['رد المستفيد', r.info_response] as [string, string]] : []),
        ...(r.appeal_reason ? [['سبب التظلّم', r.appeal_reason] as [string, string]] : []),
        ...(r.rejection_reason ? [['سبب الرفض', r.rejection_reason] as [string, string]] : []),
      ]} />
      <h4 className="sub-title"><FileImage size={16} /> الروشتة <small className="muted">(روابط صالحة 5 دقائق)</small></h4>
      <div className="thumbs">
        {data.prescriptions.map((u, i) => (
          <motion.a key={u} href={u} target="_blank" rel="noopener noreferrer" className="thumb" initial={{ opacity: 0, scale: 0.9 }} animate={{ opacity: 1, scale: 1 }} transition={{ delay: i * 0.06 }} whileHover={{ scale: 1.04 }}>
            <img src={u} alt={'صفحة ' + (i + 1)} />
          </motion.a>
        ))}
        {!data.prescriptions.length && <span className="muted">لا توجد ملفات.</span>}
      </div>
      {c && (
        <>
          <h4 className="sub-title"><Phone size={16} /> بيانات التواصل <small className="muted">(للمدير والمنشأة فقط)</small></h4>
          <Info rows={[
            ['الاسم', c.full_name], ['الهاتف', <span dir="ltr">{c.phone}</span>], ['العنوان', c.address || '—'],
            ...(c.patient_name ? [['المريض', `${c.patient_name} (${c.relation ?? ''})`] as [string, string]] : []),
          ]} />
        </>
      )}
    </>
  );
}

function RequestActions({ data }: { data: Detail }) {
  const r = data.request;
  const { run, busy } = useAction();
  const [to, setTo] = useState(data.targets[0] ?? '');
  const [text, setText] = useState('');
  const [reason, setReason] = useState('');
  const [flags, setFlags] = useState((r.risk_flags as string[]).join(','));
  const [doctor, setDoctor] = useState('');
  const [facility, setFacility] = useState('');
  const [aReason, setAReason] = useState('');
  const textLabel = to === 'rejected' ? 'سبب الرفض (يظهر للمستفيد)' : to === 'needs_info' ? 'المعلومات المطلوبة من المستفيد' : 'رسالة للمستفيد (اختياري)';

  return (
    <div className="stack">
      <Card title="تغيير الحالة" icon={<Send size={17} />}>
        {!data.targets.length ? <p className="muted">لا توجد انتقالات متاحة من هذه الحالة.</p> : (
          <form className="stack" onSubmit={async (e) => {
            e.preventDefault();
            if (await run(`/requests/${r.id}/transition`, { to, text, reason, risk_flags: flags })) { setText(''); setReason(''); }
          }}>
            <div className="choice-row">
              {data.targets.map((t) => (
                <button type="button" key={t} className={'choice' + (to === t ? ' on' : '')} onClick={() => setTo(t)}>
                  {to === t && <motion.span layoutId="choice-rq" className="choice-bg" />}
                  <Badge group="request_status" value={t} />
                </button>
              ))}
            </div>
            <Field label={textLabel}><textarea rows={3} maxLength={500} value={text} onChange={(e) => setText(e.target.value)} required={to === 'rejected' || to === 'needs_info'} /></Field>
            <Field label="سبب داخلي للسجل (اختياري)"><input maxLength={500} value={reason} onChange={(e) => setReason(e.target.value)} /></Field>
            <Field label="مؤشرات الخطر" hint="مفصولة بفاصلة، حروف إنجليزية صغيرة"><input dir="ltr" pattern="[a-z_, ]*" value={flags} onChange={(e) => setFlags(e.target.value)} /></Field>
            <Button variant={to === 'rejected' ? 'danger' : 'primary'} loading={busy}>تنفيذ: {label('request_status', to)}</Button>
          </form>
        )}
      </Card>
      {!['fulfilled', 'cancelled'].includes(r.status) && (
        <Card title="إسناد لطبيب أو نقل لمنشأة" icon={<UserCog size={17} />}>
          <form className="stack" onSubmit={async (e) => {
            e.preventDefault();
            if (await run(`/requests/${r.id}/assign`, { doctor_id: doctor, facility_id: facility, reason: aReason })) setAReason('');
          }}>
            <Field label="طبيب موثّق">
              <Select value={doctor} onChange={setDoctor} all="— بدون تغيير —" options={data.doctors.map((d) => ({ value: d.id, text: `${d.display_name} — ${d.pro?.specialty ?? ''} — ${d.governorate ?? ''}` }))} />
            </Field>
            <Field label="نقل لمنشأة">
              <Select value={facility} onChange={setFacility} all="— بدون تغيير —" options={data.facilities.map((f) => ({ value: f.id, text: `${f.name} — ${f.governorate}` }))} />
            </Field>
            <Field label="السبب"><input required minLength={3} maxLength={500} value={aReason} onChange={(e) => setAReason(e.target.value)} /></Field>
            <Button loading={busy} icon={<RouteIcon size={16} />}>إسناد</Button>
          </form>
        </Card>
      )}
    </div>
  );
}

function Notes({ id, notes }: { id: string; notes: any[] }) {
  const { run, busy } = useAction();
  const [body, setBody] = useState('');
  return (
    <div className="stack">
      <div className="notes">
        {notes.map((n, i) => (
          <motion.div key={n.id} className="note" initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: i * 0.05 }}>
            <Avatar name={n.author?.display_name} size={30} />
            <div><b>{n.author?.display_name}</b> <small className="muted">{label('role', n.author_role)} · {ago(n.created_at)}</small><p>{n.body}</p></div>
          </motion.div>
        ))}
        {!notes.length && <Empty text="لا توجد ملاحظات داخلية" icon={<StickyNote size={24} />} />}
      </div>
      <form className="note-form" onSubmit={async (e) => { e.preventDefault(); if (await run(`/requests/${id}/note`, { body })) setBody(''); }}>
        <textarea rows={2} required maxLength={2000} placeholder="اكتب ملاحظة للفريق…" value={body} onChange={(e) => setBody(e.target.value)} />
        <Button variant="primary" loading={busy} icon={<Send size={16} />}>إضافة</Button>
      </form>
    </div>
  );
}
