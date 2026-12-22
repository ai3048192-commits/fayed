import { useState } from 'react';
import { motion } from 'framer-motion';
import { Target, Plus, Check, X, Square, Pencil } from 'lucide-react';
import { useApi } from '../lib/hooks';
import { useAction } from '../lib/session';
import { fmtNum } from '../lib/format';
import { Badge, Button, Card, Empty, ErrorBox, Field, Modal, PageHeader, Segmented, SkeletonRows, rowAnim } from '../components/ui';

type Campaign = {
  id: string; title: string; description: string; keywords: string[]; target_boxes: number; governorate: string | null;
  facility_name: string | null; starts_on: string; ends_on: string; status: 'pending' | 'active' | 'ended' | 'rejected';
  rejection_reason: string | null; boxes_collected: number; boxes_pledged: number; donors: number;
};

const GOVERNORATES = [
  'القاهرة', 'الجيزة', 'الإسكندرية', 'القليوبية', 'الشرقية', 'الدقهلية', 'البحيرة', 'الغربية', 'المنوفية', 'دمياط',
  'كفر الشيخ', 'الفيوم', 'بني سويف', 'المنيا', 'أسيوط', 'سوهاج', 'قنا', 'الأقصر', 'أسوان', 'البحر الأحمر',
  'الوادي الجديد', 'مطروح', 'شمال سيناء', 'جنوب سيناء', 'السويس', 'الإسماعيلية', 'بورسعيد',
];

const today = () => new Date().toISOString().slice(0, 10);
const plusDays = (n: number) => new Date(Date.now() + n * 864e5).toISOString().slice(0, 10);
const dayFmt = (d: string) => new Intl.DateTimeFormat('ar-EG', { day: 'numeric', month: 'short', year: 'numeric' }).format(new Date(d + 'T12:00:00Z'));

type Draft = { id?: string; title: string; description: string; keywords: string; target_boxes: number; governorate: string; starts_on: string; ends_on: string };
const empty = (): Draft => ({ title: '', description: '', keywords: '', target_boxes: 100, governorate: '', starts_on: today(), ends_on: plusDays(30) });

