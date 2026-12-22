import { useEffect, useRef, useState, type ReactNode, type ButtonHTMLAttributes } from 'react';
import { createPortal } from 'react-dom';
import { useLocation, useMatch, useNavigate } from 'react-router-dom';
import { animate, AnimatePresence, motion, useInView, useMotionValue, useTransform } from 'framer-motion';
import { ChevronLeft, ChevronRight, Inbox, Loader2, X, AlertTriangle, Search, Download } from 'lucide-react';
import { label, tone, type Tone } from '../lib/labels';
import { fmtNum, initials } from '../lib/format';

export const spring = { type: 'spring', stiffness: 380, damping: 32 } as const;

// ---------------------------------------------------------------- layout
export function PageHeader({ title, subtitle, icon, actions }: { title: string; subtitle?: string; icon?: ReactNode; actions?: ReactNode }) {
  const today = new Intl.DateTimeFormat('ar-EG', { weekday: 'long', day: 'numeric', month: 'long', timeZone: 'Africa/Cairo' }).format(new Date());
  return (
    <motion.header className="hero page-hero" initial={{ opacity: 0, y: -10 }} animate={{ opacity: 1, y: 0 }} transition={spring}>
      <div className="hero-glow" />
      <div className="hero-text page-title">
        {icon && <span className="page-icon">{icon}</span>}
        <div>
          <span className="hero-date">{today}</span>
          <h1>{title}</h1>
          {subtitle && <p>{subtitle}</p>}
        </div>
      </div>
      {actions && <div className="hero-actions page-actions">{actions}</div>}
    </motion.header>
  );
}

export function Card({ title, icon, actions, children, className = '', delay = 0, pad = true }: {
  title?: ReactNode; icon?: ReactNode; actions?: ReactNode; children: ReactNode; className?: string; delay?: number; pad?: boolean;
}) {
  return (
    <motion.section className={'card ' + className} initial={{ opacity: 0, y: 18 }} animate={{ opacity: 1, y: 0 }}
      transition={{ ...spring, delay }}>
      {(title || actions) && (
        <div className="card-head">
          <h2>{icon}{title}</h2>
          {actions}
        </div>
      )}
      <div className={pad ? 'card-body' : ''}>{children}</div>
    </motion.section>
  );
}

// ---------------------------------------------------------------- atoms
export function Badge({ group, value, children, t }: { group?: string; value?: string | null; children?: ReactNode; t?: Tone }) {
  const tn = t ?? (group ? tone(group, value) : 'gray');
  return <span className={'badge t-' + tn}><i />{children ?? (group ? label(group, value) : value)}</span>;
}

export function Avatar({ name, size = 34 }: { name?: string | null; size?: number }) {
  let h = 0;
  for (const c of name ?? '') h = (h * 31 + c.charCodeAt(0)) % 360;
  return (
    <span className="avatar" style={{ width: size, height: size, fontSize: size * 0.38, background: `linear-gradient(135deg, hsl(${h} 55% 42%), hsl(${(h + 40) % 360} 60% 32%))` }}>
      {initials(name)}
    </span>
  );
}

type BtnProps = ButtonHTMLAttributes<HTMLButtonElement> & { variant?: 'primary' | 'ghost' | 'danger' | 'soft'; loading?: boolean; icon?: ReactNode };
export function Button({ variant = 'soft', loading, icon, children, className = '', disabled, ...rest }: BtnProps) {
  return (
    <motion.button whileTap={{ scale: 0.96 }} className={`btn btn-${variant} ${className}`} disabled={disabled || loading} {...(rest as any)}>
      {loading ? <Loader2 size={16} className="spin" /> : icon}
      {children && <span>{children}</span>}
    </motion.button>
  );
}

export function Skeleton({ h = 16, w = '100%', r = 8 }: { h?: number; w?: number | string; r?: number }) {
  return <span className="skeleton" style={{ height: h, width: w, borderRadius: r }} />;
}

export function SkeletonRows({ rows = 6, cols = 5 }: { rows?: number; cols?: number }) {
  return (
    <div className="sk-rows">
      {Array.from({ length: rows }).map((_, i) => (
        <div key={i} className="sk-row" style={{ animationDelay: i * 60 + 'ms' }}>
          <Skeleton h={34} w={34} r={10} />
          {Array.from({ length: cols - 1 }).map((__, j) => <Skeleton key={j} h={12} w={`${40 + ((i * 7 + j * 13) % 50)}%`} />)}
        </div>
      ))}
    </div>
  );
}

