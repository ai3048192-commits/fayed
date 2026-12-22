import { useState } from 'react';
import { Link } from 'react-router-dom';
import { motion } from 'framer-motion';
import { HeartHandshake, Pill, CheckCircle2, Circle, Image as ImageIcon, MapPin, Building2, CalendarClock } from 'lucide-react';
import { useApi, useFilters } from '../lib/hooks';
import { useAction } from '../lib/session';
import { label, options } from '../lib/labels';
import { ago, expiry, fmtDate } from '../lib/format';
import type { Paged } from '../lib/api';
import {
  Avatar, Badge, Button, Card, Drawer, Empty, ErrorBox, Field, Info, ExportButton, PageHeader, Pager, SearchInput, Segmented, Select,
  SkeletonRows, rowAnim, useDetail, spring,
} from '../components/ui';

type Row = {
  id: string; medicine_name: string; quantity: number; dosage_form: string; expiry_year: number; expiry_month: number;
  governorate: string; status: string; created_at: string; photo_count: number;
  donor: { display_name: string } | null; facility: { name: string } | null;
};

function expiryTone(m: number, y: number) {
  const months = (y - new Date().getFullYear()) * 12 + (m - (new Date().getMonth() + 1));
  return months < 0 ? 'red' : months < 3 ? 'amber' : 'green';
}

