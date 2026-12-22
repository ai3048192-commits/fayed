import { useState } from 'react';
import { motion } from 'framer-motion';
import { Building2, MapPin, Phone, Users, FileBadge, Clock, Navigation } from 'lucide-react';
import { useApi, useFilters } from '../lib/hooks';
import { useAction } from '../lib/session';
import { label, options } from '../lib/labels';
import { ago, fmtDate } from '../lib/format';
import type { Paged } from '../lib/api';
import { FacilityPanel } from './Inventory';
import { Badge, Button, Card, Empty, ErrorBox, Field, Modal, ExportButton, PageHeader, Pager, SearchInput, Segmented, Select, SkeletonRows, spring } from '../components/ui';

type Facility = {
  id: string; name: string; type: string; status: string; governorate: string; address: string; phone: string | null;
  license_number: string | null; created_at: string; staff: number; latitude: number | null; longitude: number | null; working_hours: string | null;
};

export default function Facilities() {
  const f = useFilters(['q', 'type', 'status'] as const);
  const { data, error, loading } = useApi<Paged<Facility>>('/facilities', { ...f.values, page: f.page });
  const [edit, setEdit] = useState<{ f: Facility; mode: 'status' | 'location' | 'panel'; to?: string } | null>(null);

  return (
    <>
      <PageHeader title="المنشآت" subtitle="الصيدليات والجمعيات الخيرية الشريكة: اعتماد، إيقاف، ومواقع على الخريطة." icon={<Building2 size={22} />} actions={<ExportButton name="facilities" rows={data?.rows} columns={[
        ['الاسم', (r) => r.name], ['النوع', (r) => label('facility_type', r.type)], ['الحالة', (r) => label('facility_status', r.status)],
        ['المحافظة', (r) => r.governorate], ['العنوان', (r) => r.address], ['الهاتف', (r) => r.phone], ['الترخيص', (r) => r.license_number],
        ['الموظفون', (r) => r.staff], ['مواعيد العمل', (r) => r.working_hours], ['الموقع', (r) => (r.latitude !== null ? `${r.latitude},${r.longitude}` : '')],
        ['تاريخ التسجيل', (r) => fmtDate(r.created_at)]]} />} />
      <div className="toolbar">
        <Segmented id="fc" value={f.values.status} onChange={(status) => f.set({ status })}
          items={[{ value: '', text: 'الكل' }, ...options('facility_status').map((o) => ({ value: o.value, text: o.text }))]} />
        <SearchInput value={f.values.q} onChange={(q) => f.set({ q })} placeholder="بحث بالاسم" />
        <Select value={f.values.type} onChange={(type) => f.set({ type })} options={options('facility_type')} all="كل الأنواع" />
      </div>
      {error && <ErrorBox text={error} />}
      {loading ? <div className="tiles wide">{Array.from({ length: 6 }).map((_, i) => <div key={i} className="tile sk"><SkeletonRows rows={3} cols={2} /></div>)}</div>
        : !data?.rows.length ? <Card><Empty text="لا توجد منشآت مطابقة" icon={<Building2 size={26} />} /></Card> : (
          <div className="tiles wide">
            {data.rows.map((x, i) => (
              <motion.div key={x.id} className={'tile fac t-' + x.status} initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }}
                transition={{ ...spring, delay: Math.min(i, 12) * 0.04 }} whileHover={{ y: -4 }}>
                <div className="tile-top">
                  <span className={'tile-icon ' + (x.type === 'charity' ? 'amber' : '')}><Building2 size={20} /></span>
                  <Badge group="facility_status" value={x.status} />
                </div>
                <b className="tile-title">{x.name}</b>
                <small className="muted">{label('facility_type', x.type)} · سُجّلت {ago(x.created_at)}</small>
                <ul className="fac-meta">
                  <li><MapPin size={14} />{x.governorate} — {x.address}</li>
                  <li><Phone size={14} /><span dir="ltr">{x.phone ?? '—'}</span></li>
                  <li><FileBadge size={14} />ترخيص: {x.license_number ?? '—'}</li>
                  <li><Users size={14} />{x.staff} موظف</li>
                  {x.working_hours && <li><Clock size={14} />{x.working_hours}</li>}
                  {x.latitude !== null && <li><Navigation size={14} /><a href={`https://www.google.com/maps?q=${x.latitude},${x.longitude}`} target="_blank" rel="noopener noreferrer">عرض على الخريطة</a></li>}
                </ul>
                <div className="tile-actions">
                  {x.status !== 'approved' && <Button variant="primary" onClick={() => setEdit({ f: x, mode: 'status', to: 'approved' })}>اعتماد</Button>}
                  {x.status === 'approved' && <Button variant="danger" onClick={() => setEdit({ f: x, mode: 'status', to: 'suspended' })}>إيقاف</Button>}
                  {x.status === 'pending' && <Button onClick={() => setEdit({ f: x, mode: 'status', to: 'rejected' })}>رفض</Button>}
                  <Button variant="ghost" icon={<MapPin size={15} />} onClick={() => setEdit({ f: x, mode: 'location' })}>الموقع</Button>
                  <Button variant="ghost" icon={<Users size={15} />} onClick={() => setEdit({ f: x, mode: 'panel' })}>الفريق والمخزون</Button>
                </div>
              </motion.div>
            ))}
          </div>
        )}
      {data && <Pager page={data.page} pages={data.pages} total={data.total} onPage={(p) => f.set({ page: String(p) })} />}
      <Modal open={!!edit} onClose={() => setEdit(null)} title={edit ? (edit.mode === 'status' ? `تغيير حالة: ${edit.f.name}` : edit.mode === 'panel' ? `الفريق والتقرير والمخزون: ${edit.f.name}` : `موقع ومواعيد: ${edit.f.name}`) : ''}>
        {edit?.mode === 'status' && <StatusForm f={edit.f} initial={edit.to!} done={() => setEdit(null)} />}
        {edit?.mode === 'location' && <LocationForm f={edit.f} done={() => setEdit(null)} />}
        {edit?.mode === 'panel' && <FacilityPanel facility={edit.f.id} />}
      </Modal>
    </>
  );
}

