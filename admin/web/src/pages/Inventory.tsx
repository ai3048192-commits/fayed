import { useState } from 'react';
import { Boxes, Users, BarChart3, PackageCheck, AlertTriangle } from 'lucide-react';
import { useApi, useFilters } from '../lib/hooks';
import { label } from '../lib/labels';
import { ago, fmtDate } from '../lib/format';
import type { Paged } from '../lib/api';
import { Badge, Card, Empty, ErrorBox, ExportButton, PageHeader, Segmented, Select, SkeletonRows } from '../components/ui';

// Needs migration 20261222400000 (staff_inventory, staff_facility_report,
// admin_facility_staff). Before it, the endpoints answer with the database error.

type Reservation = { request_id: string; quantity: number; match_kind: string; reserved_at: string };
type Item = {
  donation_id: string; status: string; medicine_name: string; active_ingredient: string | null; strength: string | null;
  dosage_form: string; batch_number: string | null; expiry_year: number; expiry_month: number; months_left: number;
  expired: boolean; quantity: number; reserved: number; consumed: number; free: number; reservations: Reservation[];
};
type Totals = { items: number; boxes: number; free: number; reserved: number; expiring: number };
type InventoryRes = { result: { facility: { id: string; name: string; type: string }; view: string; totals: Totals; items: Item[] } };
type Staff = {
  id: string; display_name: string; role: string; account_status: string; verified: boolean; license_number: string | null;
  joined_at: string; last_action_at: string | null; actions_30d: number;
};
type Report = {
  days: number; donations: { received: number; boxes_offered: number; by_status: Record<string, number> };
  requests: { received: number; open_now: number; by_status: Record<string, number> };
  handovers: { count: number; avg_hours_from_request: number };
  stock: { boxes_handed_over: number; substitutes_approved: number; reservations_released: number; reserved_now: number };
  inventory: Totals; staff_active: number;
};

const VIEWS = [
  { value: 'available', text: 'المتاح' }, { value: 'incoming', text: 'قيد الاستلام' },
  { value: 'expiring', text: 'قريب الانتهاء' }, { value: 'all', text: 'الكل' },
];

export default function Inventory() {
  const f = useFilters(['facility', 'view'] as const);
  const facs = useApi<Paged<{ id: string; name: string; type: string }>>('/facilities', { status: 'approved', page: 1 }, { live: false });
  const facility = f.values.facility || facs.data?.rows[0]?.id || '';
  return (
    <>
      <PageHeader title="المخزون" subtitle="مخزون كل منشأة علبةً بعلبة: المتاح، والمحجوز لطلبات، وما تم تسليمه، وقريب الانتهاء." icon={<Boxes size={22} />} />
      <div className="toolbar">
        <Select value={facility} onChange={(v) => f.set({ facility: v })}
          options={(facs.data?.rows ?? []).map((x) => ({ value: x.id, text: x.name }))} />
        <Segmented id="inv" value={f.values.view || 'available'} onChange={(view) => f.set({ view })} items={VIEWS} />
      </div>
      {facs.error && <ErrorBox text={facs.error} />}
      {facility ? <InventoryTable facility={facility} view={f.values.view || 'available'} />
        : !facs.loading && <Card><Empty text="لا توجد منشآت معتمدة" icon={<Boxes size={26} />} /></Card>}
      <p className="muted">تعرض هذه الصفحة أول 24 منشأة معتمدة؛ لمنشأة أخرى افتح «المنشآت» ثم «الفريق والمخزون».</p>
    </>
  );
}

