import { useEffect, useMemo, useRef, useState, type ComponentType } from 'react';
import { Link, NavLink, useLocation, useNavigate, useOutlet } from 'react-router-dom';
import { AnimatePresence, motion, useIsPresent } from 'framer-motion';
import {
  LayoutDashboard, Users, Building2, ClipboardList, HeartHandshake, Pill, Flag, MessageSquareText, Ban,
  FileText, History, Settings, LogOut, Moon, Sun, Search, PanelRightClose, PanelRightOpen, Menu, Command, ArrowLeft,
  Bell, ChevronDown, ChevronLeft, Maximize2, Minimize2, Palette, UserCircle, X, AlertTriangle, UserCheck, UserX, Sparkles,
  Smartphone, Megaphone, Wrench, Send, Target, BarChart3, Radar, Boxes,
} from 'lucide-react';
import { api } from '../lib/api';
import { useSession } from '../lib/session';
import { useTheme } from '../lib/hooks';
import { BrandLogo, useBrand } from '../lib/brand';
import { Avatar, spring } from './ui';

type Stats = Record<string, number>;
/** scope: assistant admins see the item only with that area (the database enforces it anyway). */
type NavItem = { to: string; text: string; icon: ComponentType<{ size?: number }>; badge?: string; group: string; scope?: string };

export const NAV: NavItem[] = [
  { to: '/', text: 'نظرة عامة', icon: LayoutDashboard, group: 'الرئيسية' },
  { to: '/operations', text: 'مركز العمليات', icon: Radar, group: 'الرئيسية' },
  { to: '/requests', text: 'طلبات الأدوية', icon: ClipboardList, badge: 'open_requests', group: 'العمليات' },
  { to: '/donations', text: 'التبرعات', icon: HeartHandshake, badge: 'donations_pending', group: 'العمليات' },
  { to: '/catalog', text: 'الأدوية المتاحة', icon: Pill, group: 'العمليات' },
  { to: '/inventory', text: 'المخزون', icon: Boxes, group: 'العمليات' },
  { to: '/campaigns', text: 'حملات التبرع', icon: Target, group: 'العمليات' },
  { to: '/insights', text: 'التقارير والإحصاءات', icon: BarChart3, group: 'العمليات' },
  { to: '/users', text: 'المستخدمون', icon: Users, badge: 'pending_accounts', group: 'الأشخاص' },
  { to: '/facilities', text: 'المنشآت', icon: Building2, badge: 'pending_facilities', group: 'الأشخاص' },
  { to: '/reports', text: 'البلاغات', icon: Flag, badge: 'open_reports', group: 'الإشراف' },
  { to: '/feedback', text: 'الشكاوى والاقتراحات', icon: MessageSquareText, badge: 'open_feedback', group: 'الإشراف' },
  { to: '/bans', text: 'الحظر', icon: Ban, badge: 'pending_bans', group: 'الإشراف', scope: 'moderation' },
  { to: '/broadcast', text: 'إرسال إشعار', icon: Send, group: 'النظام', scope: 'broadcast' },
  { to: '/content', text: 'محتوى التطبيق', icon: FileText, group: 'النظام', scope: 'content' },
  { to: '/audit', text: 'سجل العمليات', icon: History, group: 'النظام' },
  { to: '/settings', text: 'الإعدادات', icon: Settings, group: 'النظام', scope: 'settings' },
];