export function Empty({ text = 'لا توجد بيانات', icon }: { text?: string; icon?: ReactNode }) {
  return (
    <motion.div className="empty" initial={{ opacity: 0, scale: 0.96 }} animate={{ opacity: 1, scale: 1 }}>
      <div className="empty-icon">{icon ?? <Inbox size={26} />}</div>
      <p>{text}</p>
    </motion.div>
  );
}

export function ErrorBox({ text }: { text: string }) {
  return <motion.div className="alert err" initial={{ opacity: 0, y: -6 }} animate={{ opacity: 1, y: 0 }}><AlertTriangle size={18} />{text}</motion.div>;
}

/** Number that counts up when it scrolls into view and animates between values. */
export function CountUp({ value, duration = 1.1, suffix = '' }: { value: number; duration?: number; suffix?: string }) {
  const ref = useRef<HTMLSpanElement>(null);
  const inView = useInView(ref, { once: true });
  const mv = useMotionValue(0);
  const text = useTransform(mv, (v) => fmtNum(Math.round(v)) + suffix);
  useEffect(() => {
    if (!inView) return;
    const c = animate(mv, value, { duration, ease: [0.16, 1, 0.3, 1] });
    return () => c.stop();
  }, [value, inView, duration, mv]);
  return <motion.span ref={ref}>{text}</motion.span>;
}

// ---------------------------------------------------------------- forms
export function Field({ label: l, children, hint }: { label: string; children: ReactNode; hint?: string }) {
  return (
    <label className="field">
      <span className="field-label">{l}</span>
      {children}
      {hint && <small className="muted">{hint}</small>}
    </label>
  );
}

export function SearchInput({ value, onChange, placeholder }: { value: string; onChange: (v: string) => void; placeholder: string }) {
  const [v, setV] = useState(value);
  useEffect(() => setV(value), [value]);
  useEffect(() => {
    const t = setTimeout(() => { if (v !== value) onChange(v); }, 350);
    return () => clearTimeout(t);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [v]);
  return (
    <div className="search">
      <Search size={16} />
      <input value={v} onChange={(e) => setV(e.target.value)} placeholder={placeholder} />
      {v && <button className="icon-btn sm" aria-label="مسح" onClick={() => { setV(''); onChange(''); }}><X size={14} /></button>}
    </div>
  );
}

export function Select({ value, onChange, options, all, className = '' }: {
  value: string; onChange: (v: string) => void; options: { value: string; text: string }[]; all?: string; className?: string;
}) {
  return (
    <select className={'select ' + className} value={value} onChange={(e) => onChange(e.target.value)}>
      {all !== undefined && <option value="">{all}</option>}
      {options.map((o) => <option key={o.value} value={o.value}>{o.text}</option>)}
    </select>
  );
}

/** Pill tabs with a sliding highlight. */
export function Segmented({ value, onChange, items, id }: { value: string; onChange: (v: string) => void; items: { value: string; text: string; count?: number }[]; id: string }) {
  return (
    <div className="segmented" role="tablist">
      {items.map((it) => (
        <button key={it.value} role="tab" aria-selected={value === it.value} className={value === it.value ? 'on' : ''} onClick={() => onChange(it.value)}>
          {value === it.value && <motion.span layoutId={'seg-' + id} className="seg-bg" transition={spring} />}
          <span className="seg-text">{it.text}{it.count ? <b>{it.count}</b> : null}</span>
        </button>
      ))}
    </div>
  );
}

export function Toggle({ checked, onChange, disabled }: { checked: boolean; onChange: (v: boolean) => void; disabled?: boolean }) {
  return (
    <button type="button" role="switch" aria-checked={checked} disabled={disabled} className={'toggle' + (checked ? ' on' : '')} onClick={() => onChange(!checked)}>
      <motion.span layout transition={spring} />
    </button>
  );
}

export function Pager({ page, pages, total, onPage }: { page: number; pages: number; total: number; onPage: (p: number) => void }) {
  return (
    <div className="pager">
      <span className="muted">{fmtNum(total)} نتيجة</span>
      {pages > 1 && (
        <div className="pager-btns">
          <button className="icon-btn" disabled={page <= 1} onClick={() => onPage(page - 1)} aria-label="السابق"><ChevronRight size={16} /></button>
          <span>{page} / {pages}</span>
          <button className="icon-btn" disabled={page >= pages} onClick={() => onPage(page + 1)} aria-label="التالي"><ChevronLeft size={16} /></button>
        </div>
      )}
    </div>
  );
}

// ---------------------------------------------------------------- overlays
export function Drawer({ open, onClose, title, subtitle, children, wide }: {
  open: boolean; onClose: () => void; title: ReactNode; subtitle?: ReactNode; children: ReactNode; wide?: boolean;
}) {
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && onClose();
    window.addEventListener('keydown', onKey);
    document.body.classList.add('locked');
    return () => { window.removeEventListener('keydown', onKey); document.body.classList.remove('locked'); };
  }, [open, onClose]);
  return createPortal(
    <AnimatePresence>
      {open && (
        <>
          <motion.div className="scrim" onClick={onClose} initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} />
          <motion.aside className={'drawer' + (wide ? ' wide' : '')} role="dialog" aria-modal="true"
            initial={{ x: '-105%' }} animate={{ x: 0 }} exit={{ x: '-105%' }} transition={{ type: 'spring', stiffness: 300, damping: 34 }}>
            <div className="drawer-head">
              <div>
                <h2>{title}</h2>
                {subtitle && <div className="drawer-sub">{subtitle}</div>}
              </div>
              <button className="icon-btn" onClick={onClose} aria-label="إغلاق"><X size={18} /></button>
            </div>
            <div className="drawer-body">{children}</div>
          </motion.aside>
        </>
      )}
    </AnimatePresence>,
    document.body,
  );
}

