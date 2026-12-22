const LOCALE = 'ar-EG-u-nu-latn';
const TZ = 'Africa/Cairo';

const dt = new Intl.DateTimeFormat(LOCALE, { timeZone: TZ, year: 'numeric', month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' });
const d = new Intl.DateTimeFormat(LOCALE, { timeZone: TZ, month: 'short', day: 'numeric' });
const num = new Intl.NumberFormat(LOCALE);
const rel = new Intl.RelativeTimeFormat('ar', { numeric: 'auto' });

export const fmtDate = (ts?: string | null) => (ts ? dt.format(new Date(ts)) : '—');
export const fmtDay = (iso: string) => d.format(new Date(iso + 'T12:00:00Z'));
export const fmtNum = (n?: number | null) => (n === null || n === undefined ? '—' : num.format(n));

export function ago(ts?: string | null): string {
  if (!ts) return '—';
  const s = (new Date(ts).getTime() - Date.now()) / 1000;
  const a = Math.abs(s);
  if (a < 60) return 'الآن';
  if (a < 3600) return rel.format(Math.round(s / 60), 'minute');
  if (a < 86400) return rel.format(Math.round(s / 3600), 'hour');
  if (a < 86400 * 30) return rel.format(Math.round(s / 86400), 'day');
  return fmtDate(ts);
}

export const expiry = (m: number, y: number) => `${String(m).padStart(2, '0')}/${y}`;
export const initials = (name?: string | null) =>
  (name ?? '؟').trim().split(/\s+/).slice(0, 2).map((p) => p[0]).join('') || '؟';
export const shortId = (id?: string | null) => (id ? id.slice(0, 8) : '—');