export default function Layout() {
  const { session, logout } = useSession();
  const { brand } = useBrand();
  const { theme, toggle } = useTheme();
  const loc = useLocation();
  const [collapsed, setCollapsed] = useState(() => localStorage.getItem('fayed-nav') === '1');
  const [mobileOpen, setMobileOpen] = useState(false);
  const [palette, setPalette] = useState(false);
  const [stats, setStats] = useState<Stats>({});
  const [live, setLive] = useState<'ok' | 'off'>('ok');
  const [beat, setBeat] = useState(0);
  const [menu, setMenu] = useState<'bell' | 'user' | null>(null);
  const [full, setFull] = useState(false);
  const lastAudit = useRef<number | null>(null);

  // Live pulse: counters for the sidebar + tell open pages to refresh when anything changed.
  useEffect(() => {
    let stop = false;
    const tick = async () => {
      try {
        const r = await api.get<{ stats: Stats; last_audit: number }>('/pulse');
        if (stop) return;
        setStats(r.stats);
        setLive('ok');
        if (lastAudit.current !== null && r.last_audit !== lastAudit.current) {
          window.dispatchEvent(new Event('fayed:changed'));
          setBeat((b) => b + 1);
        }
        lastAudit.current = r.last_audit;
      } catch {
        if (!stop) setLive('off');
      }
    };
    tick();
    const id = setInterval(() => { if (document.visibilityState === 'visible') tick(); }, 12000);
    return () => { stop = true; clearInterval(id); };
  }, []);

  useEffect(() => { localStorage.setItem('fayed-nav', collapsed ? '1' : '0'); }, [collapsed]);
  useEffect(() => { setMobileOpen(false); setMenu(null); }, [loc.pathname]);
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') { e.preventDefault(); setPalette((p) => !p); }
      if (e.key === 'Escape') setMenu(null);
    };
    const onFs = () => setFull(!!document.fullscreenElement);
    window.addEventListener('keydown', onKey);
    document.addEventListener('fullscreenchange', onFs);
    return () => { window.removeEventListener('keydown', onKey); document.removeEventListener('fullscreenchange', onFs); };
  }, []);

  const current = NAV.find((n) => (n.to === '/' ? loc.pathname === '/' : loc.pathname.startsWith(n.to)));
  const scopes = session?.admin_scopes ?? null;
  const nav = useMemo(() => NAV.filter((n) => !n.scope || scopes === null || scopes.includes(n.scope)), [scopes]);
  const groups = useMemo(() => [...new Set(nav.map((n) => n.group))], [nav]);
  const sectionKey = '/' + (loc.pathname.split('/')[1] ?? '');
  const alerts = ALERTS.filter((a) => (stats[a.k] ?? 0) > 0);
  const alertTotal = alerts.reduce((n, a) => n + (stats[a.k] ?? 0), 0);
  const toggleFull = () => (document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen()).catch(() => {});

  return (
    <div className={'shell' + (collapsed ? ' collapsed' : '')}>
      <AnimatePresence>
        {mobileOpen && <motion.div className="scrim nav-scrim" onClick={() => setMobileOpen(false)} initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} />}
      </AnimatePresence>

      <aside className={'sidebar' + (mobileOpen ? ' open' : '')}>
        <div className="brand">
          <motion.div whileHover={{ rotate: -6, scale: 1.05 }} transition={spring}><BrandLogo size={42} /></motion.div>
          <div className="brand-text"><strong>{brand.name}</strong><small>لوحة تحكم المدير</small></div>
          <button className="icon-btn side-close only-mobile" onClick={() => setMobileOpen(false)} aria-label="إغلاق"><X size={18} /></button>
        </div>

        <nav className="nav">
          {groups.map((g) => (
            <div key={g} className="nav-group">
              <div className="nav-group-title">{g}</div>
              {nav.filter((n) => n.group === g).map((n) => {
                const count = n.badge ? stats[n.badge] ?? 0 : 0;
                const active = current?.to === n.to;
                return (
                  <NavLink key={n.to} to={n.to} end={n.to === '/'} className={'nav-item' + (active ? ' active' : '')} title={collapsed ? n.text : undefined}>
                    {active && <motion.span layoutId="nav-active" className="nav-active" transition={spring} />}
                    <span className="nav-icon"><n.icon size={19} /></span>
                    <span className="nav-text">{n.text}</span>
                    <AnimatePresence>
                      {count > 0 && (
                        <motion.b key={count} className="nav-badge" initial={{ scale: 0 }} animate={{ scale: 1 }} exit={{ scale: 0 }} transition={spring}>
                          {count > 99 ? '99+' : count}
                        </motion.b>
                      )}
                    </AnimatePresence>
                  </NavLink>
                );
              })}
            </div>
          ))}
        </nav>

        <div className="side-foot">
          <div className="me">
            <Avatar name={session?.user.name} size={38} />
            <div className="me-text"><b>{session?.user.name || 'المدير'}</b><small dir="ltr">{session?.user.email}</small></div>
          </div>
          <button className="nav-item logout" onClick={logout} title="تسجيل الخروج">
            <span className="nav-icon"><LogOut size={19} /></span><span className="nav-text">تسجيل الخروج</span>
          </button>
        </div>
      </aside>

      <div className="main">
        <header className="topbar">
          <button className="icon-btn only-mobile" onClick={() => setMobileOpen(true)} aria-label="القائمة"><Menu size={20} /></button>
          <button className="icon-btn only-desktop" onClick={() => setCollapsed((c) => !c)} aria-label="طي القائمة">
            {collapsed ? <PanelRightOpen size={19} /> : <PanelRightClose size={19} />}
          </button>
          <div className="top-title">
            <AnimatePresence mode="wait">
              <motion.div key={current?.text} initial={{ opacity: 0, y: 6 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, y: -6 }} transition={{ duration: 0.18 }}>
                <small className="crumbs"><span>{brand.name}</span><ChevronLeft size={12} /><span>{current?.group ?? ''}</span></small>
                <b>{current?.text ?? ''}</b>
              </motion.div>
            </AnimatePresence>
          </div>

          <button className="cmd-trigger" onClick={() => setPalette(true)}>
            <Search size={16} /><span>ابحث عن صفحة، مستخدم أو دواء…</span><kbd><Command size={11} />K</kbd>
          </button>

          <div className="top-actions">
            <div className={'live ' + live} title={live === 'ok' ? 'متصل — يتم التحديث تلقائيًا كل 12 ثانية' : 'غير متصل بالخادم'}>
              <span className="live-dot"><motion.i key={beat} initial={{ scale: 1, opacity: 0.8 }} animate={{ scale: 3, opacity: 0 }} transition={{ duration: 1.2 }} /></span>
              <span className="live-text">{live === 'ok' ? 'مباشر' : 'غير متصل'}</span>
            </div>

            <div className="pop-anchor">
              <button className={'icon-btn framed' + (menu === 'bell' ? ' on' : '')} onClick={() => setMenu(menu === 'bell' ? null : 'bell')} aria-label="التنبيهات">
                <Bell size={19} />
                {alertTotal > 0 && <motion.b key={alertTotal} className="dot-count" initial={{ scale: 0 }} animate={{ scale: 1 }} transition={spring}>{alertTotal > 99 ? '99+' : alertTotal}</motion.b>}
              </button>
              <Popover open={menu === 'bell'} onClose={() => setMenu(null)} wide>
                <div className="pop-head"><b>بانتظار قرارك</b><small className="muted">{alertTotal ? `${alertTotal} عنصر` : 'لا شيء'}</small></div>
                {alerts.length ? alerts.map((a) => (
                  <Link key={a.k} to={a.to} className="pop-item">
                    <span className={'q-icon t-' + a.t}><a.icon size={16} /></span>
                    <span className="grow">{a.text}</span>
                    <b className={'count-pill t-' + a.t}>{stats[a.k]}</b>
                  </Link>
                )) : <div className="pop-empty"><Sparkles size={22} /><span>كل شيء تحت السيطرة</span></div>}
              </Popover>
            </div>

            <button className="icon-btn framed only-desktop" onClick={toggleFull} aria-label="ملء الشاشة" title="ملء الشاشة">
              {full ? <Minimize2 size={18} /> : <Maximize2 size={18} />}
            </button>

            <motion.button className="icon-btn framed" onClick={toggle} whileTap={{ rotate: 180, scale: 0.9 }} aria-label="تبديل المظهر" title="الوضع الفاتح / الداكن">
              <AnimatePresence mode="wait" initial={false}>
                <motion.span key={theme} initial={{ rotate: -90, opacity: 0 }} animate={{ rotate: 0, opacity: 1 }} exit={{ rotate: 90, opacity: 0 }} transition={{ duration: 0.2 }}>
                  {theme === 'dark' ? <Sun size={18} /> : <Moon size={18} />}
                </motion.span>
              </AnimatePresence>
            </motion.button>

            <div className="pop-anchor">
              <button className={'user-btn' + (menu === 'user' ? ' on' : '')} onClick={() => setMenu(menu === 'user' ? null : 'user')} aria-label="حسابي">
                <Avatar name={session?.user.name} size={34} />
                <span className="user-btn-text"><b>{session?.user.name?.split(' ')[0] || 'المدير'}</b><small>مدير النظام</small></span>
                <ChevronDown size={15} />
              </button>
              <Popover open={menu === 'user'} onClose={() => setMenu(null)}>
                <div className="pop-user">
                  <Avatar name={session?.user.name} size={42} />
                  <div><b>{session?.user.name || 'المدير'}</b><small className="muted" dir="ltr">{session?.user.email}</small></div>
                </div>
                <Link to="/settings?tab=identity" className="pop-item"><Palette size={16} /><span className="grow">هوية التطبيق</span></Link>
                <Link to="/settings?tab=account" className="pop-item"><UserCircle size={16} /><span className="grow">حسابي والأمان</span></Link>
                <Link to="/audit" className="pop-item"><History size={16} /><span className="grow">سجل العمليات</span></Link>
                <button className="pop-item danger" onClick={logout}><LogOut size={16} /><span className="grow">تسجيل الخروج</span></button>
              </Popover>
            </div>
          </div>
        </header>

        <main className="content">
          <AnimatePresence mode="wait">
            <motion.div key={sectionKey} initial={{ opacity: 0, y: 14 }} animate={{ opacity: 1, y: 0 }}
              exit={{ opacity: 0, y: -8 }} transition={{ duration: 0.26, ease: [0.22, 1, 0.36, 1] }}>
              <PresentOutlet />
            </motion.div>
          </AnimatePresence>
        </main>
        <footer className="app-foot muted">
          <span>© {new Date().getFullYear()} {brand.name} — لوحة التحكم</span>
          <span>اضغط <kbd>Ctrl</kbd> + <kbd>K</kbd> للبحث السريع</span>
        </footer>
      </div>

      <CommandPalette open={palette} onClose={() => setPalette(false)} stats={stats} />
    </div>
  );
}

