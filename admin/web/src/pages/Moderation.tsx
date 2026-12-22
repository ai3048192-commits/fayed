import { useState } from 'react';
import { Link } from 'react-router-dom';
import { AnimatePresence, motion } from 'framer-motion';
import { Flag, MessageSquareText, Ban, Reply, Check, X, MailX, ShieldCheck } from 'lucide-react';
import { useApi, useFilters } from '../lib/hooks';
import { useAction } from '../lib/session';
import { label, options } from '../lib/labels';
import { ago, fmtDate, shortId } from '../lib/format';
import type { Paged } from '../lib/api';
import { Avatar, Badge, Button, Card, Empty, ErrorBox, Field, Modal, PageHeader, Pager, Segmented, Select, SkeletonRows, spring } from '../components/ui';

const LINKS: Record<string, string> = { request: '/requests/', donation: '/donations/', user: '/users/', professional: '/users/' };
const targetLink = (type: string, id: string) => (LINKS[type] ? LINKS[type] + id : null);

// ------------------------------------------------------------------ reports
type Report = {
  id: string; target_type: string; target_id: string; reason: string; details: string; status: string; resolution: string | null;
  created_at: string; reporter_id: string; reporter: { display_name: string } | null;
};

export function Reports() {
  const f = useFilters(['status', 'target'] as const);
  const { data, error, loading } = useApi<Paged<Report>>('/reports', { ...f.values, page: f.page });
  const [open, setOpen] = useState<Report | null>(null);
  return (
    <>
      <PageHeader title="البلاغات" subtitle="بلاغات المستخدمين عن الأدوية والمنشآت والطلبات." icon={<Flag size={22} />} />
      <div className="toolbar">
        <Segmented id="rp" value={f.values.status} onChange={(status) => f.set({ status })} items={[{ value: '', text: 'الكل' }, ...options('report_status')]} />
        <Select value={f.values.target} onChange={(target) => f.set({ target })} options={options('report_target')} all="كل الأنواع" />
      </div>
      {error && <ErrorBox text={error} />}
      {loading ? <Card><SkeletonRows /></Card> : !data?.rows.length ? <Card><Empty text="لا توجد بلاغات" icon={<Flag size={26} />} /></Card> : (
        <div className="cards-list">
          {data.rows.map((r, i) => {
            const link = targetLink(r.target_type, r.target_id);
            return (
              <motion.article key={r.id} className="msg-card" initial={{ opacity: 0, y: 16 }} animate={{ opacity: 1, y: 0 }} transition={{ ...spring, delay: Math.min(i, 10) * 0.04 }}>
                <div className="msg-head">
                  <Avatar name={r.reporter?.display_name} size={36} />
                  <div className="grow">
                    <b>{r.reason}</b>
                    <small className="muted"><Link to={'/users/' + r.reporter_id}>{r.reporter?.display_name ?? '—'}</Link> · {ago(r.created_at)}</small>
                  </div>
                  <Badge group="report_target" value={r.target_type} />
                  <Badge group="report_status" value={r.status} />
                </div>
                {r.details && <p className="msg-body">{r.details}</p>}
                {r.resolution && <p className="msg-reply"><ShieldCheck size={15} /> {r.resolution}</p>}
                <div className="msg-foot">
                  <span className="muted">الهدف: {link ? <Link to={link}>{shortId(r.target_id)}</Link> : shortId(r.target_id)}</span>
                  <Button onClick={() => setOpen(r)}>اتخاذ إجراء</Button>
                </div>
              </motion.article>
            );
          })}
        </div>
      )}
      {data && <Pager page={data.page} pages={data.pages} total={data.total} onPage={(p) => f.set({ page: String(p) })} />}
      <Modal open={!!open} onClose={() => setOpen(null)} title="تحديث البلاغ">{open && <ReportForm r={open} done={() => setOpen(null)} />}</Modal>
    </>
  );
}

function ReportForm({ r, done }: { r: Report; done: () => void }) {
  const { run, busy } = useAction();
  const [status, setStatus] = useState(r.status === 'open' ? 'investigating' : r.status);
  const [resolution, setResolution] = useState(r.resolution ?? '');
  return (
    <form className="stack" onSubmit={async (e) => { e.preventDefault(); if (await run('/reports/' + r.id, { status, resolution })) done(); }}>
      <Field label="الحالة"><Select value={status} onChange={setStatus} options={options('report_status')} /></Field>
      <Field label="الإجراء المتخذ"><textarea rows={3} maxLength={1000} value={resolution} onChange={(e) => setResolution(e.target.value)} /></Field>
      <Button variant="primary" loading={busy}>حفظ</Button>
    </form>
  );
}

