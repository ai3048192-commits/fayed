import { useState } from 'react';
import { Link } from 'react-router-dom';
import { AnimatePresence, motion } from 'framer-motion';
import { History, ChevronDown } from 'lucide-react';
import { useApi, useFilters } from '../lib/hooks';
import { actionText, label, options } from '../lib/labels';
import { ago, fmtDate, shortId } from '../lib/format';
import type { Paged } from '../lib/api';
import { Avatar, Badge, Card, Empty, ErrorBox, ExportButton, PageHeader, Pager, SearchInput, Select, SkeletonRows } from '../components/ui';

type Log = {
  id: number; action: string; target_type: string; target_id: string; actor_id: string | null; actor_name: string | null;
  actor_role: string; reason: string | null; details: unknown; created_at: string;
};
const LINKS: Record<string, string> = { request: '/requests/', donation: '/donations/', user: '/users/', professional: '/users/' };

export default function Audit() {
  const f = useFilters(['target', 'action'] as const);
  const { data, error, loading } = useApi<Paged<Log>>('/audit', { ...f.values, page: f.page });
  const [open, setOpen] = useState<number | null>(null);

  // Group rows by day for a readable timeline.
  const groups: [string, Log[]][] = [];
  for (const r of data?.rows ?? []) {
    const day = new Intl.DateTimeFormat('ar-EG', { dateStyle: 'full', timeZone: 'Africa/Cairo' }).format(new Date(r.created_at));
    const g = groups.at(-1);
    if (g && g[0] === day) g[1].push(r); else groups.push([day, [r]]);
  }

  return (
    <>
      <PageHeader title="سجل العمليات" subtitle="كل تغيير في المنصة يُسجَّل تلقائيًا من قاعدة البيانات، ولا يمكن تعديله أو حذفه." icon={<History size={22} />} actions={<ExportButton name="audit" rows={data?.rows} columns={[
        ['رقم', (r) => r.id], ['التاريخ', (r) => fmtDate(r.created_at)], ['المنفّذ', (r) => r.actor_name], ['الدور', (r) => label('role', r.actor_role)],
        ['العملية', (r) => actionText(r.action)], ['الرمز', (r) => r.action], ['النوع', (r) => label('audit_target', r.target_type)],
        ['الهدف', (r) => r.target_id], ['السبب', (r) => r.reason]]} />} />
      <div className="toolbar">
        <Select value={f.values.target} onChange={(target) => f.set({ target })} options={options('audit_target')} all="كل الأنواع" />
        <SearchInput value={f.values.action} onChange={(action) => f.set({ action })} placeholder="العملية، مثل rejected" />
      </div>
      {error && <ErrorBox text={error} />}
      {loading ? <Card><SkeletonRows rows={10} /></Card> : !data?.rows.length ? <Card><Empty text="لا توجد عمليات" /></Card> : (
        groups.map(([day, rows], gi) => (
          <Card key={day} title={day} delay={gi * 0.05} pad={false}>
            <ol className="audit">
              {rows.map((r, i) => (
                <motion.li key={r.id} initial={{ opacity: 0, x: 16 }} animate={{ opacity: 1, x: 0 }} transition={{ delay: Math.min(i, 15) * 0.025 }}>
                  <button className="audit-row" onClick={() => setOpen(open === r.id ? null : r.id)}>
                    <Avatar name={r.actor_name ?? label('role', r.actor_role)} size={32} />
                    <div className="grow">
                      <b>{r.actor_name ?? '—'}</b> <small className="muted">{label('role', r.actor_role)}</small>
                      <div>{actionText(r.action)} {r.reason && <span className="muted">— {r.reason}</span>}</div>
                    </div>
                    <Badge group="audit_target" value={r.target_type} />
                    <time className="muted nowrap" title={fmtDate(r.created_at)}>{ago(r.created_at)}</time>
                    <motion.span animate={{ rotate: open === r.id ? 180 : 0 }}><ChevronDown size={16} /></motion.span>
                  </button>
                  <AnimatePresence>
                    {open === r.id && (
                      <motion.div className="audit-more" initial={{ height: 0, opacity: 0 }} animate={{ height: 'auto', opacity: 1 }} exit={{ height: 0, opacity: 0 }}>
                        <div>
                          <p>رقم: {r.id} · <span dir="ltr">{r.action}</span> · {fmtDate(r.created_at)} · الهدف: {LINKS[r.target_type] && r.target_id ? <Link to={LINKS[r.target_type] + r.target_id}>{shortId(r.target_id)}</Link> : shortId(r.target_id)}</p>
                          {r.details != null && <pre dir="ltr">{JSON.stringify(r.details, null, 2)}</pre>}
                        </div>
                      </motion.div>
                    )}
                  </AnimatePresence>
                </motion.li>
              ))}
            </ol>
          </Card>
        ))
      )}
      {data && <Pager page={data.page} pages={data.pages} total={data.total} onPage={(p) => f.set({ page: String(p) })} />}
    </>
  );
}
