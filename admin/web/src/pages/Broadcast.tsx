import { useEffect, useState } from 'react';
import { motion } from 'framer-motion';
import { Send, Users, Bell, MapPin } from 'lucide-react';
import { api } from '../lib/api';
import { useApi } from '../lib/hooks';
import { useAction } from '../lib/session';
import { label, options } from '../lib/labels';
import { ago, fmtDate } from '../lib/format';
import { Badge, Button, Card, Empty, ErrorBox, Field, Modal, PageHeader, Select, SkeletonRows } from '../components/ui';

type Row = {
  id: string; title: string; body: string; roles: string[] | null; governorate: string | null;
  recipients: number; created_by_name: string | null; created_at: string;
};

const GOVERNORATES = [
  'القاهرة', 'الجيزة', 'الإسكندرية', 'القليوبية', 'الشرقية', 'الدقهلية', 'البحيرة', 'الغربية', 'المنوفية', 'دمياط',
  'كفر الشيخ', 'الفيوم', 'بني سويف', 'المنيا', 'أسيوط', 'سوهاج', 'قنا', 'الأقصر', 'أسوان', 'البحر الأحمر',
  'الوادي الجديد', 'مطروح', 'شمال سيناء', 'جنوب سيناء', 'السويس', 'الإسماعيلية', 'بورسعيد',
].map((g) => ({ value: g, text: g }));