// ----------------------------------------------------------------- feedback
type Fb = {
  id: string; kind: string; subject: string; message: string; status: string; admin_reply: string | null; replied_at: string | null;
  created_at: string; user: { id: string; display_name: string; role: string } | null;
};

export function Feedback() {
  const f = useFilters(['status', 'kind'] as const);
  const { data, error, loading } = useApi<Paged<Fb>>('/feedback', { ...f.values, page: f.page });
  const [open, setOpen] = useState<Fb | null>(null);
  return (
    <>
      <PageHeader title="الشكاوى والاقتراحات" subtitle="رسائل المستخدمين من داخل التطبيق — ردّك يصلهم كإشعار." icon={<MessageSquareText size={22} />} />
      <div className="toolbar">
        <Segmented id="fb" value={f.values.status} onChange={(status) => f.set({ status })} items={[{ value: '', text: 'الكل' }, ...options('feedback_status')]} />
        <Segmented id="fbk" value={f.values.kind} onChange={(kind) => f.set({ kind })} items={[{ value: '', text: 'الكل' }, ...options('feedback_kind')]} />
      </div>
      {error && <ErrorBox text={error} />}
      {loading ? <Card><SkeletonRows /></Card> : !data?.rows.length ? <Card><Empty text="لا توجد رسائل" icon={<MessageSquareText size={26} />} /></Card> : (
        <div className="cards-list">
          {data.rows.map((m, i) => (
            <motion.article key={m.id} className={'msg-card k-' + m.kind} initial={{ opacity: 0, y: 16 }} animate={{ opacity: 1, y: 0 }} transition={{ ...spring, delay: Math.min(i, 10) * 0.04 }}>
              <div className="msg-head">
                <Avatar name={m.user?.display_name} size={36} />
                <div className="grow">
                  <b>{m.subject}</b>
                  <small className="muted">{m.user ? <Link to={'/users/' + m.user.id}>{m.user.display_name}</Link> : '—'} · {label('role', m.user?.role)} · {ago(m.created_at)}</small>
                </div>
                <Badge group="feedback_kind" value={m.kind} />
                <Badge group="feedback_status" value={m.status} />
              </div>
              <p className="msg-body">{m.message}</p>
              {m.admin_reply && <p className="msg-reply"><Reply size={15} /> {m.admin_reply} <small className="muted">· {fmtDate(m.replied_at)}</small></p>}
              <div className="msg-foot"><span /><Button icon={<Reply size={15} />} onClick={() => setOpen(m)}>{m.admin_reply ? 'تعديل الرد' : 'رد'}</Button></div>
            </motion.article>
          ))}
        </div>
      )}
      {data && <Pager page={data.page} pages={data.pages} total={data.total} onPage={(p) => f.set({ page: String(p) })} />}
      <Modal open={!!open} onClose={() => setOpen(null)} title={open?.subject ?? ''}>{open && <FeedbackForm m={open} done={() => setOpen(null)} />}</Modal>
    </>
  );
}

function FeedbackForm({ m, done }: { m: Fb; done: () => void }) {
  const { run, busy } = useAction();
  const [status, setStatus] = useState(m.status === 'open' ? 'closed' : m.status);
  const [reply, setReply] = useState(m.admin_reply ?? '');
  return (
    <form className="stack" onSubmit={async (e) => { e.preventDefault(); if (await run('/feedback/' + m.id, { status, reply })) done(); }}>
      <p className="msg-body">{m.message}</p>
      <Field label="ردّك"><textarea rows={4} maxLength={2000} value={reply} onChange={(e) => setReply(e.target.value)} /></Field>
      <Field label="الحالة"><Select value={status} onChange={setStatus} options={options('feedback_status')} /></Field>
      <Button variant="primary" loading={busy}>إرسال</Button>
    </form>
  );
}

// --------------------------------------------------------------------- bans
type BanReq = {
  id: string; user_id: string; user_name: string; user_email: string | null; user_role: string; requester_id: string;
  requester_name: string; requester_role: string; ref_type: string | null; ref_id: string | null; reason: string; status: string;
  decision_note: string | null; created_at: string;
};
type Banned = { email: string; user_id: string | null; reason: string; created_at: string };