const ALERTS = [
  { k: 'risk_requests', text: 'طلبات بها مؤشرات خطر', icon: AlertTriangle, to: '/requests?open=1&risk=1', t: 'red' },
  { k: 'pending_accounts', text: 'حسابات تنتظر التفعيل', icon: UserCheck, to: '/users?status=pending', t: 'amber' },
  { k: 'pending_facilities', text: 'منشآت تنتظر الاعتماد', icon: Building2, to: '/facilities?status=pending', t: 'amber' },
  { k: 'donations_pending', text: 'تبرعات تحتاج مراجعة', icon: HeartHandshake, to: '/donations?pending=1', t: 'blue' },
  { k: 'open_reports', text: 'بلاغات مفتوحة', icon: Flag, to: '/reports?status=open', t: 'red' },
  { k: 'open_feedback', text: 'شكاوى واقتراحات جديدة', icon: MessageSquareText, to: '/feedback', t: 'blue' },
  { k: 'pending_bans', text: 'طلبات حظر', icon: Ban, to: '/bans', t: 'red' },
  { k: 'deletion_requests', text: 'طلبات حذف حساب', icon: UserX, to: '/users?deletion=1', t: 'gray' },
];

function Popover({ open, onClose, children, wide }: { open: boolean; onClose: () => void; children: React.ReactNode; wide?: boolean }) {
  const ref = useRef<HTMLDivElement>(null);
  useEffect(() => {
    if (!open) return;
    const onDown = (e: MouseEvent) => {
      const anchor = ref.current?.parentElement;
      if (anchor && !anchor.contains(e.target as Node)) onClose();
    };
    document.addEventListener('mousedown', onDown);
    return () => document.removeEventListener('mousedown', onDown);
  }, [open, onClose]);
  return (
    <AnimatePresence>
      {open && (
        <motion.div ref={ref} className={'popover' + (wide ? ' wide' : '')} initial={{ opacity: 0, y: -8, scale: 0.97 }}
          animate={{ opacity: 1, y: 0, scale: 1 }} exit={{ opacity: 0, y: -6, scale: 0.98 }} transition={{ duration: 0.16 }}>
          {children}
        </motion.div>
      )}
    </AnimatePresence>
  );
}

