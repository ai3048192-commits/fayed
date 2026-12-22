import { useCallback, useEffect, useRef, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { api } from './api';

type Params = Record<string, string | number | boolean | undefined | null>;

/**
 * Load a GET endpoint. Re-runs when `params` change, and silently (no skeleton)
 * when the live pulse reports new activity in the database.
 */
export function useApi<T>(path: string | null, params?: Params, opts: { live?: boolean } = { live: true }) {
  const [data, setData] = useState<T | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const key = path + JSON.stringify(params ?? {});
  const seq = useRef(0);

  const load = useCallback(async (silent = false) => {
    if (!path) return;
    const n = ++seq.current;
    silent ? setRefreshing(true) : setLoading(true);
    try {
      const res = await api.get<T>(path, params);
      if (n === seq.current) { setData(res); setError(null); }
    } catch (e) {
      if (n === seq.current && !silent) setError((e as Error).message);
    } finally {
      if (n === seq.current) { setLoading(false); setRefreshing(false); }
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [key]);

  useEffect(() => { load(); }, [load]);

  useEffect(() => {
    if (opts.live === false) return;
    const onChange = () => load(true);
    window.addEventListener('fayed:changed', onChange);
    return () => window.removeEventListener('fayed:changed', onChange);
  }, [load, opts.live]);

  return { data, error, loading, refreshing, reload: () => load(true), setData };
}

/** Filters kept in the URL (?q=&status=&page=) so links and the back button work. */
export function useFilters<K extends string>(keys: readonly K[]) {
  const [sp, setSp] = useSearchParams();
  const values = Object.fromEntries(keys.map((k) => [k, sp.get(k) ?? ''])) as Record<K, string>;
  const page = Number(sp.get('page') ?? '1') || 1;
  const set = (patch: Partial<Record<K | 'page', string>>) => {
    const next = new URLSearchParams(sp);
    for (const [k, v] of Object.entries(patch)) {
      if (v) next.set(k, v as string); else next.delete(k);
    }
    if (!('page' in patch)) next.delete('page');
    setSp(next, { replace: true });
  };
  return { values, page, set };
}

export function useDebounced<T>(value: T, ms = 350): T {
  const [v, setV] = useState(value);
  useEffect(() => {
    const t = setTimeout(() => setV(value), ms);
    return () => clearTimeout(t);
  }, [value, ms]);
  return v;
}

export function useTheme() {
  const [theme, setTheme] = useState<'light' | 'dark'>(() =>
    (document.documentElement.dataset.theme as 'light' | 'dark') ?? 'light');
  // Several components show the theme; keep them all in sync with <html data-theme>.
  useEffect(() => {
    const mo = new MutationObserver(() => setTheme((document.documentElement.dataset.theme as 'light' | 'dark') ?? 'light'));
    mo.observe(document.documentElement, { attributes: true, attributeFilter: ['data-theme'] });
    return () => mo.disconnect();
  }, []);
  const toggle = () => {
    const next = theme === 'dark' ? 'light' : 'dark';
    const apply = () => {
      document.documentElement.dataset.theme = next;
      try { localStorage.setItem('fayed-theme', next); } catch { /* private mode */ }
    };
    // Smooth cross-fade where the browser supports view transitions.
    const doc = document as Document & { startViewTransition?: (cb: () => void) => void };
    if (doc.startViewTransition && !matchMedia('(prefers-reduced-motion: reduce)').matches) doc.startViewTransition(apply);
    else apply();
  };
  return { theme, toggle };
}

export function initTheme() {
  let t: string | null = null;
  try { t = localStorage.getItem('fayed-theme'); } catch { /* ignore */ }
  document.documentElement.dataset.theme = t ?? (matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light');
}
