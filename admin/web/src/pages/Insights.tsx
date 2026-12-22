import { useMemo, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { Bar, BarChart, CartesianGrid, Legend, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts';
import { BarChart3, Download, FileText, Flame, Hourglass, Printer, BellRing } from 'lucide-react';
import { useApi } from '../lib/hooks';
import { useAction } from '../lib/session';
import { expiry, fmtNum } from '../lib/format';
import { downloadXlsx } from '../lib/xlsx';
import { useChartColors } from '../components/charts';
import { Badge, Button, Card, Empty, ErrorBox, Field, PageHeader, Segmented, SkeletonRows } from '../components/ui';

type Totals = {
  donations: number; boxes_accepted: number; donations_rejected: number; requests: number;
  requests_fulfilled: number; beneficiaries: number; donors: number;
};
type Month = { month: string; donations: number; boxes_accepted: number; requests: number; requests_fulfilled: number };
type Gov = { governorate: string; donations: number; boxes_accepted: number; requests: number; requests_fulfilled: number };
type Report = { from: string; to: string; totals: Totals; monthly: Month[]; by_governorate: Gov[]; top_medicines: { medicine: string; donated: number; requested: number }[] };
type Heat = { governorate: string; medicine: string; requests: number; waiting: number; available: number };
type Expiring = {
  donation_id: string; medicine_name: string; strength: string | null; quantity: number; expiry_year: number; expiry_month: number;
  months_left: number; status: string; facility_name: string; governorate: string; open_requests: number;
};
type Res<T> = { ready: boolean; data: T | null };

const MIGRATION = 'شغّل ملف supabase/migrations/20261207400000_engagement.sql في SQL Editor لتفعيل هذه الصفحة.';
const monthName = (ym: string) => new Intl.DateTimeFormat('ar-EG', { month: 'short', year: 'numeric' }).format(new Date(ym + '-15'));
const iso = (d: Date) => d.toISOString().slice(0, 10);

export default function Insights() {
  const [sp, setSp] = useSearchParams();
  const tab = ['report', 'heatmap', 'expiring'].includes(sp.get('tab') ?? '') ? sp.get('tab')! : 'report';
  return (
    <>
      <PageHeader title="التقارير والتحليلات" icon={<BarChart3 size={22} />}
        subtitle="تقارير للجهات الرسمية والممولين (Excel و PDF)، وأكثر الأدوية طلبًا في كل محافظة، والأدوية اللي قرّبت صلاحيتها في المخازن." />
      <div className="no-print" style={{ marginBottom: 16 }}>
        <Segmented id="rep-tab" value={tab} onChange={(t) => setSp({ tab: t }, { replace: true })}
          items={[{ value: 'report', text: 'التقرير الدوري' }, { value: 'heatmap', text: 'خريطة الطلب' }, { value: 'expiring', text: 'قرّبت صلاحيتها' }]} />
      </div>
      {tab === 'report' && <PeriodReport />}
      {tab === 'heatmap' && <Heatmap />}
      {tab === 'expiring' && <ExpiringStock />}
    </>
  );
}

// ------------------------------------------------------------- period report
function PeriodReport() {
  const now = new Date();
  const [from, setFrom] = useState(iso(new Date(now.getFullYear(), now.getMonth() - 11, 1)));
  const [to, setTo] = useState(iso(now));
  const { data, error, loading } = useApi<Res<Report>>('/insights/report', { from, to }, { live: false });
  const c = useChartColors();
  const r = data?.data;

  const exportXlsx = () => {
    if (!r) return;
    const t = r.totals;
    downloadXlsx(`fayed-report-${r.from}-${r.to}`, [
      { name: 'الملخص', rows: [
        ['البند', 'القيمة'],
        ['الفترة من', r.from], ['الفترة إلى', r.to],
        ['عدد التبرعات', t.donations], ['العلب المقبولة', t.boxes_accepted], ['تبرعات مرفوضة', t.donations_rejected],
        ['عدد المتبرعين', t.donors], ['طلبات الأدوية', t.requests], ['طلبات تم تسليمها', t.requests_fulfilled],
        ['مستفيدون استلموا أدوية', t.beneficiaries],
      ] },
      { name: 'شهريًا', rows: [
        ['الشهر', 'التبرعات', 'العلب المقبولة', 'الطلبات', 'تم التسليم'],
        ...r.monthly.map((m) => [m.month, m.donations, m.boxes_accepted, m.requests, m.requests_fulfilled]),
      ] },
      { name: 'حسب المحافظة', rows: [
        ['المحافظة', 'التبرعات', 'العلب المقبولة', 'الطلبات', 'تم التسليم'],
        ...r.by_governorate.map((g) => [g.governorate, g.donations, g.boxes_accepted, g.requests, g.requests_fulfilled]),
      ] },
      { name: 'أكثر الأدوية', rows: [
        ['الدواء', 'علب متبرع بها', 'مرات الطلب'],
        ...r.top_medicines.map((m) => [m.medicine, m.donated, m.requested]),
      ] },
    ]);
  };

  return (
    <div className="stack report-print">
      <Card className="no-print" title="الفترة" icon={<FileText size={17} />} actions={
        <div className="row-gap">
          <Button icon={<Download size={16} />} disabled={!r} onClick={exportXlsx}>تنزيل Excel</Button>
          <Button icon={<Printer size={16} />} disabled={!r} onClick={() => window.print()} title="اختر «حفظ كـ PDF» من نافذة الطباعة">PDF / طباعة</Button>
        </div>
      }>
        <div className="grid-2f">
          <Field label="من"><input type="date" value={from} max={to} onChange={(e) => e.target.value && setFrom(e.target.value)} /></Field>
          <Field label="إلى"><input type="date" value={to} min={from} onChange={(e) => e.target.value && setTo(e.target.value)} /></Field>
        </div>
      </Card>
      {error && <ErrorBox text={error} />}
      {data && !data.ready && <ErrorBox text={MIGRATION} />}
      {loading && !r && <SkeletonRows rows={6} cols={4} />}
      {r && (
        <>
          <div className="print-only print-title">
            <h1>تقرير منصة حياة لغيرك للتبرع بالأدوية</h1>
            <p>الفترة من {r.from} إلى {r.to} — صدر في {new Intl.DateTimeFormat('ar-EG', { dateStyle: 'long' }).format(new Date())}</p>
          </div>
          <div className="kpis">
            {([
              ['التبرعات', r.totals.donations, c.s1], ['العلب المقبولة', r.totals.boxes_accepted, c.s2],
              ['طلبات الأدوية', r.totals.requests, c.s3], ['مستفيدون استلموا', r.totals.beneficiaries, c.brand],
            ] as const).map(([t, v, col]) => (
              <div key={t} className="kpi" style={{ ['--kpi' as string]: col }}>
                <div className="kpi-value">{fmtNum(v)}</div>
                <div className="kpi-title">{t}</div>
              </div>
            ))}
          </div>
          <Card title="شهريًا" icon={<BarChart3 size={17} />}>
            <div style={{ height: 280 }} dir="ltr">
              <ResponsiveContainer>
                <BarChart data={r.monthly.map((m) => ({ ...m, name: monthName(m.month) }))}>
                  <CartesianGrid strokeDasharray="3 3" stroke={c.grid} vertical={false} />
                  <XAxis dataKey="name" tick={{ fill: c.text, fontSize: 12 }} reversed />
                  <YAxis orientation="right" allowDecimals={false} tick={{ fill: c.text, fontSize: 12 }} />
                  <Tooltip contentStyle={{ background: c.surface, borderRadius: 12, border: '1px solid ' + c.grid }} />
                  <Legend />
                  <Bar dataKey="donations" name="التبرعات" fill={c.s1} radius={[6, 6, 0, 0]} />
                  <Bar dataKey="requests" name="الطلبات" fill={c.s2} radius={[6, 6, 0, 0]} />
                  <Bar dataKey="requests_fulfilled" name="تم التسليم" fill={c.s3} radius={[6, 6, 0, 0]} />
                </BarChart>
              </ResponsiveContainer>
            </div>
            <Table head={['الشهر', 'التبرعات', 'العلب المقبولة', 'الطلبات', 'تم التسليم']}
              rows={r.monthly.map((m) => [monthName(m.month), m.donations, m.boxes_accepted, m.requests, m.requests_fulfilled])} />
          </Card>
          <Card title="حسب المحافظة">
            {r.by_governorate.length ? (
              <Table head={['المحافظة', 'التبرعات', 'العلب المقبولة', 'الطلبات', 'تم التسليم']}
                rows={r.by_governorate.map((g) => [g.governorate, g.donations, g.boxes_accepted, g.requests, g.requests_fulfilled])} />
            ) : <Empty text="لا توجد بيانات في هذه الفترة" />}
          </Card>
          <Card title="أكثر الأدوية تبرعًا وطلبًا">
            {r.top_medicines.length ? (
              <Table head={['الدواء', 'علب متبرع بها', 'مرات الطلب']} rows={r.top_medicines.map((m) => [m.medicine, m.donated, m.requested])} />
            ) : <Empty text="لا توجد بيانات في هذه الفترة" />}
          </Card>
        </>
      )}
    </div>
  );
}

function Table({ head, rows }: { head: string[]; rows: (string | number)[][] }) {
  return (
    <div className="table-wrap">
      <table className="table">
        <thead><tr>{head.map((h) => <th key={h}>{h}</th>)}</tr></thead>
        <tbody>
          {rows.map((r, i) => (
            <tr key={i}>{r.map((v, j) => <td key={j}>{typeof v === 'number' ? fmtNum(v) : v}</td>)}</tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

// ------------------------------------------------------------------ heatmap
function Heatmap() {
  const [days, setDays] = useState('90');
  const { data, error, loading } = useApi<Res<Heat[]>>('/insights/heatmap', { days, top: 12 }, { live: false });
  const rows = data?.data ?? [];
  const { govs, meds, cell, max } = useMemo(() => {
    const m = new Map<string, Heat>();
    const medTotals = new Map<string, number>();
    const govTotals = new Map<string, number>();
    for (const h of rows) {
      m.set(h.governorate + '|' + h.medicine, h);
      const d = h.requests + h.waiting;
      medTotals.set(h.medicine, (medTotals.get(h.medicine) ?? 0) + d);
      govTotals.set(h.governorate, (govTotals.get(h.governorate) ?? 0) + d);
    }
    const sort = (x: Map<string, number>) => [...x.entries()].sort((a, b) => b[1] - a[1]).map(([k]) => k);
    return {
      govs: sort(govTotals), meds: sort(medTotals),
      cell: (g: string, med: string) => m.get(g + '|' + med),
      max: Math.max(1, ...rows.map((h) => h.requests + h.waiting)),
    };
  }, [rows]);

  const exportXlsx = () => downloadXlsx(`fayed-demand-${days}d`, [{
    name: 'الطلب حسب المحافظة',
    rows: [['المحافظة', 'الدواء', 'طلبات', 'في قائمة الانتظار', 'متاح الآن'], ...rows.map((h) => [h.governorate, h.medicine, h.requests, h.waiting, h.available])],
  }]);

  return (
    <Card title="أكثر الأدوية طلبًا في كل محافظة" icon={<Flame size={17} />} actions={
      <div className="row-gap">
        <Segmented id="hm-days" value={days} onChange={setDays}
          items={[{ value: '30', text: '30 يوم' }, { value: '90', text: '3 شهور' }, { value: '365', text: 'سنة' }]} />
        <Button icon={<Download size={16} />} disabled={!rows.length} onClick={exportXlsx}>Excel</Button>
      </div>
    }>
      {error && <ErrorBox text={error} />}
      {data && !data.ready && <ErrorBox text={MIGRATION} />}
      {loading && !data ? <SkeletonRows rows={6} cols={6} /> : !rows.length ? <Empty text="لا توجد طلبات في هذه الفترة" /> : (
        <>
          <p className="muted" style={{ marginBottom: 12 }}>
            كل خانة = طلبات الدواء + المنتظرين له في القائمة. كلما كان اللون أغمق كان الطلب أكبر. الرقم الصغير = المتاح الآن في المحافظة.
          </p>
          <div className="table-wrap">
            <table className="table heatmap">
              <thead><tr><th>الدواء</th>{govs.map((g) => <th key={g}>{g}</th>)}</tr></thead>
              <tbody>
                {meds.map((med) => (
                  <tr key={med}>
                    <th>{med}</th>
                    {govs.map((g) => {
                      const h = cell(g, med);
                      const d = h ? h.requests + h.waiting : 0;
                      const a = d / max;
                      return (
                        <td key={g} title={h ? `${g} · ${med}\nطلبات: ${h.requests} · منتظرين: ${h.waiting} · متاح: ${h.available}` : ''}
                          style={{ background: d ? `color-mix(in srgb, #d9480f ${Math.round(12 + a * 78)}%, transparent)` : undefined,
                            color: a > 0.55 ? '#fff' : undefined, textAlign: 'center', fontWeight: 700 }}>
                          {d || ''}
                          {h && h.available > 0 && <small style={{ display: 'block', fontWeight: 500, opacity: 0.8 }}>متاح {h.available}</small>}
                        </td>
                      );
                    })}
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </>
      )}
    </Card>
  );
}

// ----------------------------------------------------------- expiring stock
function ExpiringStock() {
  const [months, setMonths] = useState('3');
  const { data, error, loading } = useApi<Res<Expiring[]>>('/insights/expiring', { months });
  const { run, busy } = useAction();
  const rows = data?.data ?? [];
  return (
    <Card title="أدوية في المخازن قرّبت صلاحيتها ومتسلمتش" icon={<Hourglass size={17} />} actions={
      <div className="row-gap">
        <Segmented id="ex-m" value={months} onChange={setMonths}
          items={[{ value: '1', text: 'شهر' }, { value: '3', text: '3 شهور' }, { value: '6', text: '6 شهور' }]} />
        <Button icon={<BellRing size={16} />} loading={busy} onClick={() => run('/insights/expiry-jobs')}
          title="ينبّه صيدليات هذه الأدوية، ويرسل تذكيرات الصلاحية المستحقة للمتبرعين">تنبيه الصيدليات الآن</Button>
        <Button icon={<Download size={16} />} disabled={!rows.length} onClick={() => downloadXlsx(`fayed-expiring-${months}m`, [{
          name: 'قرّبت صلاحيتها',
          rows: [['الدواء', 'الكمية', 'الصلاحية', 'شهور متبقية', 'المنشأة', 'المحافظة', 'طلبات مفتوحة مشابهة'],
            ...rows.map((x) => [[x.medicine_name, x.strength].filter(Boolean).join(' '), x.quantity, expiry(x.expiry_month, x.expiry_year), x.months_left, x.facility_name, x.governorate, x.open_requests])],
        }])}>Excel</Button>
      </div>
    }>
      {error && <ErrorBox text={error} />}
      {data && !data.ready && <ErrorBox text={MIGRATION} />}
      {loading && !data ? <SkeletonRows rows={5} cols={6} /> : !rows.length ? <Empty text="لا توجد أدوية قريبة من انتهاء الصلاحية 👍" /> : (
        <div className="table-wrap">
          <table className="table">
            <thead><tr><th>الدواء</th><th>الكمية</th><th>الصلاحية</th><th>المتبقي</th><th>المنشأة</th><th>طلبات مفتوحة مشابهة</th></tr></thead>
            <tbody>
              {rows.map((x) => (
                <tr key={x.donation_id}>
                  <td><b>{x.medicine_name}</b> {x.strength && <small className="muted">{x.strength}</small>}</td>
                  <td>{fmtNum(x.quantity)}</td>
                  <td dir="ltr" style={{ textAlign: 'right' }}>{expiry(x.expiry_month, x.expiry_year)}</td>
                  <td><Badge t={x.months_left <= 1 ? 'red' : x.months_left <= 2 ? 'amber' : 'blue'}>
                    {x.months_left <= 0 ? 'الشهر ده' : `${x.months_left} شهر`}</Badge></td>
                  <td>{x.facility_name} <small className="muted">· {x.governorate}</small></td>
                  <td>{x.open_requests ? <b style={{ color: 'var(--green)' }}>{x.open_requests}</b> : '—'}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </Card>
  );
}