function StatusForm({ f, initial, done }: { f: Facility; initial: string; done: () => void }) {
  const { run, busy } = useAction();
  const [status, setStatus] = useState(initial);
  const [reason, setReason] = useState('');
  return (
    <form className="stack" onSubmit={async (e) => { e.preventDefault(); if (await run(`/facilities/${f.id}/status`, { status, reason })) done(); }}>
      <Field label="الحالة الجديدة"><Select value={status} onChange={setStatus} options={options('facility_status')} /></Field>
      <Field label="السبب"><textarea rows={3} required minLength={3} maxLength={500} value={reason} onChange={(e) => setReason(e.target.value)} /></Field>
      <Button variant={status === 'approved' ? 'primary' : 'danger'} loading={busy}>حفظ</Button>
    </form>
  );
}

function LocationForm({ f, done }: { f: Facility; done: () => void }) {
  const { run, busy } = useAction();
  const [lat, setLat] = useState(f.latitude?.toString() ?? '');
  const [lng, setLng] = useState(f.longitude?.toString() ?? '');
  const [hours, setHours] = useState(f.working_hours ?? '');
  return (
    <form className="stack" onSubmit={async (e) => { e.preventDefault(); if (await run(`/facilities/${f.id}/location`, { latitude: lat, longitude: lng, working_hours: hours })) done(); }}>
      <div className="grid-2f">
        <Field label="خط العرض"><input dir="ltr" inputMode="decimal" value={lat} onChange={(e) => setLat(e.target.value)} placeholder="30.0444" /></Field>
        <Field label="خط الطول"><input dir="ltr" inputMode="decimal" value={lng} onChange={(e) => setLng(e.target.value)} placeholder="31.2357" /></Field>
      </div>
      <Field label="مواعيد العمل"><input maxLength={120} value={hours} onChange={(e) => setHours(e.target.value)} placeholder="يوميًا 9 ص – 10 م" /></Field>
      <Button variant="primary" loading={busy}>حفظ</Button>
    </form>
  );
}