export function Donations() {
  const f = useFilters(['q', 'status', 'pending', 'donor'] as const);
  const v = f.values;
  const { data, error, loading } = useApi<Paged<Row>>('/donations', { ...v, page: f.page });
  const d = useDetail('/donations');
  const quick = v.pending ? 'pending' : v.status;
  return (
    <>
      <PageHeader title="التبرعات" subtitle="راجع التبرعات الواردة، افحصها، واجعلها متاحة للمحتاجين." icon={<HeartHandshake size={22} />} actions={<ExportButton name="donations" rows={data?.rows} columns={[
        ['المعرّف', (r) => r.id], ['الدواء', (r) => r.medicine_name], ['الكمية', (r) => r.quantity], ['الشكل', (r) => r.dosage_form],
        ['الصلاحية', (r) => `${r.expiry_month}/${r.expiry_year}`], ['المحافظة', (r) => r.governorate], ['الحالة', (r) => label('donation_status', r.status)],
        ['المتبرع', (r) => r.donor?.display_name], ['المنشأة', (r) => r.facility?.name], ['التاريخ', (r) => fmtDate(r.created_at)]]} />} />
      <div className="toolbar">
        <Segmented id="dn" value={quick} onChange={(q) => f.set({ pending: q === 'pending' ? '1' : '', status: q === 'pending' ? '' : q })}
          items={[{ value: '', text: 'الكل' }, { value: 'pending', text: 'تحتاج مراجعة' }, { value: 'accepted', text: 'مقبولة' }, { value: 'available', text: 'متاحة' }]} />
        <SearchInput value={v.q} onChange={(q) => f.set({ q })} placeholder="اسم الدواء" />
        <Select value={v.status} onChange={(status) => f.set({ status, pending: '' })} options={options('donation_status')} all="كل الحالات" />
      </div>
      {error && <ErrorBox text={error} />}
      <Card pad={false}>
        {loading ? <SkeletonRows /> : !data?.rows.length ? <Empty text="لا توجد تبرعات مطابقة" /> : (
          <div className="table-wrap">
            <table className="table">
              <thead><tr><th>الدواء</th><th>الكمية</th><th>الصلاحية</th><th>المتبرع</th><th>منشأة التسليم</th><th>الحالة</th><th>منذ</th></tr></thead>
              <tbody>
                {data.rows.map((r, i) => (
                  <motion.tr key={r.id} {...rowAnim(i)} className="clickable">
                    <td><Link to={d.link(r.id)} className="cell-main">
                      <span className="cell-icon amber"><Pill size={16} /></span>
                      <span><b>{r.medicine_name}</b><small className="muted">{r.dosage_form} · {r.governorate}</small></span>
                    </Link></td>
                    <td><b>{r.quantity}</b></td>
                    <td><Badge t={expiryTone(r.expiry_month, r.expiry_year)}><span dir="ltr">{expiry(r.expiry_month, r.expiry_year)}</span></Badge></td>
                    <td><span className="who"><Avatar name={r.donor?.display_name} size={26} />{r.donor?.display_name ?? '—'}</span></td>
                    <td>{r.facility?.name ?? '—'}</td>
                    <td><Badge group="donation_status" value={r.status} /></td>
                    <td className="muted nowrap">{ago(r.created_at)}</td>
                  </motion.tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
        {data && <Pager page={data.page} pages={data.pages} total={data.total} onPage={(p) => f.set({ page: String(p) })} />}
      </Card>
      <Drawer open={d.open} onClose={d.close} wide title="تفاصيل التبرع">{d.id && <DonationDetail id={d.id} />}</Drawer>
    </>
  );
}

const CHECKS: [string, string][] = [
  ['expiryOk', 'تاريخ الصلاحية مناسب'], ['packagingOk', 'العبوة سليمة ومغلقة'],
  ['storageOk', 'ظروف التخزين سليمة'], ['notRestricted', 'ليس من الأدوية الممنوع التبرع بها'],
];

function DonationDetail({ id }: { id: string }) {
  const { data, error, loading } = useApi<{ donation: any; photos: string[]; audit: any[]; targets: string[] }>('/donations/' + id);
  const { run, busy } = useAction();
  const [to, setTo] = useState('');
  const [checks, setChecks] = useState<Record<string, boolean>>({});
  const [batch, setBatch] = useState<string | null>(null);
  const [reason, setReason] = useState('');
  if (error) return <ErrorBox text={error} />;
  if (loading || !data) return <SkeletonRows rows={8} cols={2} />;
  const dn = data.donation;
  const target = to || data.targets[0] || '';
  const allChecked = CHECKS.every(([k]) => checks[k]);

  return (
    <div className="detail">
      <motion.div className="detail-hero" initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }}>
        <span className="detail-icon amber"><Pill size={24} /></span>
        <div>
          <h3>{dn.medicine_name} <small className="muted">{dn.strength ?? ''}</small></h3>
          <div className="row-gap"><Badge group="donation_status" value={dn.status} /><span className="muted">{fmtDate(dn.created_at)}</span></div>
        </div>
      </motion.div>

      <div className="thumbs big">
        {data.photos.map((u, i) => (
          <motion.a key={u} href={u} target="_blank" rel="noopener noreferrer" className="thumb" initial={{ opacity: 0, scale: 0.9 }} animate={{ opacity: 1, scale: 1 }} transition={{ delay: i * 0.07 }} whileHover={{ scale: 1.04 }}>
            <img src={u} alt={'صورة ' + (i + 1)} />
          </motion.a>
        ))}
        {!data.photos.length && <div className="thumb empty-thumb"><ImageIcon size={22} /><span>لا توجد صور</span></div>}
      </div>

      <div className="mini-cards">
        <div><CalendarClock size={18} /><span>الصلاحية</span><b dir="ltr">{expiry(dn.expiry_month, dn.expiry_year)}</b></div>
        <div><Pill size={18} /><span>الكمية</span><b>{dn.quantity}</b></div>
        <div><MapPin size={18} /><span>المحافظة</span><b>{dn.governorate}</b></div>
      </div>

      <Info rows={[
        ['الشكل', dn.dosage_form], ['المادة الفعالة', dn.active_ingredient ?? '—'], ['التصنيف', dn.category ?? '—'],
        ['التخزين', dn.storage_note ?? '—'],
        ['المتبرع', <Link to={'/users/' + dn.donor_id}>{dn.donor?.display_name ?? '—'}</Link>],
        ['منشأة التسليم', <span><Building2 size={14} /> {dn.facility?.name ?? '—'} <small className="muted">{dn.facility?.address ?? ''}</small></span>],
        ['رقم التشغيلة', dn.batch_number ?? '—'], ['راجعه', dn.reviewer?.display_name ?? '—'],
        ...(dn.rejection_reason ? [['سبب الرفض', dn.rejection_reason] as [string, string]] : []),
      ]} />

      <Card title="المراجعة" icon={<CheckCircle2 size={17} />}>
        {!data.targets.length ? <p className="muted">لا توجد انتقالات متاحة من هذه الحالة.</p> : (
          <form className="stack" onSubmit={async (e) => {
            e.preventDefault();
            if (await run(`/donations/${id}/review`, { to: target, checks, batch: batch ?? dn.batch_number ?? '', reason })) { setReason(''); setTo(''); }
          }}>
            <div className="choice-row">
              {data.targets.map((t) => (
                <button type="button" key={t} className={'choice' + (target === t ? ' on' : '')} onClick={() => setTo(t)}>
                  {target === t && <motion.span layoutId="choice-dn" className="choice-bg" transition={spring} />}
                  <Badge group="donation_status" value={t} />
                </button>
              ))}
            </div>
            {target === 'accepted' && (
              <div className="checklist">
                <div className="checklist-head"><span>قائمة الفحص</span><span className="muted">{CHECKS.filter(([k]) => checks[k]).length}/4</span></div>
                <div className="progress"><motion.i animate={{ scaleX: CHECKS.filter(([k]) => checks[k]).length / 4 }} transition={spring} /></div>
                {CHECKS.map(([k, t]) => (
                  <motion.button type="button" key={k} className={'check-item' + (checks[k] ? ' on' : '')} whileTap={{ scale: 0.98 }}
                    onClick={() => setChecks((c) => ({ ...c, [k]: !c[k] }))}>
                    {checks[k] ? <CheckCircle2 size={18} /> : <Circle size={18} />}{t}
                  </motion.button>
                ))}
              </div>
            )}
            <Field label="رقم التشغيلة (اختياري)"><input maxLength={40} value={batch ?? dn.batch_number ?? ''} onChange={(e) => setBatch(e.target.value)} /></Field>
            <Field label={target === 'rejected' ? 'سبب الرفض (إلزامي)' : 'ملاحظة (اختياري)'}>
              <input maxLength={500} required={target === 'rejected'} value={reason} onChange={(e) => setReason(e.target.value)} />
            </Field>
            <Button variant={target === 'rejected' ? 'danger' : 'primary'} loading={busy} disabled={target === 'accepted' && !allChecked}>
              تنفيذ: {label('donation_status', target)}
            </Button>
          </form>
        )}
      </Card>

      {data.audit.length > 0 && (
        <Card title="السجل">
          <ol className="timeline">
            {data.audit.map((a) => (
              <li key={a.id}><b dir="ltr">{a.action}</b> <small className="muted">{label('role', a.actor_role)} · {fmtDate(a.created_at)}</small>{a.reason && <p>{a.reason}</p>}</li>
            ))}
          </ol>
        </Card>
      )}
    </div>
  );
}

// ------------------------------------------------------------------ catalog
type CatalogRow = {
  donation_id: string; medicine_name: string; strength: string | null; active_ingredient: string | null; dosage_form: string;
  expiry_year: number; expiry_month: number; facility_name: string; governorate: string; listed_at: string; quantity?: number;
};

export function Catalog() {
  const f = useFilters(['q', 'gov'] as const);
  const { data, error, loading } = useApi<Paged<CatalogRow>>('/catalog', { ...f.values, page: f.page });
  return (
    <>
      <PageHeader title="الأدوية المتاحة" subtitle="يظهر الدواء هنا تلقائيًا عندما يصبح التبرع «متاحًا»، ويختفي عند صرفه أو سحبه أو انتهاء صلاحيته." icon={<Pill size={22} />} actions={<ExportButton name="catalog" rows={data?.rows} columns={[
        ['الدواء', (r) => r.medicine_name], ['التركيز', (r) => r.strength], ['المادة الفعالة', (r) => r.active_ingredient], ['الشكل', (r) => r.dosage_form],
        ['الكمية', (r) => r.quantity], ['الصلاحية', (r) => `${r.expiry_month}/${r.expiry_year}`], ['المنشأة', (r) => r.facility_name],
        ['المحافظة', (r) => r.governorate], ['أُتيح في', (r) => fmtDate(r.listed_at)]]} />} />
      <div className="toolbar">
        <SearchInput value={f.values.q} onChange={(q) => f.set({ q })} placeholder="اسم الدواء" />
        <SearchInput value={f.values.gov} onChange={(gov) => f.set({ gov })} placeholder="المحافظة" />
      </div>
      {error && <ErrorBox text={error} />}
      {loading ? <div className="tiles">{Array.from({ length: 8 }).map((_, i) => <div key={i} className="tile sk"><SkeletonRows rows={2} cols={2} /></div>)}</div>
        : !data?.rows.length ? <Card><Empty text="لا توجد أدوية متاحة حاليًا" icon={<Pill size={26} />} /></Card> : (
          <div className="tiles">
            {data.rows.map((c, i) => (
              <motion.div key={c.donation_id} initial={{ opacity: 0, y: 20, scale: 0.96 }} animate={{ opacity: 1, y: 0, scale: 1 }}
                transition={{ ...spring, delay: Math.min(i, 12) * 0.035 }} whileHover={{ y: -5 }}>
                <Link to={'/donations/' + c.donation_id} className="tile">
                  <div className="tile-top">
                    <span className="tile-icon"><Pill size={20} /></span>
                    <Badge t={expiryTone(c.expiry_month, c.expiry_year)}><span dir="ltr">{expiry(c.expiry_month, c.expiry_year)}</span></Badge>
                  </div>
                  <b className="tile-title">{c.medicine_name} <small className="muted">{c.strength ?? ''}</small></b>
                  <small className="muted">{c.active_ingredient ?? c.dosage_form}</small>
                  <div className="tile-foot">
                    <span><Building2 size={13} /> {c.facility_name}</span>
                    <span><MapPin size={13} /> {c.governorate}</span>
                  </div>
                </Link>
              </motion.div>
            ))}
          </div>
        )}
      {data && <Pager page={data.page} pages={data.pages} total={data.total} onPage={(p) => f.set({ page: String(p) })} />}
    </>
  );
}

