import { useEffect, useState, type FormEvent } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { Eye, EyeOff, Lock, Mail, ShieldCheck, KeyRound, HeartHandshake, Pill, Building2 } from 'lucide-react';
import { api } from '../lib/api';
import { useSession, type Session } from '../lib/session';
import { Button, ErrorBox, spring } from '../components/ui';
import { BrandLogo, useBrand } from '../lib/brand';

function AuthShell({ children }: { children: React.ReactNode }) {
  const { brand } = useBrand();
  return (
    <div className="auth">
      <div className="auth-art" aria-hidden>
        <div className="aurora a1" /><div className="aurora a2" /><div className="aurora a3" />
        <div className="grid-bg" />
        {[Pill, HeartHandshake, Building2, ShieldCheck, Pill, HeartHandshake].map((I, i) => (
          <motion.div key={i} className={'float f' + i} initial={{ opacity: 0, y: 30 }}
            animate={{ opacity: 1, y: [0, -18, 0], rotate: [0, i % 2 ? 6 : -6, 0] }}
            transition={{ opacity: { delay: 0.3 + i * 0.12 }, y: { duration: 6 + i, repeat: Infinity, ease: 'easeInOut' }, rotate: { duration: 8 + i, repeat: Infinity, ease: 'easeInOut' } }}>
            <I size={i % 3 === 0 ? 30 : 22} />
          </motion.div>
        ))}
        <motion.div className="auth-copy" initial={{ opacity: 0, y: 20 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: 0.2, ...spring }}>
          <BrandLogo size={76} />
          <h2>{brand.tagline || <>فائض دوائك… <span>حياة لغيرك</span></>}</h2>
          <p>لوحة تحكم {brand.name}: تابع الطلبات والتبرعات والمنشآت لحظة بلحظة، وتحكّم في إعدادات التطبيق من مكان واحد.</p>
        </motion.div>
      </div>
      <div className="auth-panel">{children}</div>
    </div>
  );
}

export default function Login() {
  const { setSession } = useSession();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [show, setShow] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const [shake, setShake] = useState(0);

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    setBusy(true);
    setError(null);
    try {
      setSession(await api.post<Session>('/login', { email, password }));
    } catch (err) {
      setError((err as Error).message);
      setShake((s) => s + 1);
    } finally {
      setBusy(false);
    }
  };

  return (
    <AuthShell>
      <motion.form key={shake} className="auth-card" onSubmit={submit}
        initial={shake ? { x: 0 } : { opacity: 0, y: 24 }} animate={shake ? { x: [0, -12, 12, -8, 8, 0] } : { opacity: 1, y: 0 }}
        transition={shake ? { duration: 0.45 } : spring}>
        <div className="auth-badge"><ShieldCheck size={16} /> دخول المديرين فقط</div>
        <h1>مرحبًا بعودتك</h1>
        <p className="muted">سجّل الدخول بحساب المدير المسجّل في Supabase.</p>
        <AnimatePresence>{error && <ErrorBox text={error} />}</AnimatePresence>
        <label className="field">
          <span className="field-label">البريد الإلكتروني</span>
          <div className="input-icon"><Mail size={17} /><input type="email" required autoFocus dir="ltr" autoComplete="username" value={email} onChange={(e) => setEmail(e.target.value)} /></div>
        </label>
        <label className="field">
          <span className="field-label">كلمة المرور</span>
          <div className="input-icon"><Lock size={17} />
            <input type={show ? 'text' : 'password'} required dir="ltr" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} />
            <button type="button" className="icon-btn sm" onClick={() => setShow((s) => !s)} aria-label="إظهار كلمة المرور">{show ? <EyeOff size={16} /> : <Eye size={16} />}</button>
          </div>
        </label>
        <Button variant="primary" className="block lg" loading={busy}>دخول</Button>
        <p className="muted tiny">محمية بجلسة آمنة، وتُسجَّل كل عملية في سجل التدقيق.</p>
      </motion.form>
    </AuthShell>
  );
}

export function Mfa() {
  const { setSession, logout } = useSession();
  const [state, setState] = useState<{ state: string; qr?: string; secret?: string } | null>(null);
  const [code, setCode] = useState('');
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  useEffect(() => {
    api.get<{ state: string; qr?: string; secret?: string }>('/mfa').then(setState).catch((e) => setError(e.message));
  }, []);

  const submit = async (e: FormEvent) => {
    e.preventDefault();
    setBusy(true);
    setError(null);
    try { setSession(await api.post<Session>('/mfa', { code })); }
    catch (err) { setError((err as Error).message); }
    finally { setBusy(false); }
  };

  return (
    <AuthShell>
      <motion.form className="auth-card" onSubmit={submit} initial={{ opacity: 0, y: 24 }} animate={{ opacity: 1, y: 0 }} transition={spring}>
        <div className="auth-badge"><KeyRound size={16} /> التحقق بخطوتين</div>
        <h1>خطوة أمان إضافية</h1>
        {error && <ErrorBox text={error} />}
        {state?.state === 'enroll' && (
          <>
            <p className="muted">1) امسح الرمز بتطبيق المصادقة (Google أو Microsoft Authenticator).</p>
            {state.qr && <motion.img className="qr" src={state.qr} alt="QR" initial={{ scale: 0.8, opacity: 0 }} animate={{ scale: 1, opacity: 1 }} />}
            <p className="muted tiny">أو أدخل المفتاح يدويًا: <code dir="ltr">{state.secret}</code></p>
            <p className="muted">2) أدخل الرمز الذي يظهر في التطبيق.</p>
          </>
        )}
        {state?.state === 'verify' && <p className="muted">افتح تطبيق المصادقة وأدخل الرمز الحالي المكوّن من 6 أرقام.</p>}
        <div className="otp">
          <input inputMode="numeric" autoFocus maxLength={6} dir="ltr" value={code} placeholder="••••••"
            onChange={(e) => setCode(e.target.value.replace(/\D/g, '').slice(0, 6))} />
          <div className="otp-bar"><motion.i animate={{ scaleX: code.length / 6 }} transition={spring} /></div>
        </div>
        <Button variant="primary" className="block lg" loading={busy} disabled={code.length !== 6}>تحقق</Button>
        <button type="button" className="link" onClick={logout}>تسجيل الخروج</button>
      </motion.form>
    </AuthShell>
  );
}
