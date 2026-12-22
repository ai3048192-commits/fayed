import { useState, type ComponentType } from 'react';
import { Link } from 'react-router-dom';
import { AnimatePresence, motion } from 'framer-motion';
import { Area, AreaChart, CartesianGrid, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts';
import {
  ClipboardList, HeartHandshake, Users, Pill, TrendingUp, TrendingDown, AlertTriangle, UserCheck, Building2,
  Flag, MessageSquareText, Ban, UserX, RefreshCw, Activity, MapPin, ArrowLeft, Sparkles, Package,
} from 'lucide-react';
import { useApi } from '../lib/hooks';
import { useSession } from '../lib/session';
import { actionText, label } from '../lib/labels';
import { ago, fmtDay, fmtNum } from '../lib/format';
import { Avatar, Badge, Card, CountUp, Empty, ErrorBox, Segmented, Skeleton, spring } from '../components/ui';
import { BarList, Gauge, Sparkline, useChartColors } from '../components/charts';

type Overview = {
  days: number; generated_at: string;
  stats: Record<string, number>;
  trend: Record<'requests' | 'donations' | 'users' | 'fulfilled', { current: number; previous: number; change: number | null }>;
  series: { date: string; requests: number; donations: number; users: number; fulfilled: number }[];
  request_status: Record<string, number>; donation_status: Record<string, number>;
  roles: Record<string, number>; governorates: Record<string, number>;
  units_collected: number; units_available: number; fulfillment_rate: number | null;
  risk: { id: string; medicine_name: string; status: string; risk_flags: string[]; governorate: string; created_at: string }[];
  pending_accounts: { id: string; display_name: string; role: string; governorate: string | null; created_at: string }[];
  pending_facilities: { id: string; name: string; type: string; governorate: string; created_at: string }[];
  activity: { id: number; action: string; target_type: string; target_id: string; actor_name: string | null; actor_role: string; reason: string | null; created_at: string }[];
};

const SERIES = [
  { key: 'requests', text: 'طلبات جديدة', color: 's1' },
  { key: 'donations', text: 'تبرعات جديدة', color: 's2' },
  { key: 'users', text: 'تسجيلات جديدة', color: 's3' },
] as const;

function greeting() {
  const h = Number(new Intl.DateTimeFormat('en', { hour: 'numeric', hour12: false, timeZone: 'Africa/Cairo' }).format(new Date()));
  return h < 12 ? 'صباح الخير' : h < 18 ? 'مساء الخير' : 'مساء النور';
}

export default function Overview() {
  const { session } = useSession();
  const [days, setDays] = useState('30');
  const { data, error, loading, refreshing, reload } = useApi<Overview>('/overview', { days });
  const c = useChartColors();
  const [hidden, setHidden] = useState<Record<string, boolean>>({});

  const spark = (k: 'requests' | 'donations' | 'users') => data?.series.slice(-14).map((d) => d[k]) ?? [];
  const today = new Intl.DateTimeFormat('ar-EG', { weekday: 'long', day: 'numeric', month: 'long', timeZone: 'Africa/Cairo' }).format(new Date());

  return (
    <div className="overview">
      <motion.section className="hero" initial={{ opacity: 0, y: -10 }} animate={{ opacity: 1, y: 0 }} transition={spring}>
        <div className="hero-glow" />
        <div className="hero-text">
          <span className="hero-date">{today}</span>
          <h1>{greeting()}، {session?.user.name?.split(' ')[0] || 'أيها المدير'} <motion.span className="wave" animate={{ rotate: [0, 16, -8, 14, 0] }} transition={{ duration: 1.6, delay: 0.5 }}>👋</motion.span></h1>
          <p>
            {data ? <>لديك <b>{fmtNum((data.stats.pending_accounts ?? 0) + (data.stats.pending_facilities ?? 0) + (data.stats.donations_pending ?? 0) + (data.stats.risk_requests ?? 0))}</b> عنصرًا يحتاج إلى مراجعتك اليوم.</> : 'جارٍ تحميل ملخص اليوم…'}
          </p>
        </div>
        <div className="hero-actions">
          <Segmented id="days" value={days} onChange={setDays} items={[{ value: '7', text: '7 أيام' }, { value: '30', text: '30 يومًا' }, { value: '90', text: '90 يومًا' }]} />
          <button className="icon-btn glass" onClick={reload} aria-label="تحديث"><RefreshCw size={17} className={refreshing ? 'spin' : ''} /></button>
        </div>
      </motion.section>

      {error && <ErrorBox text={error} />}

      <div className="kpis">
        <Kpi i={0} icon={ClipboardList} title="طلبات مفتوحة" value={data?.stats.open_requests} to="/requests?open=1"
          sub={data && `${fmtNum(data.trend.requests.current)} طلب جديد`} change={data?.trend.requests.change} spark={spark('requests')} color={c.s1} />
        <Kpi i={1} icon={HeartHandshake} title="تبرعات تنتظر المراجعة" value={data?.stats.donations_pending} to="/donations?pending=1"
          sub={data && `${fmtNum(data.trend.donations.current)} تبرع جديد`} change={data?.trend.donations.change} spark={spark('donations')} color={c.s2} />
        <Kpi i={2} icon={Users} title="إجمالي المستخدمين" value={data?.stats.users} to="/users"
          sub={data && `+${fmtNum(data.trend.users.current)} في الفترة`} change={data?.trend.users.change} spark={spark('users')} color={c.s3} />
        <Kpi i={3} icon={Pill} title="أدوية متاحة الآن" value={data?.stats.catalog_items} to="/catalog"
          sub={data && `${fmtNum(data.units_available)} عبوة جاهزة`} color={c.brand} />
      </div>

      <AlertStrip stats={data?.stats} />

      <div className="grid-main">
        <Card className="chart-card" title="النشاط اليومي" icon={<Activity size={18} />} delay={0.1}
          actions={
            <div className="legend">
              {SERIES.map((s) => (
                <button key={s.key} className={'legend-item' + (hidden[s.key] ? ' off' : '')} onClick={() => setHidden((h) => ({ ...h, [s.key]: !h[s.key] }))}>
                  <i style={{ background: c[s.color] }} />{s.text}
                </button>
              ))}
            </div>
          }>
          <div className="chart-box">
            {loading ? <Skeleton h={280} r={14} /> : (
              <ResponsiveContainer width="100%" height={290}>
                <AreaChart data={data?.series} margin={{ top: 10, right: 6, left: 6, bottom: 0 }}>
                  <defs>
                    {SERIES.map((s) => (
                      <linearGradient key={s.key} id={'g-' + s.key} x1="0" y1="0" x2="0" y2="1">
                        <stop offset="0%" stopColor={c[s.color]} stopOpacity={0.25} />
                        <stop offset="100%" stopColor={c[s.color]} stopOpacity={0} />
                      </linearGradient>
                    ))}
                  </defs>
                  <CartesianGrid vertical={false} stroke={c.grid} strokeDasharray="3 4" />
                  <XAxis dataKey="date" tickFormatter={fmtDay} tick={{ fill: c.text, fontSize: 11 }} axisLine={false} tickLine={false}
                    reversed minTickGap={28} />
                  <YAxis orientation="right" allowDecimals={false} tick={{ fill: c.text, fontSize: 11 }} axisLine={false} tickLine={false} width={34} />
                  <Tooltip content={<ChartTip />} cursor={{ stroke: c.text, strokeDasharray: '4 4', strokeOpacity: 0.5 }} />
                  {SERIES.map((s) => !hidden[s.key] && (
                    <Area key={s.key} type="monotone" dataKey={s.key} name={s.text} stroke={c[s.color]} strokeWidth={2}
                      fill={`url(#g-${s.key})`} dot={false} activeDot={{ r: 5, strokeWidth: 2, stroke: c.surface }}
                      animationDuration={1100} animationEasing="ease-out" />
                  ))}
                </AreaChart>
              </ResponsiveContainer>
            )}
          </div>
        </Card>

        <Card title="معدل نجاح الطلبات" icon={<Sparkles size={18} />} delay={0.15} className="gauge-card">
          <div className="gauge-wrap">
            {loading ? <Skeleton h={150} w={150} r={999} /> : <Gauge value={data!.fulfillment_rate} color={c.brand} />}
            <p className="muted center">نسبة الطلبات التي صُرفت من إجمالي الطلبات المغلقة (صُرفت أو رُفضت).</p>
          </div>
          <div className="mini-stats">
            <div><Package size={18} /><span>عبوات تم جمعها</span><b>{data ? <CountUp value={data.units_collected} /> : '—'}</b></div>
            <div><Pill size={18} /><span>عبوات متاحة</span><b>{data ? <CountUp value={data.units_available} /> : '—'}</b></div>
            <div><ClipboardList size={18} /><span>صُرفت في الفترة</span><b>{data ? <CountUp value={data.trend.fulfilled.current} /> : '—'}</b></div>
          </div>
        </Card>
      </div>

      <div className="grid-3">
        <Card title="حالات الطلبات" icon={<ClipboardList size={18} />} delay={0.2}>
          {loading ? <Bars /> : <BarList color={c.s1} items={Object.entries(data!.request_status).map(([k, v]) => ({ key: k, text: label('request_status', k), value: v }))} />}
          {data && !Object.keys(data.request_status).length && <Empty text="لا توجد طلبات بعد" />}
        </Card>
        <Card title="حالات التبرعات" icon={<HeartHandshake size={18} />} delay={0.25}>
          {loading ? <Bars /> : <BarList color={c.s2} items={Object.entries(data!.donation_status).map(([k, v]) => ({ key: k, text: label('donation_status', k), value: v }))} />}
          {data && !Object.keys(data.donation_status).length && <Empty text="لا توجد تبرعات بعد" />}
        </Card>
        <Card title="المستخدمون حسب الدور" icon={<Users size={18} />} delay={0.3}>
          {loading ? <Bars /> : <BarList color={c.s3} items={Object.entries(data!.roles).map(([k, v]) => ({ key: k, text: label('role', k), value: v }))} />}
        </Card>
      </div>

      <div className="grid-main reverse">
        <Queues data={data} loading={loading} />
        <Card title="أكثر المحافظات طلبًا" icon={<MapPin size={18} />} delay={0.35}>
          {loading ? <Bars /> : Object.keys(data!.governorates).length
            ? <BarList color={c.brand} items={Object.entries(data!.governorates).map(([k, v]) => ({ key: k, text: k, value: v }))} />
            : <Empty text="لا توجد طلبات بعد" />}
        </Card>
      </div>

      <Card title="آخر العمليات" icon={<Activity size={18} />} delay={0.4} actions={<Link className="link-more" to="/audit">السجل الكامل <ArrowLeft size={14} /></Link>}>
        {loading ? <Bars n={5} /> : data!.activity.length ? (
          <ol className="feed">
            <AnimatePresence initial={false}>
              {data!.activity.map((a, i) => (
                <motion.li key={a.id} layout initial={{ opacity: 0, x: 30, height: 0 }} animate={{ opacity: 1, x: 0, height: 'auto', transition: { delay: i * 0.03, ...spring } }}>
                  <span className={'feed-dot t-' + (a.action.includes('reject') || a.action.includes('ban') ? 'red' : a.action.includes('approv') || a.action.includes('fulfil') || a.action.includes('verif') ? 'green' : 'blue')} />
                  <Avatar name={a.actor_name ?? label('role', a.actor_role)} size={30} />
                  <div className="feed-text">
                    <b>{a.actor_name ?? label('role', a.actor_role)}</b> <span>{actionText(a.action)}</span>
                    {a.reason && <small className="muted"> — {a.reason}</small>}
                  </div>
                  <time className="muted">{ago(a.created_at)}</time>
                </motion.li>
              ))}
            </AnimatePresence>
          </ol>
        ) : <Empty text="لا توجد عمليات مسجّلة بعد" />}
      </Card>
    </div>
  );
}

function Bars({ n = 5 }: { n?: number }) {
  return <div className="stack-sm">{Array.from({ length: n }).map((_, i) => <Skeleton key={i} h={26} w={`${90 - i * 12}%`} />)}</div>;
}

function ChartTip({ active, payload, label: l }: any) {
  if (!active || !payload?.length) return null;
  return (
    <div className="chart-tip">
      <b>{fmtDay(l)}</b>
      {payload.map((p: any) => (
        <div key={p.dataKey}><i style={{ background: p.color }} />{p.name}<span>{fmtNum(p.value)}</span></div>
      ))}
    </div>
  );
}

function Kpi({ i, icon: Icon, title, value, sub, change, spark, color, to }: {
  i: number; icon: ComponentType<{ size?: number }>; title: string; value?: number; sub?: string | false | null;
  change?: number | null; spark?: number[]; color: string; to: string;
}) {
  const up = (change ?? 0) >= 0;
  return (
    <motion.div initial={{ opacity: 0, y: 24, scale: 0.97 }} animate={{ opacity: 1, y: 0, scale: 1 }} transition={{ ...spring, delay: 0.05 + i * 0.07 }}
      whileHover={{ y: -4 }}>
      <Link to={to} className="kpi" style={{ ['--kpi' as string]: color }}>
        <div className="kpi-top">
          <span className="kpi-icon"><Icon size={20} /></span>
          {change !== undefined && change !== null && (
            <span className={'chip ' + (up ? 'up' : 'down')}>{up ? <TrendingUp size={13} /> : <TrendingDown size={13} />}{Math.abs(change)}%</span>
          )}
        </div>
        <div className="kpi-value">{value === undefined ? <Skeleton h={34} w={90} /> : <CountUp value={value} />}</div>
        <div className="kpi-title">{title}</div>
        <div className="kpi-foot">
          <small className="muted">{sub || ' '}</small>
          {spark && spark.length > 1 && <Sparkline data={spark} color={color} id={'k' + i} />}
        </div>
      </Link>
    </motion.div>
  );
}

function AlertStrip({ stats }: { stats?: Record<string, number> }) {
  if (!stats) return null;
  const items = [
    { k: 'risk_requests', text: 'طلبات بها مؤشرات خطر', icon: AlertTriangle, to: '/requests?open=1&risk=1', t: 'red' },
    { k: 'pending_accounts', text: 'حسابات تنتظر التفعيل', icon: UserCheck, to: '/users?status=pending', t: 'amber' },
    { k: 'pending_facilities', text: 'منشآت تنتظر الاعتماد', icon: Building2, to: '/facilities?status=pending', t: 'amber' },
    { k: 'open_reports', text: 'بلاغات مفتوحة', icon: Flag, to: '/reports?status=open', t: 'red' },
    { k: 'open_feedback', text: 'شكاوى واقتراحات', icon: MessageSquareText, to: '/feedback', t: 'blue' },
    { k: 'pending_bans', text: 'طلبات حظر', icon: Ban, to: '/bans', t: 'red' },
    { k: 'deletion_requests', text: 'طلبات حذف حساب', icon: UserX, to: '/users?deletion=1', t: 'gray' },
  ].filter((x) => (stats[x.k] ?? 0) > 0);
  if (!items.length) return (
    <motion.div className="all-clear" initial={{ opacity: 0 }} animate={{ opacity: 1 }}><Sparkles size={18} /> كل شيء تحت السيطرة — لا توجد عناصر عاجلة.</motion.div>
  );
  return (
    <div className="alert-strip">
      {items.map((x, i) => (
        <motion.div key={x.k} initial={{ opacity: 0, scale: 0.9 }} animate={{ opacity: 1, scale: 1 }} transition={{ ...spring, delay: 0.2 + i * 0.05 }}>
          <Link to={x.to} className={'alert-chip t-' + x.t}>
            <x.icon size={16} /><b>{fmtNum(stats[x.k])}</b><span>{x.text}</span>
          </Link>
        </motion.div>
      ))}
    </div>
  );
}

function Queues({ data, loading }: { data: Overview | null; loading: boolean }) {
  const [tab, setTab] = useState('risk');
  return (
    <Card title="بانتظار قرارك" icon={<AlertTriangle size={18} />} delay={0.3}
      actions={<Segmented id="queues" value={tab} onChange={setTab} items={[
        { value: 'risk', text: 'طلبات خطرة', count: data?.risk.length },
        { value: 'accounts', text: 'حسابات', count: data?.pending_accounts.length },
        { value: 'facilities', text: 'منشآت', count: data?.pending_facilities.length },
      ]} />}>
      {loading ? <Bars /> : (
        <AnimatePresence mode="wait">
          <motion.ul key={tab} className="queue" initial={{ opacity: 0, x: -20 }} animate={{ opacity: 1, x: 0 }} exit={{ opacity: 0, x: 20 }} transition={{ duration: 0.2 }}>
            {tab === 'risk' && (data!.risk.length ? data!.risk.map((r) => (
              <li key={r.id}><Link to={'/requests/' + r.id}>
                <span className="q-icon t-red"><AlertTriangle size={16} /></span>
                <div><b>{r.medicine_name}</b><small className="muted">{r.governorate} · {r.risk_flags.join('، ')}</small></div>
                <Badge group="request_status" value={r.status} /><time className="muted">{ago(r.created_at)}</time>
              </Link></li>
            )) : <Empty text="لا توجد طلبات خطرة 🎉" />)}
            {tab === 'accounts' && (data!.pending_accounts.length ? data!.pending_accounts.map((p) => (
              <li key={p.id}><Link to={'/users/' + p.id}>
                <Avatar name={p.display_name} size={32} />
                <div><b>{p.display_name}</b><small className="muted">{label('role', p.role)} · {p.governorate ?? '—'}</small></div>
                <Badge t="amber">مراجعة</Badge><time className="muted">{ago(p.created_at)}</time>
              </Link></li>
            )) : <Empty text="لا توجد حسابات معلّقة" />)}
            {tab === 'facilities' && (data!.pending_facilities.length ? data!.pending_facilities.map((f) => (
              <li key={f.id}><Link to="/facilities?status=pending">
                <span className="q-icon t-green"><Building2 size={16} /></span>
                <div><b>{f.name}</b><small className="muted">{label('facility_type', f.type)} · {f.governorate}</small></div>
                <Badge t="amber">اعتماد</Badge><time className="muted">{ago(f.created_at)}</time>
              </Link></li>
            )) : <Empty text="لا توجد منشآت معلّقة" />)}
          </motion.ul>
        </AnimatePresence>
      )}
    </Card>
  );
}