export default function Campaigns() {
  const { data, error, loading, reload } = useApi<{ ready: boolean; data: Campaign[] | null }>('/campaigns');
  const [filter, setFilter] = useState('all');
  const [draft, setDraft] = useState<Draft | null>(null);
  const [reject, setReject] = useState<Campaign | null>(null);
  const [reason, setReason] = useState('');
  const { run, busy } = useAction();
  const rows = (data?.data ?? []).filter((c) => filter === 'all' || c.status === filter);
  const count = (s: string) => (data?.data ?? []).filter((c) => c.status === s).length;

  const save = async () => {
    if (!draft) return;
    const ok = await run('/campaigns/save', {
      ...draft, keywords: draft.keywords.split(/[,،\n]/).map((s) => s.trim()).filter(Boolean),
    });
    if (ok) { setDraft(null); reload(); }
  };
  const setStatus = async (c: Campaign, status: string, why?: string) => {
    if (await run(`/campaigns/${c.id}/status`, { status, reason: why ?? '' })) { setReject(null); setReason(''); reload(); }
  };

  return (
    <>
      <PageHeader title="حملات التبرع" icon={<Target size={22} />}
        subtitle="حملة ليها هدف وشريط تقدّم، زي «أدوية الضغط لشهر رمضان». حملات الجمعيات تحتاج موافقتك قبل ما تظهر في التطبيق."
        actions={<Button variant="primary" icon={<Plus size={16} />} onClick={() => setDraft(empty())}>حملة جديدة</Button>} />
      {error && <ErrorBox text={error} />}
      {data && !data.ready && <ErrorBox text="شغّل ملف supabase/migrations/20261207400000_engagement.sql في SQL Editor لتفعيل الحملات." />}
      <Card actions={
        <Segmented id="camp-f" value={filter} onChange={setFilter} items={[
          { value: 'all', text: 'الكل' }, { value: 'pending', text: 'بانتظار الموافقة', count: count('pending') },
          { value: 'active', text: 'شغّالة', count: count('active') }, { value: 'ended', text: 'انتهت' }, { value: 'rejected', text: 'مرفوضة' },
        ]} />
      }>
        {loading && !data ? <SkeletonRows rows={4} cols={4} /> : !rows.length ? <Empty text="لا توجد حملات" icon={<Target size={28} />} /> : (
          <div className="stack">
            {rows.map((c, i) => {
              const pct = Math.min(100, Math.round((c.boxes_collected / Math.max(1, c.target_boxes)) * 100));
              return (
                <motion.div key={c.id} className="card" style={{ padding: 16 }} {...rowAnim(i)}>
                  <div className="row-between" style={{ alignItems: 'flex-start', gap: 12 }}>
                    <div className="grow">
                      <div className="row-gap"><b style={{ fontSize: 16 }}>{c.title}</b><Badge group="campaign_status" value={c.status} /></div>
                      {c.description && <p className="muted" style={{ margin: '6px 0 0' }}>{c.description}</p>}
                      <small className="muted">
                        {dayFmt(c.starts_on)} ← {dayFmt(c.ends_on)} · {c.governorate ?? 'كل المحافظات'}{c.facility_name ? ` · ${c.facility_name}` : ''}
                        {c.keywords.length ? ` · ${c.keywords.join('، ')}` : ''}
                      </small>
                    </div>
                    <div className="row-gap">
                      <Button icon={<Pencil size={15} />} onClick={() => setDraft({
                        id: c.id, title: c.title, description: c.description, keywords: c.keywords.join('، '), target_boxes: c.target_boxes,
                        governorate: c.governorate ?? '', starts_on: c.starts_on, ends_on: c.ends_on,
                      })}>تعديل</Button>
                      {c.status === 'pending' && <>
                        <Button variant="primary" icon={<Check size={15} />} loading={busy} onClick={() => setStatus(c, 'active')}>موافقة</Button>
                        <Button icon={<X size={15} />} onClick={() => setReject(c)}>رفض</Button>
                      </>}
                      {c.status === 'active' && <Button icon={<Square size={15} />} loading={busy} onClick={() => setStatus(c, 'ended')}>إنهاء</Button>}
                    </div>
                  </div>
                  <div style={{ marginTop: 12 }}>
                    <div className="barlist-track" style={{ height: 10 }}>
                      <motion.i style={{ background: 'var(--brand)' }} initial={{ width: 0 }} animate={{ width: pct + '%' }} transition={{ duration: 0.9 }} />
                    </div>
                    <div className="row-between" style={{ marginTop: 6 }}>
                      <small><b>{fmtNum(c.boxes_collected)}</b> من {fmtNum(c.target_boxes)} علبة ({pct}%)</small>
                      <small className="muted">{fmtNum(c.boxes_pledged)} في الطريق · {fmtNum(c.donors)} متبرع</small>
                    </div>
                  </div>
                  {c.status === 'rejected' && c.rejection_reason && <ErrorBox text={'سبب الرفض: ' + c.rejection_reason} />}
                </motion.div>
              );
            })}
          </div>
        )}
      </Card>

      <Modal open={!!draft} onClose={() => setDraft(null)} title={draft?.id ? 'تعديل الحملة' : 'حملة جديدة'}>
        {draft && (
          <form className="stack" onSubmit={(e) => { e.preventDefault(); save(); }}>
            <Field label="اسم الحملة"><input required minLength={3} maxLength={120} value={draft.title} placeholder="أدوية الضغط لشهر رمضان"
              onChange={(e) => setDraft({ ...draft, title: e.target.value })} /></Field>
            <Field label="الوصف"><textarea rows={3} maxLength={1000} value={draft.description} onChange={(e) => setDraft({ ...draft, description: e.target.value })} /></Field>
            <Field label="الأدوية المطلوبة" hint="افصل بينها بفاصلة"><input value={draft.keywords} placeholder="كونكور، أملوديبين"
              onChange={(e) => setDraft({ ...draft, keywords: e.target.value })} /></Field>
            <div className="grid-2f">
              <Field label="الهدف (عدد العلب)"><input type="number" required min={1} max={100000} dir="ltr" value={draft.target_boxes}
                onChange={(e) => setDraft({ ...draft, target_boxes: Number(e.target.value) || 1 })} /></Field>
              <Field label="المحافظة">
                <select value={draft.governorate} onChange={(e) => setDraft({ ...draft, governorate: e.target.value })}>
                  <option value="">كل المحافظات</option>
                  {GOVERNORATES.map((g) => <option key={g} value={g}>{g}</option>)}
                </select>
              </Field>
              <Field label="تبدأ"><input type="date" required value={draft.starts_on} onChange={(e) => setDraft({ ...draft, starts_on: e.target.value })} /></Field>
              <Field label="تنتهي"><input type="date" required min={draft.starts_on} value={draft.ends_on} onChange={(e) => setDraft({ ...draft, ends_on: e.target.value })} /></Field>
            </div>
            <div className="row-between">
              <small className="muted">حملات المدير تُنشر فورًا.</small>
              <Button variant="primary" loading={busy}>حفظ</Button>
            </div>
          </form>
        )}
      </Modal>

      <Modal open={!!reject} onClose={() => setReject(null)} title="رفض الحملة">
        <form className="stack" onSubmit={(e) => { e.preventDefault(); if (reject) setStatus(reject, 'rejected', reason); }}>
          <Field label="السبب (يصل للجمعية)"><textarea rows={3} required minLength={3} maxLength={500} value={reason} onChange={(e) => setReason(e.target.value)} /></Field>
          <Button variant="primary" loading={busy}>رفض</Button>
        </form>
      </Modal>
    </>
  );
}
