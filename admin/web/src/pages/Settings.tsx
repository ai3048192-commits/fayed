import { useEffect, useMemo, useRef, useState, type ComponentType, type ReactNode } from 'react';
import { useSearchParams } from 'react-router-dom';
import { AnimatePresence, motion } from 'framer-motion';
import {
  Settings as SettingsIcon, ShieldCheck, Pill, KeyRound, UserCircle, Moon, Palette, Phone, Link2, Smartphone, Wrench,
  Megaphone, Upload, Trash2, Mail, MessageCircle, Globe, ThumbsUp, MapPin, Clock, PhoneCall, Camera, PlayCircle,
  Briefcase, Send, Music2, AtSign, Store, Apple, RefreshCw, UserPlus, HeartHandshake, ClipboardList, AlertTriangle,
  Info as InfoIcon, CheckCircle2, Languages, Share2, Database, Undo2, Monitor,
} from 'lucide-react';
import { api } from '../lib/api';
import { useApi, useTheme } from '../lib/hooks';
import { useAction, useSession, useToast } from '../lib/session';
import { DEFAULT_BRAND, useBrand } from '../lib/brand';
import { fmtDate } from '../lib/format';
import { Avatar, Badge, Button, Card, ErrorBox, Field, Info, PageHeader, Segmented, SkeletonRows, Toggle, spring } from '../components/ui';

type App = Record<string, string | boolean | number | null>;
type S = {
  settings: { dispensing_enabled: boolean; require_admin_mfa: boolean; updated_at: string };
  mfa_enrolled: boolean; aal: string; email: string;
  app: App | null; app_ready: boolean; logo_url: string | null; contact: Record<string, string | null> | null;
};

const TABS: { id: string; text: string; hint: string; icon: ComponentType<{ size?: number }> }[] = [
  { id: 'identity', text: 'هوية التطبيق', hint: 'الاسم، الشعار، الألوان', icon: Palette },
  { id: 'contact', text: 'أرقام التواصل والبريد', hint: 'الهاتف، واتساب، العنوان', icon: Phone },
  { id: 'links', text: 'الروابط والسوشيال', hint: 'المتاجر والشبكات الاجتماعية', icon: Link2 },
  { id: 'updates', text: 'الإصدارات والتحديث', hint: 'إلزام التحديث', icon: Smartphone },
  { id: 'operation', text: 'تشغيل التطبيق', hint: 'الصيانة والخدمات', icon: Wrench },
  { id: 'announce', text: 'شريط الإعلان', hint: 'رسالة أعلى التطبيق', icon: Megaphone },
  { id: 'account', text: 'حسابي والأمان', hint: 'التحقق بخطوتين', icon: ShieldCheck },
  { id: 'appearance', text: 'مظهر اللوحة', hint: 'فاتح / داكن', icon: Monitor },
];

const PRESETS = ['#116B4D', '#0E7C66', '#1B9A70', '#0F766E', '#1D4ED8', '#7C3AED', '#BE185D', '#C2410C', '#0F172A'];
const ACCENTS = ['#F4C96B', '#F59E0B', '#FB7185', '#38BDF8', '#A3E635', '#FFFFFF'];

