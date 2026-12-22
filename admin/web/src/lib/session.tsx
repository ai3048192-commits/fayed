import { createContext, useCallback, useContext, useEffect, useState, type ReactNode } from 'react';
import { AnimatePresence, motion } from 'framer-motion';
import { CheckCircle2, AlertTriangle, X } from 'lucide-react';
import { api, setCsrf, ApiError } from './api';

export type Session = {
  user: { id: string; name: string; email: string };
  /** May grant or remove the admin role (the database enforces it too). */
  super_admin?: boolean;
  /** Assistant admin areas; null/undefined = full admin. */
  admin_scopes?: string[] | null;
  mfa_required: boolean;
  aal: string;
  csrf: string;
};

type Ctx = {
  session: Session | null;
  ready: boolean;
  setSession: (s: Session | null) => void;
  logout: () => Promise<void>;
};

const SessionCtx = createContext<Ctx>(null!);
export const useSession = () => useContext(SessionCtx);

export function SessionProvider({ children }: { children: ReactNode }) {
  const [session, setS] = useState<Session | null>(null);
  const [ready, setReady] = useState(false);

  const setSession = useCallback((s: Session | null) => {
    if (s?.csrf) setCsrf(s.csrf);
    setS(s);
  }, []);

  useEffect(() => {
    api.get<Session>('/session')
      .then(setSession)
      .catch((e: ApiError & { csrf?: string }) => { void e; setSession(null); })
      .finally(() => setReady(true));
    const onAuth = (e: Event) => {
      const err = (e as CustomEvent<ApiError>).detail;
      if (err.code === 'mfa_required') setS((s) => (s ? { ...s, aal: 'aal1', mfa_required: true } : s));
      else setS(null);
    };
    window.addEventListener('fayed:auth', onAuth);
    return () => window.removeEventListener('fayed:auth', onAuth);
  }, [setSession]);

  const logout = useCallback(async () => {
    try {
      const r = await api.post<{ csrf: string }>('/logout');
      setCsrf(r.csrf);
    } catch { /* already gone */ }
    setS(null);
  }, []);

  return <SessionCtx.Provider value={{ session, ready, setSession, logout }}>{children}</SessionCtx.Provider>;
}

// ------------------------------------------------------------------ toasts
type Toast = { id: number; text: string; ok: boolean };
const ToastCtx = createContext<(text: string, ok?: boolean) => void>(() => {});
export const useToast = () => useContext(ToastCtx);

export function ToastProvider({ children }: { children: ReactNode }) {
  const [items, setItems] = useState<Toast[]>([]);
  const push = useCallback((text: string, ok = true) => {
    const id = Date.now() + Math.random();
    setItems((xs) => [...xs.slice(-3), { id, text, ok }]);
    setTimeout(() => setItems((xs) => xs.filter((t) => t.id !== id)), ok ? 3800 : 6500);
  }, []);
  return (
    <ToastCtx.Provider value={push}>
      {children}
      <div className="toasts" role="status" aria-live="polite">
        <AnimatePresence initial={false}>
          {items.map((t) => (
            <motion.div key={t.id} layout className={'toast ' + (t.ok ? 'ok' : 'err')}
              initial={{ opacity: 0, y: 24, scale: 0.92 }} animate={{ opacity: 1, y: 0, scale: 1 }}
              exit={{ opacity: 0, x: -40, transition: { duration: 0.2 } }}
              transition={{ type: 'spring', stiffness: 420, damping: 30 }}>
              {t.ok ? <CheckCircle2 size={18} /> : <AlertTriangle size={18} />}
              <span>{t.text}</span>
              <button className="icon-btn sm" aria-label="إغلاق" onClick={() => setItems((xs) => xs.filter((x) => x.id !== t.id))}><X size={14} /></button>
              <motion.i className="toast-bar" initial={{ scaleX: 1 }} animate={{ scaleX: 0 }} transition={{ duration: t.ok ? 3.8 : 6.5, ease: 'linear' }} />
            </motion.div>
          ))}
        </AnimatePresence>
      </div>
    </ToastCtx.Provider>
  );
}

/** Run an API action, toast the result, return true on success. */
export function useAction() {
  const toast = useToast();
  const [busy, setBusy] = useState(false);
  const run = useCallback(async (path: string, body?: unknown) => {
    setBusy(true);
    try {
      const r = await api.post(path, body);
      toast(r.message ?? 'تم.');
      window.dispatchEvent(new Event('fayed:changed'));
      return true;
    } catch (e) {
      toast((e as Error).message, false);
      return false;
    } finally {
      setBusy(false);
    }
  }, [toast]);
  return { run, busy };
}