export function Bans() {
  const [status, setStatus] = useState('pending');
  const [tab, setTab] = useState('requests');
  const { data, error, loading } = useApi<{ requests: BanReq[]; banned: Banned[] }>('/bans', { status });
  const { run, busy } = useAction();
  const [decide, setDecide] = useState<{ b: BanReq; approve: boolean } | null>(null);
  const [unban, setUnban] = useState<Banned | null>(null);
  const [note, setNote] = useState('');

  return (
    <>
      <PageHeader title="الحظر" subtitle="طلبات الحظر من الأطباء والصيادلة، والبريد الإلكتروني المحظور من التسجيل." icon={<Ban size={22} />} />
      <div className="toolbar">
        <Segmented id="bt" value={tab} onChange={setTab} items={[
          { value: 'requests', text: 'طلبات الحظر', count: data?.requests.length }, { value: 'banned', text: 'البريد المحظور', count: data?.banned.length },
        ]} />
        {tab === 'requests' && <Select value={status} onChange={setStatus} options={options('ban_request_status')} all="الكل" />}
      </div>
      {error && <ErrorBox text={error} />}
      <AnimatePresence mode="wait">
        <motion.div key={tab} initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, y: -10 }} transition={{ duration: 0.2 }}>
          {loading ? <Card><SkeletonRows /></Card> : tab === 'requests' ? (
            !data?.requests.length ? <Card><Empty text="لا توجد طلبات حظر" icon={<ShieldCheck size={26} />} /></Card> : (
              <div className="cards-list">
                {data.requests.map((b, i) => (
                  <motion.article key={b.id} className="msg-card" initial={{ opacity: 0, y: 16 }} animate={{ opacity: 1, y: 0 }} transition={{ ...spring, delay: i * 0.04 }}>
                    <div className="msg-head">
                      <Avatar name={b.user_name} size={36} />
                      <div className="grow">
                        <b><Link to={'/users/' + b.user_id}>{b.user_name}</Link> <small className="muted" dir="ltr">{b.user_email}</small></b>
                        <small className="muted">طلبه {b.requester_name} ({label('role', b.requester_role)}) · {ago(b.created_at)}</small>
                      </div>
                      <Badge group="role" value={b.user_role} />
                      <Badge group="ban_request_status" value={b.status} />
                    </div>
                    <p className="msg-body">{b.reason}</p>
                    {b.decision_note && <p className="msg-reply">{b.decision_note}</p>}
                    {b.status === 'pending' && (
                      <div className="msg-foot">
                        <span className="muted">{b.ref_type ? `${label('audit_target', b.ref_type)} ${shortId(b.ref_id)}` : ''}</span>
                        <div className="row-gap">
                          <Button variant="danger" icon={<Check size={15} />} onClick={() => setDecide({ b, approve: true })}>موافقة وحظر</Button>
                          <Button icon={<X size={15} />} onClick={() => setDecide({ b, approve: false })}>رفض</Button>
                        </div>
                      </div>
                    )}
                  </motion.article>
                ))}
              </div>
            )
          ) : (
            !data?.banned.length ? <Card><Empty text="لا يوجد بريد محظور" icon={<MailX size={26} />} /></Card> : (
              <Card pad={false}>
                <div className="table-wrap"><table className="table">
                  <thead><tr><th>البريد</th><th>السبب</th><th>التاريخ</th><th /></tr></thead>
                  <tbody>{data.banned.map((x) => (
                    <tr key={x.email}>
                      <td dir="ltr" className="cell-main"><MailX size={16} /> {x.email}</td><td>{x.reason}</td><td className="muted">{fmtDate(x.created_at)}</td>
                      <td><Button variant="ghost" onClick={() => setUnban(x)}>رفع الحظر</Button></td>
                    </tr>
                  ))}</tbody>
                </table></div>
              </Card>
            )
          )}
        </motion.div>
      </AnimatePresence>

      <Modal open={!!decide} onClose={() => setDecide(null)} title={decide?.approve ? 'تأكيد الحظر' : 'رفض طلب الحظر'}>
        <form className="stack" onSubmit={async (e) => {
          e.preventDefault();
          if (decide && await run(`/bans/${decide.b.id}/decide`, { approve: decide.approve, note })) { setDecide(null); setNote(''); }
        }}>
          {decide?.approve && <div className="alert err"><Ban size={18} /> سيُوقف حساب {decide.b.user_name} ويُمنع بريده من التسجيل.</div>}
          <Field label="ملاحظة (اختياري)"><textarea rows={3} maxLength={500} value={note} onChange={(e) => setNote(e.target.value)} /></Field>
          <Button variant={decide?.approve ? 'danger' : 'primary'} loading={busy}>تأكيد</Button>
        </form>
      </Modal>
      <Modal open={!!unban} onClose={() => setUnban(null)} title="رفع الحظر">
        <form className="stack" onSubmit={async (e) => {
          e.preventDefault();
          if (unban && await run('/bans/unban', { email: unban.email, reason: note })) { setUnban(null); setNote(''); }
        }}>
          <p>رفع الحظر عن <b dir="ltr">{unban?.email}</b>؟</p>
          <Field label="السبب"><input required minLength={3} maxLength={500} value={note} onChange={(e) => setNote(e.target.value)} /></Field>
          <Button variant="primary" loading={busy}>رفع الحظر</Button>
        </form>
      </Modal>
    </>
  );
}