export default function SettingsPage() {
  const { data, error, loading, reload } = useApi<S>('/settings', undefined, { live: false });
  const [sp, setSp] = useSearchParams();
  const tab = TABS.some((t) => t.id === sp.get('tab')) ? sp.get('tab')! : 'identity';
  const setTab = (t: string) => setSp({ tab: t }, { replace: true });
  const [app, setApp] = useState<App>({});
  useEffect(() => { if (data?.app) setApp(data.app); }, [data]);
  const needsApp = !['account', 'appearance', 'contact'].includes(tab);

  return (
    <>
      <PageHeader title="الإعدادات" subtitle="كل إعدادات التطبيق في مكان واحد: الهوية، التواصل، الروابط، التشغيل والأمان. التغييرات تُسجَّل في سجل العمليات."
        icon={<SettingsIcon size={22} />} actions={<Button icon={<RefreshCw size={16} />} onClick={reload}>تحديث</Button>} />
      {error && <ErrorBox text={error} />}
      {loading || !data ? <Card><SkeletonRows /></Card> : (
        <div className="split settings-split">
          <nav className="split-nav settings-nav">
            {TABS.map((t) => (
              <button key={t.id} className={'split-item' + (tab === t.id ? ' on' : '')} onClick={() => setTab(t.id)}>
                {tab === t.id && <motion.span layoutId="set-sel" className="split-bg" transition={spring} />}
                <span className="set-ico"><t.icon size={17} /></span>
                <span className="set-txt"><b>{t.text}</b><small>{t.hint}</small></span>
              </button>
            ))}
          </nav>
          <div className="settings-body">
            {!data.app_ready && needsApp && (
              <div className="alert warn"><Database size={18} />
                <div>جدول إعدادات التطبيق غير موجود بعد. شغّل ملف <code dir="ltr">supabase/migrations/20261207200000_app_config.sql</code> في Supabase › SQL Editor ثم اضغط «تحديث».</div>
              </div>
            )}
            <AnimatePresence mode="wait">
              <motion.div key={tab} initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, y: -8 }} transition={{ duration: 0.18 }}>
                {tab === 'identity' && <Identity app={app} setApp={setApp} logo={data.logo_url} ready={data.app_ready} onSaved={reload} />}
                {tab === 'contact' && <Contact c={data.contact ?? {}} app={app} setApp={setApp} ready={data.app_ready} />}
                {tab === 'links' && <Links app={app} setApp={setApp} ready={data.app_ready} />}
                {tab === 'updates' && <Updates app={app} setApp={setApp} ready={data.app_ready} />}
                {tab === 'operation' && <Operation app={app} setApp={setApp} ready={data.app_ready} s={data} />}
                {tab === 'announce' && <Announce app={app} setApp={setApp} ready={data.app_ready} />}
                {tab === 'account' && <Account s={data} />}
                {tab === 'appearance' && <Appearance />}
              </motion.div>
            </AnimatePresence>
            {data.app?.updated_at && needsApp && <p className="muted tiny">آخر تعديل لإعدادات التطبيق: {fmtDate(String(data.app.updated_at))}</p>}
          </div>
        </div>
      )}
    </>
  );
}

// ------------------------------------------------------------------ helpers
type TabProps = { app: App; setApp: (a: App) => void; ready: boolean };
const str = (v: unknown) => (v === null || v === undefined ? '' : String(v));

function useSaveApp(keys: string[], app: App) {
  const { run, busy } = useAction();
  // Numbers are sent as numbers; a missing value is left unchanged by the server.
  return { busy, save: () => run('/settings/app', Object.fromEntries(keys.filter((k) => app[k] !== undefined).map((k) => [k, app[k] ?? '']))) };
}

function TextField({ app, setApp, k, label, icon, ltr, placeholder, max, area, hint }: TabProps & {
  k: string; label: string; icon?: ReactNode; ltr?: boolean; placeholder?: string; max?: number; area?: boolean; hint?: string;
}) {
  const props = {
    dir: ltr ? 'ltr' : undefined, value: str(app[k]), placeholder, maxLength: max,
    onChange: (e: { target: { value: string } }) => setApp({ ...app, [k]: e.target.value }),
  };
  return (
    <Field label={label} hint={hint}>
      {area ? <textarea rows={3} {...props} /> : icon ? <div className="input-icon slim">{icon}<input {...props} /></div> : <input {...props} />}
    </Field>
  );
}

function Switch({ app, setApp, k, title, desc, icon: Icon, danger }: TabProps & { k: string; title: string; desc: string; icon: ComponentType<{ size?: number }>; danger?: boolean }) {
  const on = !!app[k];
  return (
    <div className={'setting' + (danger && on ? ' warn' : '')}>
      <span className="setting-icon"><Icon size={20} /></span>
      <div className="grow"><b>{title}</b><small className="muted">{desc}</small></div>
      <Toggle checked={on} onChange={(v) => setApp({ ...app, [k]: v })} />
    </div>
  );
}

function SaveBar({ busy, onSave, disabled, note }: { busy: boolean; onSave: () => void; disabled?: boolean; note?: ReactNode }) {
  return (
    <div className="save-bar">
      <small className="muted">{note ?? 'تظهر التغييرات في التطبيق مباشرة بعد الحفظ.'}</small>
      <Button variant="primary" loading={busy} disabled={disabled} onClick={onSave}>حفظ التغييرات</Button>
    </div>
  );
}