export function InventoryTable({ facility, view = 'available' }: { facility: string; view?: string }) {
  const { data, error, loading } = useApi<InventoryRes>(`/facilities/${facility}/inventory`, { view });
  const inv = data?.result;
  if (error) return <ErrorBox text={error} />;
  if (loading || !inv) return <Card><SkeletonRows rows={5} cols={6} /></Card>;
  return (
    <Card title={inv.facility.name} icon={<PackageCheck size={17} />} pad={false}
      actions={<ExportButton name={'inventory-' + inv.view} rows={inv.items} columns={[
        ['الدواء', (r) => r.medicine_name], ['المادة الفعالة', (r) => r.active_ingredient], ['التركيز', (r) => r.strength],
        ['الشكل', (r) => r.dosage_form], ['التشغيلة', (r) => r.batch_number], ['الصلاحية', (r) => `${r.expiry_month}/${r.expiry_year}`],
        ['الحالة', (r) => label('donation_status', r.status)], ['الكمية', (r) => r.quantity], ['محجوز', (r) => r.reserved],
        ['سُلّم', (r) => r.consumed], ['متاح', (r) => r.free]]} />}>
      <div className="stat-row" style={{ display: 'flex', gap: 16, flexWrap: 'wrap', padding: '12px 16px' }}>
        <span>أصناف: <b>{inv.totals.items}</b></span><span>علب في المخزون: <b>{inv.totals.boxes}</b></span>
        <span>متاح: <b>{inv.totals.free}</b></span><span>محجوز: <b>{inv.totals.reserved}</b></span>
        <span>قريب الانتهاء: <b>{inv.totals.expiring}</b></span>
      </div>
      {!inv.items.length ? <Empty text="لا يوجد مخزون في هذا العرض" icon={<Boxes size={26} />} /> : (
        <div className="table-wrap">
          <table className="table">
            <thead><tr><th>الدواء</th><th>الصلاحية</th><th>الحالة</th><th>الكمية</th><th>محجوز</th><th>سُلّم</th><th>متاح</th></tr></thead>
            <tbody>
              {inv.items.map((x) => (
                <tr key={x.donation_id}>
                  <td><b>{x.medicine_name}</b> <small className="muted">{[x.strength, x.dosage_form, x.active_ingredient].filter(Boolean).join(' · ')}</small>
                    {x.batch_number && <small className="muted"> · تشغيلة {x.batch_number}</small>}</td>
                  <td>{x.expiry_month}/{x.expiry_year} {x.expired ? <Badge t="red">منتهي</Badge> : x.months_left < 3 ? <Badge t="amber"><AlertTriangle size={12} /> {x.months_left} شهر</Badge> : null}</td>
                  <td><Badge group="donation_status" value={x.status} /></td>
                  <td>{x.quantity}</td>
                  <td title={x.reservations.map((r) => `${r.quantity} لطلب ${r.request_id.slice(0, 8)} (${r.match_kind === 'substitute' ? 'بديل' : 'تطابق'})`).join('\n')}>{x.reserved}</td>
                  <td>{x.consumed}</td>
                  <td><b>{x.free}</b></td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </Card>
  );
}

/** Facility details for the admin: staff, activity report, stock. */
export function FacilityPanel({ facility }: { facility: string }) {
  const [tab, setTab] = useState('staff');
  return (
    <div className="stack">
      <Segmented id="fp" value={tab} onChange={setTab} items={[
        { value: 'staff', text: 'الفريق' }, { value: 'report', text: 'التقرير' }, { value: 'stock', text: 'المخزون' }]} />
      {tab === 'staff' && <FacilityStaff facility={facility} />}
      {tab === 'report' && <FacilityReport facility={facility} />}
      {tab === 'stock' && <InventoryTable facility={facility} view="all" />}
    </div>
  );
}

function FacilityStaff({ facility }: { facility: string }) {
  const { data, error, loading } = useApi<{ result: Staff[] }>(`/facilities/${facility}/staff`);
  if (error) return <ErrorBox text={error} />;
  if (loading || !data) return <SkeletonRows rows={3} cols={4} />;
  if (!data.result.length) return <Empty text="لا يوجد موظفون مرتبطون بهذه المنشأة" icon={<Users size={24} />} />;
  return (
    <table className="table">
      <thead><tr><th>الاسم</th><th>الدور</th><th>الحالة</th><th>الترخيص</th><th>آخر نشاط</th><th>عمليات 30 يومًا</th></tr></thead>
      <tbody>
        {data.result.map((s) => (
          <tr key={s.id}>
            <td><a href={`#/users/${s.id}`}>{s.display_name}</a><br /><small className="muted">انضم {fmtDate(s.joined_at)}</small></td>
            <td>{label('role', s.role)}</td>
            <td><Badge group="account_status" value={s.account_status} /></td>
            <td>{s.verified ? <Badge t="green">موثّق</Badge> : <Badge t="amber">غير موثّق</Badge>} <small className="muted" dir="ltr">{s.license_number ?? ''}</small></td>
            <td>{s.last_action_at ? ago(s.last_action_at) : '—'}</td>
            <td>{s.actions_30d}</td>
          </tr>
        ))}
      </tbody>
    </table>
  );
}

function FacilityReport({ facility }: { facility: string }) {
  const [days, setDays] = useState('30');
  const { data, error, loading } = useApi<{ result: Report }>(`/facilities/${facility}/report`, { days });
  const r = data?.result;
  const list = (o: Record<string, number>, group: string) =>
    Object.entries(o).map(([k, v]) => `${label(group, k)}: ${v}`).join(' · ') || '—';
  return (
    <div className="stack">
      <Segmented id="rd" value={days} onChange={setDays} items={[{ value: '7', text: '7 أيام' }, { value: '30', text: '30 يومًا' }, { value: '90', text: '90 يومًا' }]} />
      {error ? <ErrorBox text={error} /> : loading || !r ? <SkeletonRows rows={4} cols={2} /> : (
        <table className="table">
          <tbody>
            <tr><th><BarChart3 size={14} /> التبرعات المستلمة</th><td>{r.donations.received} ({r.donations.boxes_offered} علبة) — {list(r.donations.by_status, 'donation_status')}</td></tr>
            <tr><th>الطلبات الجديدة</th><td>{r.requests.received} — {list(r.requests.by_status, 'request_status')}</td></tr>
            <tr><th>طلبات مفتوحة الآن</th><td>{r.requests.open_now}</td></tr>
            <tr><th>تسليمات</th><td>{r.handovers.count} (متوسط {r.handovers.avg_hours_from_request} ساعة من الطلب)</td></tr>
            <tr><th>علب سُلّمت</th><td>{r.stock.boxes_handed_over}</td></tr>
            <tr><th>بدائل اعتمدها الصيدلي</th><td>{r.stock.substitutes_approved}</td></tr>
            <tr><th>حجوزات أُلغيت</th><td>{r.stock.reservations_released}</td></tr>
            <tr><th>المخزون الحالي</th><td>{r.inventory.free} متاح · {r.inventory.reserved} محجوز · {r.inventory.expiring} قريب الانتهاء</td></tr>
            <tr><th>موظفون مفعّلون</th><td>{r.staff_active}</td></tr>
          </tbody>
        </table>
      )}
    </div>
  );
}