export default function Broadcast() {
  const { data, error, loading, reload } = useApi<{ ready: boolean; rows: Row[] }>('/broadcasts');
  const [title, setTitle] = useState('');
  const [body, setBody] = useState('');
  const [roles, setRoles] = useState<string[]>([]);
  const [gov, setGov] = useState('');
  const [count, setCount] = useState<number | null>(null);
  const [confirm, setConfirm] = useState(false);
  const { run, busy } = useAction();

  // Live recipient count for the chosen audience.
  useEffect(() => {
    let stop = false;
    setCount(null);
    const t = setTimeout(async () => {
      try {
        const r = await api.post<{ result: number }>('/broadcasts/count', { roles, governorate: gov });
        if (!stop) setCount(r.result);
      } catch { /* shown on send */ }
    }, 250);
    return () => { stop = true; clearTimeout(t); };
  }, [roles, gov]);

  const toggleRole = (r: string) => setRoles((rs) => (rs.includes(r) ? rs.filter((x) => x !== r) : [...rs, r]));
  const audience = (rs: string[] | null, g: string | null) =>
    `${rs?.length ? rs.map((r) => label('role', r)).join('، ') : 'كل المستخدمين'}${g ? ' · ' + g : ''}`;

  const send = async () => {
    if (await run('/broadcasts/send', { title, body, roles, governorate: gov })) {
      setTitle(''); setBody(''); setConfirm(false); reload();
    }
  };

  return (
    <>
      <PageHeader title="إرسال إشعار" subtitle="أرسل إشعارًا لكل مستخدمي التطبيق أو لفئة منهم. يظهر داخل التطبيق فورًا، ويصل كإشعار على الهاتف حتى والتطبيق مغلق (بعد تفعيل دالة send-push)." icon={<Send size={22} />} />
      {error && <ErrorBox text={error} />}
      {data && !data.ready && <ErrorBox text="جدول الإشعارات الجماعية غير موجود بعد. شغّل ملف supabase/migrations/20261207300000_broadcasts.sql في SQL Editor." />}
      <div className="split" style={{ gridTemplateColumns: 'minmax(0, 1.2fr) minmax(0, 1fr)' }}>
        <Card title="إشعار جديد" icon={<Bell size={18} />}>
          <form className="stack" onSubmit={(e) => { e.preventDefault(); setConfirm(true); }}>
            <Field label="العنوان" hint={`${title.length}/120`}>
              <input required minLength={2} maxLength={120} value={title} onChange={(e) => setTitle(e.target.value)} placeholder="مثال: حملة تبرعات جديدة" />
            </Field>
            <Field label="نص الإشعار" hint={`${body.length}/500`}>
              <textarea rows={4} maxLength={500} value={body} onChange={(e) => setBody(e.target.value)} placeholder="اكتب الرسالة التي ستظهر للمستخدمين" />
            </Field>
            <Field label="الفئة" hint="بدون اختيار = كل المستخدمين المفعّلين">
              <div className="row-wrap" style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                {options('role').map((o) => (
                  <Button key={o.value} type="button" variant={roles.includes(o.value) ? 'primary' : 'soft'} onClick={() => toggleRole(o.value)}>{o.text}</Button>
                ))}
              </div>
            </Field>
            <Field label="المحافظة">
              <Select value={gov} onChange={setGov} options={GOVERNORATES} all="كل المحافظات" />
            </Field>
            <div className="row-between">
              <span className="muted"><Users size={15} style={{ verticalAlign: 'middle' }} /> سيصل إلى: <b>{count === null ? '…' : count}</b> مستخدم</span>
              <Button variant="primary" icon={<Send size={16} />} disabled={!count || title.trim().length < 2 || data?.ready === false}>إرسال</Button>
            </div>
          </form>
        </Card>

        <Card title="معاينة على الهاتف">
          <motion.div layout className="stack-sm" style={{ padding: 14, borderRadius: 16, background: 'var(--bg-2, rgba(0,0,0,.04))' }}>
            <div style={{ display: 'flex', gap: 10, alignItems: 'flex-start' }}>
              <Bell size={20} />
              <div className="grow">
                <b>{title || 'عنوان الإشعار'}</b>
                <div className="muted" style={{ whiteSpace: 'pre-wrap' }}>{body || 'نص الإشعار يظهر هنا'}</div>
              </div>
              <small className="muted">الآن</small>
            </div>
          </motion.div>
          <p className="muted" style={{ marginTop: 12 }}><MapPin size={14} style={{ verticalAlign: 'middle' }} /> {audience(roles, gov || null)}</p>
          <p className="muted">حد الإرسال: إشعار كل 30 ثانية، و20 إشعارًا في اليوم.</p>
        </Card>
      </div>

      <Card title="الإشعارات المرسلة" pad={false}>
        {loading ? <SkeletonRows rows={5} /> : !data?.rows.length ? <Empty text="لم يُرسل أي إشعار جماعي بعد" /> : (
          <div className="table-wrap">
            <table className="table">
              <thead><tr><th>الإشعار</th><th>الفئة</th><th>المستلمون</th><th>المرسِل</th><th>الوقت</th></tr></thead>
              <tbody>
                {data.rows.map((r) => (
                  <tr key={r.id}>
                    <td><b>{r.title}</b>{r.body && <div className="muted">{r.body}</div>}</td>
                    <td>{r.roles?.length ? r.roles.map((x) => <Badge key={x} group="role" value={x} />) : 'الكل'}{r.governorate && <div className="muted">{r.governorate}</div>}</td>
                    <td>{r.recipients}</td>
                    <td>{r.created_by_name ?? '—'}</td>
                    <td title={fmtDate(r.created_at)} className="nowrap">{ago(r.created_at)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </Card>

      <Modal open={confirm} onClose={() => setConfirm(false)} title="تأكيد الإرسال">
        <div className="stack">
          <p>سيُرسل الإشعار «<b>{title}</b>» إلى <b>{count ?? 0}</b> مستخدم ({audience(roles, gov || null)}). لا يمكن التراجع بعد الإرسال.</p>
          <div className="row-between">
            <Button onClick={() => setConfirm(false)}>إلغاء</Button>
            <Button variant="primary" loading={busy} icon={<Send size={16} />} onClick={send}>إرسال الآن</Button>
          </div>
        </div>
      </Modal>
    </>
  );
}