// ------------------------------------------------------------------ identity
function Identity({ app, setApp, logo, ready, onSaved }: TabProps & { logo: string | null; onSaved: () => void }) {
  const keys = ['app_name_ar', 'app_name_en', 'tagline_ar', 'tagline_en', 'primary_color', 'accent_color', 'default_language'];
  const { busy, save } = useSaveApp(keys, app);
  const { brand, preview, refresh } = useBrand();
  const toast = useToast();
  const fileRef = useRef<HTMLInputElement>(null);
  const [uploading, setUploading] = useState(false);
  const [logoUrl, setLogoUrl] = useState(logo);
  const primary = str(app.primary_color) || DEFAULT_BRAND.primary;
  const accent = str(app.accent_color) || DEFAULT_BRAND.accent;

  // Live preview of the colors and name on the whole dashboard while editing; restore if left unsaved.
  const saved = useRef(brand);
  useEffect(() => () => { preview(saved.current); }, [preview]);
  useEffect(() => {
    if (/^#[0-9a-f]{6}$/i.test(primary) && /^#[0-9a-f]{6}$/i.test(accent)) preview({ primary, accent, name: str(app.app_name_ar) || brand.name });
  }, [primary, accent, app.app_name_ar]); // eslint-disable-line react-hooks/exhaustive-deps

  const onFile = async (f?: File) => {
    if (!f) return;
    if (!['image/png', 'image/jpeg', 'image/webp'].includes(f.type)) return toast('اختر صورة PNG أو JPG أو WEBP.', false);
    if (f.size > 1024 * 1024) return toast('حجم الشعار يجب ألا يتجاوز 1 ميجابايت.', false);
    const data = await new Promise<string>((res) => { const r = new FileReader(); r.onload = () => res(String(r.result)); r.readAsDataURL(f); });
    setUploading(true);
    try {
      const r = await api.post<{ message: string; result: { logo_url: string } }>('/settings/logo', { data });
      setLogoUrl(r.result.logo_url);
      toast(r.message);
      await refresh();
      saved.current = { ...saved.current, logo_url: r.result.logo_url };
    } catch (e) { toast((e as Error).message, false); }
    finally { setUploading(false); if (fileRef.current) fileRef.current.value = ''; }
  };
  const removeLogo = async () => {
    setUploading(true);
    try { const r = await api.post('/settings/logo/remove'); setLogoUrl(null); toast(r.message); await refresh(); saved.current = { ...saved.current, logo_url: null }; }
    catch (e) { toast((e as Error).message, false); }
    finally { setUploading(false); }
  };
  const doSave = async () => {
    if (await save()) { await refresh(); saved.current = { ...saved.current, primary, accent, name: str(app.app_name_ar) }; onSaved(); }
  };

  const p = { app, setApp, ready };
  return (
    <div className="identity-grid">
      <div className="stack">
        <Card title="الشعار" icon={<Upload size={17} />}>
          <div className="logo-uploader">
            <div className="logo-preview" style={{ background: logoUrl ? '#fff' : `linear-gradient(140deg, ${primary}, ${primary}cc)` }}>
              {logoUrl ? <img src={logoUrl} alt="الشعار" /> : <span style={{ color: accent }}>{(str(app.app_name_ar) || 'ف')[0]}</span>}
            </div>
            <div className="stack-sm grow">
              <div><b>شعار التطبيق</b><small className="muted block">يظهر في التطبيق وفي لوحة التحكم وأيقونة المتصفح. PNG أو JPG أو WEBP، مربع، حتى 1 ميجابايت (يُفضّل 512×512).</small></div>
              <div className="row-gap">
                <input ref={fileRef} type="file" accept="image/png,image/jpeg,image/webp" hidden onChange={(e) => onFile(e.target.files?.[0])} />
                <Button variant="primary" icon={<Upload size={16} />} loading={uploading} disabled={!ready} onClick={() => fileRef.current?.click()}>{logoUrl ? 'تغيير الشعار' : 'رفع شعار'}</Button>
                {logoUrl && <Button variant="ghost" icon={<Trash2 size={16} />} disabled={uploading} onClick={removeLogo}>إزالة</Button>}
              </div>
            </div>
          </div>
        </Card>

        <Card title="الاسم والوصف" icon={<Languages size={17} />}>
          <div className="grid-2f">
            <TextField {...p} k="app_name_ar" label="اسم التطبيق (عربي)" max={40} />
            <TextField {...p} k="app_name_en" label="App name (English)" ltr max={40} />
            <TextField {...p} k="tagline_ar" label="الشعار النصي / الوصف المختصر" max={120} placeholder="فائض دوائك… حياة لغيرك" />
            <TextField {...p} k="tagline_en" label="Tagline (English)" ltr max={120} placeholder="Your spare medicine, someone's life" />
          </div>
          <div className="top-gap">
            <Field label="لغة التطبيق الافتراضية">
              <Segmented id="lang" value={str(app.default_language) || 'ar'} onChange={(v) => setApp({ ...app, default_language: v })}
                items={[{ value: 'ar', text: 'العربية' }, { value: 'en', text: 'English' }]} />
            </Field>
          </div>
        </Card>

        <Card title="الألوان" icon={<Palette size={17} />}>
          <div className="grid-2f">
            <ColorField label="اللون الأساسي" hint="لون الأزرار والعناوين والقائمة في التطبيق ولوحة التحكم." value={primary} presets={PRESETS}
              onChange={(v) => setApp({ ...app, primary_color: v })} />
            <ColorField label="اللون الثانوي (المميز)" hint="للتمييز: الشارات والإبرازات." value={accent} presets={ACCENTS}
              onChange={(v) => setApp({ ...app, accent_color: v })} />
          </div>
          <button type="button" className="link tiny" onClick={() => setApp({ ...app, primary_color: DEFAULT_BRAND.primary, accent_color: DEFAULT_BRAND.accent })}>
            <Undo2 size={13} /> استعادة ألوان التطبيق الأصلية
          </button>
        </Card>
        <SaveBar busy={busy} onSave={doSave} disabled={!ready} note="لوحة التحكم تعرض الألوان الجديدة الآن كمعاينة؛ احفظ لتطبيقها." />
      </div>

      <PhonePreview app={app} logo={logoUrl} primary={primary} accent={accent} />
    </div>
  );
}

function ColorField({ label, hint, value, onChange, presets }: { label: string; hint: string; value: string; onChange: (v: string) => void; presets: string[] }) {
  const [text, setText] = useState(value);
  useEffect(() => setText(value), [value]);
  return (
    <Field label={label} hint={hint}>
      <div className="color-field">
        <label className="color-swatch" style={{ background: value }}>
          <input type="color" value={/^#[0-9a-f]{6}$/i.test(value) ? value : '#000000'} onChange={(e) => onChange(e.target.value.toUpperCase())} />
        </label>
        <input dir="ltr" value={text} maxLength={7} onChange={(e) => {
          const v = e.target.value.startsWith('#') ? e.target.value : '#' + e.target.value;
          setText(v);
          if (/^#[0-9a-f]{6}$/i.test(v)) onChange(v.toUpperCase());
        }} />
      </div>
      <div className="presets">
        {presets.map((c) => (
          <button key={c} type="button" className={'preset' + (c.toLowerCase() === value.toLowerCase() ? ' on' : '')} style={{ background: c }} onClick={() => onChange(c)} aria-label={c} />
        ))}
      </div>
    </Field>
  );
}

function PhonePreview({ app, logo, primary, accent }: { app: App; logo: string | null; primary: string; accent: string }) {
  const name = str(app.app_name_ar) || 'حياة لغيرك';
  const tone = str(app.announcement_tone) || 'info';
  return (
    <div className="phone-wrap">
      <div className="muted tiny center">معاينة تقريبية للتطبيق</div>
      <div className="phone" style={{ ['--p' as string]: primary, ['--a' as string]: accent }}>
        <div className="phone-notch" />
        <div className="phone-head">
          <span className="phone-logo" style={{ background: logo ? '#fff' : accent }}>{logo ? <img src={logo} alt="" /> : <b style={{ color: primary }}>{name[0]}</b>}</span>
          <div><b>{name}</b><small>{str(app.tagline_ar) || 'مرحبًا بك'}</small></div>
        </div>
        {!!app.announcement_enabled && str(app.announcement_ar) && <div className={'phone-banner t-' + toneMap[tone]}>{str(app.announcement_ar)}</div>}
        {!!app.maintenance_mode && <div className="phone-banner t-amber">وضع الصيانة مفعّل</div>}
        <div className="phone-body">
          <div className="phone-card hero-c"><small>الأدوية المتاحة</small><b>128</b></div>
          <div className="phone-row">
            <div className="phone-card"><HeartHandshake size={18} /><small>تبرّع بدواء</small></div>
            <div className="phone-card"><ClipboardList size={18} /><small>اطلب دواء</small></div>
          </div>
          <div className="phone-btn">ابدأ الآن</div>
          <div className="phone-chip">متاح قريب منك</div>
        </div>
        <div className="phone-tabs"><i className="on" /><i /><i /><i /></div>
      </div>
    </div>
  );
}
const toneMap: Record<string, string> = { info: 'blue', success: 'green', warning: 'amber', danger: 'red' };

// ------------------------------------------------------------------ contact
function Contact({ c, app, setApp, ready }: TabProps & { c: Record<string, string | null> }) {
  const [f, setF] = useState(c);
  const [busy, setBusy] = useState(false);
  const toast = useToast();
  const fields: [string, string, ComponentType<{ size?: number }>, boolean, string?][] = [
    ['email', 'البريد الإلكتروني للدعم', Mail, true, 'support@example.com'],
    ['phone', 'رقم الهاتف', Phone, true, '+20 100 000 0000'],
    ['whatsapp', 'رقم واتساب', MessageCircle, true, '+20 100 000 0000'],
    ['website', 'الموقع الإلكتروني', Globe, true, 'https://'],
    ['facebook', 'صفحة فيسبوك', ThumbsUp, true, 'https://facebook.com/...'],
    ['address_ar', 'العنوان (عربي)', MapPin, false],
    ['address_en', 'Address (English)', MapPin, true],
    ['working_hours_ar', 'مواعيد العمل (عربي)', Clock, false, 'يوميًا من 9 ص إلى 5 م'],
    ['working_hours_en', 'Working hours (English)', Clock, true, 'Daily 9 AM – 5 PM'],
  ];
  const submit = async () => {
    setBusy(true);
    try {
      const r = await api.post('/content/contact', f);
      if (ready) await api.post('/settings/app', { hotline: app.hotline ?? '' });
      toast(r.message);
    } catch (e) { toast((e as Error).message, false); }
    finally { setBusy(false); }
  };
  return (
    <div className="stack">
      <Card title="بيانات تواصل معنا" icon={<Phone size={17} />}>
        <p className="muted tiny no-top">تظهر في صفحة «تواصل معنا» داخل التطبيق، وتُستخدم في أزرار الاتصال وواتساب والبريد.</p>
        <div className="grid-2f">
          {fields.map(([k, l, I, ltr, ph]) => (
            <Field key={k} label={l}>
              <div className="input-icon slim"><I size={16} /><input dir={ltr ? 'ltr' : undefined} placeholder={ph} value={f[k] ?? ''} onChange={(e) => setF({ ...f, [k]: e.target.value })} /></div>
            </Field>
          ))}
          <TextField app={app} setApp={setApp} ready={ready} k="hotline" label="الخط الساخن / رقم مختصر" icon={<PhoneCall size={16} />} ltr placeholder="19XXX" />
        </div>
      </Card>
      <SaveBar busy={busy} onSave={submit} />
    </div>
  );
}

// ------------------------------------------------------------------ links
function Links({ app, setApp, ready }: TabProps) {
  const keys = ['android_url', 'ios_url', 'instagram', 'twitter', 'tiktok', 'youtube', 'linkedin', 'telegram', 'share_message_ar', 'share_message_en'];
  const { busy, save } = useSaveApp(keys, app);
  const p = { app, setApp, ready };
  return (
    <div className="stack">
      <Card title="روابط تحميل التطبيق" icon={<Store size={17} />}>
        <div className="grid-2f">
          <TextField {...p} k="android_url" label="Google Play" icon={<Store size={16} />} ltr placeholder="https://play.google.com/store/apps/details?id=..." />
          <TextField {...p} k="ios_url" label="App Store" icon={<Apple size={16} />} ltr placeholder="https://apps.apple.com/app/..." />
        </div>
      </Card>
      <Card title="الشبكات الاجتماعية" icon={<Share2 size={17} />}>
        <p className="muted tiny no-top">فيسبوك والموقع الإلكتروني في تبويب «أرقام التواصل والبريد». اترك الحقل فارغًا لإخفاء الأيقونة من التطبيق.</p>
        <div className="grid-2f">
          <TextField {...p} k="instagram" label="Instagram" icon={<Camera size={16} />} ltr placeholder="https://instagram.com/..." />
          <TextField {...p} k="twitter" label="X (Twitter)" icon={<AtSign size={16} />} ltr placeholder="https://x.com/..." />
          <TextField {...p} k="tiktok" label="TikTok" icon={<Music2 size={16} />} ltr placeholder="https://tiktok.com/@..." />
          <TextField {...p} k="youtube" label="YouTube" icon={<PlayCircle size={16} />} ltr placeholder="https://youtube.com/@..." />
          <TextField {...p} k="linkedin" label="LinkedIn" icon={<Briefcase size={16} />} ltr placeholder="https://linkedin.com/company/..." />
          <TextField {...p} k="telegram" label="Telegram" icon={<Send size={16} />} ltr placeholder="https://t.me/..." />
        </div>
      </Card>
      <Card title="رسالة مشاركة التطبيق" icon={<Share2 size={17} />}>
        <div className="grid-2f">
          <TextField {...p} k="share_message_ar" label="الرسالة (عربي)" area max={500} placeholder="حمّل تطبيق حياة لغيرك وساعد غيرك بدوائك الفائض: ..." />
          <TextField {...p} k="share_message_en" label="Message (English)" area ltr max={500} />
        </div>
      </Card>
      <SaveBar busy={busy} onSave={save} disabled={!ready} />
    </div>
  );
}

// ------------------------------------------------------------------ updates
function Updates({ app, setApp, ready }: TabProps) {
  const keys = ['latest_version', 'min_version', 'force_update', 'update_message_ar', 'update_message_en'];
  const { busy, save } = useSaveApp(keys, app);
  const p = { app, setApp, ready };
  return (
    <div className="stack">
      <Card title="الإصدارات" icon={<Smartphone size={17} />}>
        <div className="grid-2f">
          <TextField {...p} k="latest_version" label="أحدث إصدار متاح" ltr placeholder="1.0.0" hint="يُعرض للمستخدم اقتراح بالتحديث إن كان إصداره أقدم." />
          <TextField {...p} k="min_version" label="أقل إصدار مسموح" ltr placeholder="1.0.0" hint="الإصدارات الأقدم منه تُلزم بالتحديث." />
        </div>
        <div className="top-gap">
          <Switch {...p} k="force_update" icon={AlertTriangle} danger title="إلزام كل المستخدمين بالتحديث" desc="يمنع استخدام التطبيق حتى يتم التحديث لأحدث إصدار." />
        </div>
      </Card>
      <Card title="رسالة التحديث" icon={<InfoIcon size={17} />}>
        <div className="grid-2f">
          <TextField {...p} k="update_message_ar" label="الرسالة (عربي)" area max={300} placeholder="يتوفر إصدار جديد بمزايا وتحسينات، حدّث الآن." />
          <TextField {...p} k="update_message_en" label="Message (English)" area ltr max={300} />
        </div>
      </Card>
      <SaveBar busy={busy} onSave={save} disabled={!ready} />
    </div>
  );
}

// ------------------------------------------------------------------ operation
function Operation({ app, setApp, ready, s }: TabProps & { s: S }) {
  const keys = ['maintenance_mode', 'maintenance_message_ar', 'maintenance_message_en', 'registration_enabled', 'donations_enabled', 'requests_enabled',
    'dark_mode_enabled', 'large_text_enabled', 'avg_box_value_egp'];
  const { busy, save } = useSaveApp(keys, app);
  const p = { app, setApp, ready };
  return (
    <div className="stack">
      <Card title="وضع الصيانة" icon={<Wrench size={17} />}>
        <Switch {...p} k="maintenance_mode" icon={Wrench} danger title="تفعيل وضع الصيانة" desc="يُغلق التطبيق مؤقتًا لكل المستخدمين ويعرض رسالة الصيانة." />
        <div className="grid-2f top-gap">
          <TextField {...p} k="maintenance_message_ar" label="رسالة الصيانة (عربي)" area max={500} placeholder="نقوم ببعض التحسينات، نعود خلال ساعة." />
          <TextField {...p} k="maintenance_message_en" label="Maintenance message (English)" area ltr max={500} />
        </div>
      </Card>
      <Card title="الخدمات" icon={<CheckCircle2 size={17} />}>
        <div className="stack-sm">
          <Switch {...p} k="registration_enabled" icon={UserPlus} title="استقبال حسابات جديدة" desc="عند الإيقاف لا يمكن إنشاء حسابات جديدة من التطبيق." />
          <Switch {...p} k="donations_enabled" icon={HeartHandshake} title="استقبال تبرعات جديدة" desc="عند الإيقاف يختفي زر «تبرّع بدواء» مؤقتًا." />
          <Switch {...p} k="requests_enabled" icon={ClipboardList} title="استقبال طلبات أدوية جديدة" desc="عند الإيقاف يختفي زر «اطلب دواء» مؤقتًا." />
        </div>
      </Card>
      <Card title="سهولة الاستخدام" icon={<Moon size={17} />}>
        {app.dark_mode_enabled === undefined ? (
          <ErrorBox text="شغّل ملف supabase/migrations/20261207400000_engagement.sql لتفعيل هذه الإعدادات." />
        ) : (
          <div className="stack-sm">
            <Switch {...p} k="dark_mode_enabled" icon={Moon} title="السماح بالوضع الليلي" desc="عند الإيقاف يظهر التطبيق بالوضع الفاتح لكل المستخدمين ويختفي اختيار المظهر." />
            <Switch {...p} k="large_text_enabled" icon={Languages} title="السماح بتكبير الخط" desc="يظهر في الإعدادات اختيار «حجم الخط» (عادي / كبير / كبير جدًا) لكبار السن." />
            <Field label="متوسط سعر علبة الدواء (ج.م)" hint="يُستخدم لحساب «القيمة التقريبية التي وفّرها» المتبرع في صفحة «أثرك».">
              <input type="number" min={0} max={100000} dir="ltr" value={Number(app.avg_box_value_egp ?? 0)}
                onChange={(e) => setApp({ ...app, avg_box_value_egp: Math.max(0, Math.min(100000, Number(e.target.value) || 0)) })} />
            </Field>
          </div>
        )}
      </Card>
      <SaveBar busy={busy} onSave={save} disabled={!ready} />
      <PlatformRules s={s} show="dispensing" />
    </div>
  );
}

/** platform_settings (dispensing + admin MFA) — saved together with a reason, as before. */
function PlatformRules({ s, show }: { s: S; show: 'dispensing' | 'mfa' }) {
  const { run, busy } = useAction();
  const [dispensing, setDispensing] = useState(s.settings.dispensing_enabled);
  const [mfa, setMfa] = useState(s.settings.require_admin_mfa);
  const [reason, setReason] = useState('');
  const aal2 = s.aal === 'aal2';
  const changed = dispensing !== s.settings.dispensing_enabled || mfa !== s.settings.require_admin_mfa;
  return (
    <Card title={show === 'dispensing' ? 'قواعد المنصة' : 'سياسة أمان المديرين'} icon={show === 'dispensing' ? <Pill size={17} /> : <ShieldCheck size={17} />}>
      <form className="stack" onSubmit={async (e) => {
        e.preventDefault();
        if (await run('/settings', { dispensing_enabled: dispensing, require_admin_mfa: mfa, reason })) setReason('');
      }}>
        {show === 'dispensing' ? (
          <div className="setting">
            <span className="setting-icon"><Pill size={20} /></span>
            <div className="grow"><b>تفعيل صرف الأدوية</b><small className="muted">يسمح للصيدليات بتحويل الطلب إلى «تم الصرف» والتبرع إلى «تم صرفه».</small></div>
            <Toggle checked={dispensing} onChange={setDispensing} />
          </div>
        ) : (
          <div className="setting">
            <span className="setting-icon"><ShieldCheck size={20} /></span>
            <div className="grow"><b>إلزام المديرين بالتحقق بخطوتين</b>
              <small className="muted">{aal2 ? 'كل مدير سيُطلب منه رمز من تطبيق المصادقة عند الدخول.' : 'لتغيير هذا الخيار يجب أن تكون جلستك موثّقة بخطوتين أولًا.'}</small></div>
            <Toggle checked={mfa} onChange={setMfa} disabled={!aal2} />
          </div>
        )}
        <AnimatePresence>
          {changed && (
            <motion.div initial={{ opacity: 0, height: 0 }} animate={{ opacity: 1, height: 'auto' }} exit={{ opacity: 0, height: 0 }}>
              <Field label="سبب التغيير (يُسجَّل في السجل)"><input required minLength={3} maxLength={500} value={reason} onChange={(e) => setReason(e.target.value)} /></Field>
            </motion.div>
          )}
        </AnimatePresence>
        <div className="row-between">
          <small className="muted">آخر تحديث: {fmtDate(s.settings.updated_at)}</small>
          <Button variant="primary" loading={busy} disabled={!changed}>حفظ</Button>
        </div>
      </form>
    </Card>
  );
}

// ------------------------------------------------------------------ announcement
function Announce({ app, setApp, ready }: TabProps) {
  const keys = ['announcement_enabled', 'announcement_tone', 'announcement_ar', 'announcement_en', 'announcement_url'];
  const { busy, save } = useSaveApp(keys, app);
  const p = { app, setApp, ready };
  const tone = str(app.announcement_tone) || 'info';
  const TONES = useMemo(() => [
    { value: 'info', text: 'معلومة' }, { value: 'success', text: 'خبر سار' }, { value: 'warning', text: 'تنبيه' }, { value: 'danger', text: 'هام جدًا' },
  ], []);
  return (
    <div className="stack">
      <Card title="شريط الإعلان" icon={<Megaphone size={17} />}>
        <Switch {...p} k="announcement_enabled" icon={Megaphone} title="إظهار الإعلان في التطبيق" desc="شريط أعلى الشاشة الرئيسية لكل المستخدمين." />
        <div className="top-gap">
          <Field label="نوع الإعلان"><Segmented id="tone" value={tone} onChange={(v) => setApp({ ...app, announcement_tone: v })} items={TONES} /></Field>
        </div>
        <div className="grid-2f top-gap">
          <TextField {...p} k="announcement_ar" label="نص الإعلان (عربي)" area max={300} placeholder="حملة تبرع بالأدوية هذا الأسبوع في كل الصيدليات الشريكة." />
          <TextField {...p} k="announcement_en" label="Announcement (English)" area ltr max={300} />
          <TextField {...p} k="announcement_url" label="رابط «اعرف المزيد» (اختياري)" icon={<Link2 size={16} />} ltr placeholder="https://" />
        </div>
        <div className="top-gap">
          <span className="field-label">المعاينة</span>
          <div className={'announce-preview t-' + toneMap[tone] + (app.announcement_enabled ? '' : ' off')}>
            <Megaphone size={18} /><span>{str(app.announcement_ar) || 'نص الإعلان يظهر هنا'}</span>
            {str(app.announcement_url) && <u>اعرف المزيد</u>}
          </div>
        </div>
      </Card>
      <SaveBar busy={busy} onSave={save} disabled={!ready} />
    </div>
  );
}

// ------------------------------------------------------------------ account
function Account({ s }: { s: S }) {
  const { session, setSession } = useSession();
  const aal2 = s.aal === 'aal2';
  return (
    <div className="stack">
      <Card title="حسابي" icon={<UserCircle size={17} />}>
        <div className="profile-hero small"><Avatar name={session?.user.name} size={52} /><div><b>{session?.user.name}</b><small className="muted block" dir="ltr">{s.email}</small></div></div>
        <Info rows={[
          ['الدور', <Badge t="red">مدير النظام</Badge>],
          ['التحقق بخطوتين', s.mfa_enrolled ? <Badge t="green">مُعدّ</Badge> : <Badge t="amber">غير مُعدّ</Badge>],
          ['الجلسة الحالية', aal2 ? <Badge t="green">موثّقة بخطوتين</Badge> : <Badge t="gray">كلمة مرور فقط</Badge>],
          ['تنتهي الجلسة', 'عند تسجيل الخروج أو إغلاق المتصفح'],
        ]} />
        {!aal2 && session && (
          <div className="top-gap">
            <Button icon={<KeyRound size={16} />} onClick={() => setSession({ ...session, mfa_required: true, aal: 'aal1' })}>إعداد / تأكيد التحقق بخطوتين</Button>
          </div>
        )}
        <p className="muted tiny">لتغيير كلمة المرور استخدم «نسيت كلمة المرور» في التطبيق، أو من لوحة Supabase.</p>
      </Card>
      <PlatformRules s={s} show="mfa" />
    </div>
  );
}

function Appearance() {
  const { theme, toggle } = useTheme();
  const { brand } = useBrand();
  return (
    <Card title="مظهر لوحة التحكم" icon={<Moon size={17} />}>
      <div className="stack-sm">
        <div className="setting">
          <span className="setting-icon"><Moon size={20} /></span>
          <div className="grow"><b>الوضع الداكن</b><small className="muted">يُحفظ على هذا الجهاز فقط.</small></div>
          <Toggle checked={theme === 'dark'} onChange={toggle} />
        </div>
        <div className="setting">
          <span className="setting-icon" style={{ background: brand.primary, color: '#fff' }}><Palette size={20} /></span>
          <div className="grow"><b>ألوان اللوحة</b><small className="muted">تتبع لون التطبيق الأساسي تلقائيًا ({brand.primary}). غيّره من «هوية التطبيق».</small></div>
        </div>
        <div className="setting">
          <span className="setting-icon"><Languages size={20} /></span>
          <div className="grow"><b>الخط</b><small className="muted">Tajawal — نفس الخط في كل صفحات اللوحة.</small></div>
        </div>
      </div>
    </Card>
  );
}