export function Modal({ open, onClose, title, children }: { open: boolean; onClose: () => void; title: string; children: ReactNode }) {
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && onClose();
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, onClose]);
  return createPortal(
    <AnimatePresence>
      {open && (
        <div className="modal-wrap">
          <motion.div className="scrim" onClick={onClose} initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} />
          <motion.div className="modal" role="dialog" aria-modal="true" initial={{ opacity: 0, scale: 0.9, y: 20 }}
            animate={{ opacity: 1, scale: 1, y: 0 }} exit={{ opacity: 0, scale: 0.95, y: 10 }} transition={spring}>
            <div className="drawer-head"><h2>{title}</h2><button className="icon-btn" onClick={onClose} aria-label="إغلاق"><X size={18} /></button></div>
            <div className="modal-body">{children}</div>
          </motion.div>
        </div>
      )}
    </AnimatePresence>,
    document.body,
  );
}

/** Definition list used by detail drawers. */
export function Info({ rows }: { rows: [string, ReactNode][] }) {
  return (
    <dl className="info">
      {rows.map(([k, v], i) => (
        <motion.div key={k} initial={{ opacity: 0, x: -8 }} animate={{ opacity: 1, x: 0 }} transition={{ delay: 0.05 + i * 0.025 }}>
          <dt>{k}</dt><dd>{v ?? '—'}</dd>
        </motion.div>
      ))}
    </dl>
  );
}

/** Staggered table rows. */
export const rowAnim = (i: number) => ({
  initial: { opacity: 0, y: 10 },
  animate: { opacity: 1, y: 0, transition: { delay: Math.min(i, 14) * 0.03, ...spring } },
});

/** Detail drawers live at /section/:id over the list; keep the last id while the drawer animates out. */
export function useDetail(base: string) {
  const m = useMatch(base + '/:id');
  const nav = useNavigate();
  const loc = useLocation();
  const last = useRef<string | null>(null);
  if (m?.params.id) last.current = m.params.id;
  return {
    id: last.current,
    open: !!m,
    close: () => nav(base + loc.search),
    link: (id: string) => base + '/' + id + loc.search,
  };
}

/** Download the rows on screen as a CSV file (opens in Excel with Arabic intact). */
export function ExportButton<T>({ rows, columns, name }: { rows?: T[] | null; columns: [string, (r: T) => unknown][]; name: string }) {
  const download = () => {
    if (!rows?.length) return;
    const cell = (v: unknown) => {
      const s = v === null || v === undefined ? '' : Array.isArray(v) ? v.join(' | ') : String(v);
      // Neutralise spreadsheet formulas and quote every cell.
      return '"' + (/^[=+\-@\t\r]/.test(s) ? "'" + s : s).replace(/"/g, '""') + '"';
    };
    const csv = [columns.map(([h]) => cell(h)).join(','), ...rows.map((r) => columns.map(([, f]) => cell(f(r))).join(','))].join('\r\n');
    const url = URL.createObjectURL(new Blob(['\ufeff' + csv], { type: 'text/csv;charset=utf-8' }));
    const a = document.createElement('a');
    a.href = url;
    a.download = `${name}-${new Date().toISOString().slice(0, 10)}.csv`;
    a.click();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
  };
  return <Button icon={<Download size={16} />} onClick={download} disabled={!rows?.length} title="تصدير الصفحة الحالية إلى Excel (CSV)">تصدير</Button>;
}
