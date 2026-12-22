import { useEffect, useState } from 'react';
import { motion } from 'framer-motion';
import { fmtNum } from '../lib/format';

/** Chart colors come from CSS variables so light/dark each get their validated steps. */
export function useChartColors() {
  const read = () => {
    const cs = getComputedStyle(document.documentElement);
    const v = (n: string) => cs.getPropertyValue(n).trim();
    return { s1: v('--s1'), s2: v('--s2'), s3: v('--s3'), grid: v('--line'), text: v('--muted'), surface: v('--surface'), brand: v('--brand') };
  };
  const [c, setC] = useState(read);
  useEffect(() => {
    const mo = new MutationObserver(() => setC(read()));
    mo.observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] });
    return () => mo.disconnect();
  }, []);
  return c;
}

/** Tiny trend line for KPI cards (no axes; the card's number is the headline). */
export function Sparkline({ data, color, id }: { data: number[]; color: string; id: string }) {
  const w = 120, h = 36;
  if (data.length < 2) return <svg width={w} height={h} />;
  const max = Math.max(...data, 1);
  const pts = data.map((v, i) => [(i / (data.length - 1)) * w, h - 3 - (v / max) * (h - 8)] as const);
  const line = pts.map(([x, y], i) => `${i ? 'L' : 'M'}${x.toFixed(1)},${y.toFixed(1)}`).join(' ');
  const area = `${line} L${w},${h} L0,${h} Z`;
  return (
    <svg width={w} height={h} viewBox={`0 0 ${w} ${h}`} className="spark" aria-hidden>
      <defs>
        <linearGradient id={'sg-' + id} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor={color} stopOpacity="0.28" />
          <stop offset="1" stopColor={color} stopOpacity="0" />
        </linearGradient>
      </defs>
      <motion.path d={area} fill={`url(#sg-${id})`} initial={{ opacity: 0 }} animate={{ opacity: 1 }} transition={{ delay: 0.6, duration: 0.6 }} />
      <motion.path d={line} fill="none" stroke={color} strokeWidth={2} strokeLinecap="round" strokeLinejoin="round"
        initial={{ pathLength: 0 }} animate={{ pathLength: 1 }} transition={{ duration: 1.2, ease: [0.16, 1, 0.3, 1] }} />
      <motion.circle cx={pts[pts.length - 1][0]} cy={pts[pts.length - 1][1]} r={3.5} fill={color} stroke="var(--surface)" strokeWidth={2}
        initial={{ scale: 0 }} animate={{ scale: 1 }} transition={{ delay: 1.1 }} />
    </svg>
  );
}

/** Ring gauge for a single percentage. */
export function Gauge({ value, color, size = 150 }: { value: number | null; color: string; size?: number }) {
  const r = size / 2 - 12;
  const c = 2 * Math.PI * r;
  const pct = Math.max(0, Math.min(100, value ?? 0));
  return (
    <div className="gauge" style={{ width: size, height: size }}>
      <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`} style={{ transform: 'rotate(-90deg)' }}>
        <circle cx={size / 2} cy={size / 2} r={r} fill="none" stroke="var(--track)" strokeWidth={12} />
        <motion.circle cx={size / 2} cy={size / 2} r={r} fill="none" stroke={color} strokeWidth={12} strokeLinecap="round"
          strokeDasharray={c} initial={{ strokeDashoffset: c }} animate={{ strokeDashoffset: c - (pct / 100) * c }}
          transition={{ duration: 1.4, ease: [0.16, 1, 0.3, 1], delay: 0.2 }} />
      </svg>
      <div className="gauge-center">
        <b>{value === null ? '—' : fmtNum(value) + '%'}</b>
      </div>
    </div>
  );
}

/** Horizontal bars, one hue, sorted — magnitude by category. */
export function BarList({ items, color, max: maxIn }: { items: { key: string; text: string; value: number }[]; color: string; max?: number }) {
  const max = maxIn ?? Math.max(...items.map((i) => i.value), 1);
  const total = items.reduce((a, b) => a + b.value, 0) || 1;
  return (
    <ul className="barlist">
      {items.map((it, i) => (
        <li key={it.key} title={`${it.text}: ${fmtNum(it.value)} (${Math.round((it.value / total) * 100)}%)`}>
          <div className="barlist-row">
            <span>{it.text}</span>
            <b>{fmtNum(it.value)} <small className="muted">{Math.round((it.value / total) * 100)}%</small></b>
          </div>
          <div className="barlist-track">
            <motion.i style={{ background: color }} initial={{ width: 0 }} animate={{ width: `${(it.value / max) * 100}%` }}
              transition={{ duration: 0.9, delay: 0.1 + i * 0.06, ease: [0.16, 1, 0.3, 1] }} />
          </div>
        </li>
      ))}
    </ul>
  );
}