/** Keeps showing the old page while it animates out (the router has already moved on). */
function PresentOutlet() {
  const outlet = useOutlet();
  const present = useIsPresent();
  const last = useRef(outlet);
  if (present) last.current = outlet;
  return last.current;
}

// ------------------------------------------------------------ command palette
type Cmd = { id: string; text: string; hint?: string; icon: ComponentType<{ size?: number }>; to: string };

function CommandPalette({ open, onClose, stats }: { open: boolean; onClose: () => void; stats: Stats }) {
  const nav = useNavigate();
  const [q, setQ] = useState('');
  const [sel, setSel] = useState(0);
  const inputRef = useRef<HTMLInputElement>(null);

  const cmds: Cmd[] = useMemo(() => [
    ...NAV.map((n) => ({ id: n.to, text: n.text, hint: n.group, icon: n.icon, to: n.to })),
    { id: 'q1', text: 'الطلبات ذات مؤشرات الخطر', hint: `${stats.risk_requests ?? 0} طلب`, icon: Flag, to: '/requests?open=1&risk=1' },
    { id: 'q2', text: 'حسابات بانتظار المراجعة', hint: `${stats.pending_accounts ?? 0}`, icon: Users, to: '/users?status=pending' },
    { id: 'q3', text: 'منشآت بانتظار الاعتماد', hint: `${stats.pending_facilities ?? 0}`, icon: Building2, to: '/facilities?status=pending' },
    { id: 'q4', text: 'تبرعات تحتاج مراجعة', hint: `${stats.donations_pending ?? 0}`, icon: HeartHandshake, to: '/donations?pending=1' },
    { id: 'q5', text: 'طلبات حذف الحساب', hint: `${stats.deletion_requests ?? 0}`, icon: Users, to: '/users?deletion=1' },
    { id: 's1', text: 'اسم التطبيق والشعار والألوان', hint: 'الإعدادات', icon: Palette, to: '/settings?tab=identity' },
    { id: 's2', text: 'أرقام التواصل والبريد', hint: 'الإعدادات', icon: Smartphone, to: '/settings?tab=contact' },
    { id: 's3', text: 'وضع الصيانة وتشغيل الخدمات', hint: 'الإعدادات', icon: Wrench, to: '/settings?tab=operation' },
    { id: 's4', text: 'شريط الإعلان في التطبيق', hint: 'الإعدادات', icon: Megaphone, to: '/settings?tab=announce' },
  ], [stats]);

  const term = q.trim();
  const list = term ? cmds.filter((c) => c.text.includes(term) || (c.hint ?? '').includes(term)) : cmds;
  const searchItems: Cmd[] = term ? [
    { id: 's-users', text: `ابحث عن مستخدم: «${term}»`, icon: Search, to: `/users?q=${encodeURIComponent(term)}` },
    { id: 's-req', text: `ابحث في الطلبات عن دواء: «${term}»`, icon: Search, to: `/requests?q=${encodeURIComponent(term)}` },
    { id: 's-don', text: `ابحث في التبرعات عن دواء: «${term}»`, icon: Search, to: `/donations?q=${encodeURIComponent(term)}` },
  ] : [];
  const all = [...list, ...searchItems];

  useEffect(() => { if (open) { setQ(''); setSel(0); setTimeout(() => inputRef.current?.focus(), 30); } }, [open]);
  useEffect(() => setSel(0), [q]);

  const go = (c?: Cmd) => { if (!c) return; nav(c.to); onClose(); };

  return (
    <AnimatePresence>
      {open && (
        <div className="modal-wrap top">
          <motion.div className="scrim" onClick={onClose} initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} />
          <motion.div className="palette" initial={{ opacity: 0, y: -20, scale: 0.96 }} animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: -10, scale: 0.97 }} transition={spring}>
            <div className="palette-input">
              <Search size={18} />
              <input ref={inputRef} value={q} onChange={(e) => setQ(e.target.value)} placeholder="اكتب اسم صفحة، أو اسم مستخدم أو دواء للبحث…"
                onKeyDown={(e) => {
                  if (e.key === 'ArrowDown') { e.preventDefault(); setSel((s) => Math.min(s + 1, all.length - 1)); }
                  if (e.key === 'ArrowUp') { e.preventDefault(); setSel((s) => Math.max(s - 1, 0)); }
                  if (e.key === 'Enter') go(all[sel]);
                  if (e.key === 'Escape') onClose();
                }} />
              <kbd>Esc</kbd>
            </div>
            <div className="palette-list">
              {all.map((c, i) => (
                <button key={c.id} className={'palette-item' + (i === sel ? ' sel' : '')} onMouseEnter={() => setSel(i)} onClick={() => go(c)}>
                  {i === sel && <motion.span layoutId="pal-sel" className="palette-sel" transition={{ ...spring, stiffness: 600 }} />}
                  <c.icon size={17} /><span>{c.text}</span>{c.hint && <small>{c.hint}</small>}<ArrowLeft size={14} className="go" />
                </button>
              ))}
              {!all.length && <div className="muted pad">لا نتائج</div>}
            </div>
          </motion.div>
        </div>
      )}
    </AnimatePresence>
  );
}
