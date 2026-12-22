import { useEffect, useState } from 'react';
import { AnimatePresence, motion } from 'framer-motion';
import { FileText, HelpCircle, BookOpen, Phone, Plus, Pencil, Trash2, Eye, EyeOff } from 'lucide-react';
import { useApi } from '../lib/hooks';
import { useAction } from '../lib/session';
import { label } from '../lib/labels';
import { fmtDate } from '../lib/format';
import { Badge, Button, Card, Empty, ErrorBox, Field, Modal, PageHeader, Segmented, SkeletonRows, Toggle, spring } from '../components/ui';

type Page = { slug: string; title_ar: string; title_en: string; body_ar: string; body_en: string; updated_at: string };
type Help = { id: string; kind: 'faq' | 'guide'; title_ar: string; body_ar: string; title_en: string; body_en: string; sort_order: number; published: boolean };
type Contact = Record<string, string | null>;
const SLUGS = ['about_us', 'about_app', 'team', 'transparency', 'donation_policy', 'privacy', 'security', 'terms', 'medical'];

export default function Content() {
  const { data, error, loading } = useApi<{ pages: Page[]; help: Help[]; contact: Contact | null }>('/content', undefined, { live: false });
  const [tab, setTab] = useState('pages');
  return (
    <>
      <PageHeader title="محتوى التطبيق" subtitle="الصفحات التعريفية، الأسئلة الشائعة، دليل الاستخدام وبيانات التواصل — تظهر في التطبيق فورًا." icon={<FileText size={22} />} />
      <div className="toolbar">
        <Segmented id="ct" value={tab} onChange={setTab} items={[
          { value: 'pages', text: 'الصفحات' }, { value: 'faq', text: 'الأسئلة الشائعة' }, { value: 'guide', text: 'دليل التطبيق' }, { value: 'contact', text: 'تواصل معنا' },
        ]} />
      </div>
      {error && <ErrorBox text={error} />}
      {loading || !data ? <Card><SkeletonRows /></Card> : (
        <AnimatePresence mode="wait">
          <motion.div key={tab} initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, y: -10 }} transition={{ duration: 0.2 }}>
            {tab === 'pages' && <Pages pages={data.pages} />}
            {(tab === 'faq' || tab === 'guide') && <HelpList kind={tab} items={data.help.filter((h) => h.kind === tab)} />}
            {tab === 'contact' && <ContactForm c={data.contact ?? {}} />}
          </motion.div>
        </AnimatePresence>
      )}
    </>
  );
}

function Pages({ pages }: { pages: Page[] }) {
  const [slug, setSlug] = useState(SLUGS[0]);
  const page = pages.find((p) => p.slug === slug);
  const [f, setF] = useState<Partial<Page>>({});
  const [lang, setLang] = useState<'ar' | 'en'>('ar');
  const { run, busy } = useAction();
  useEffect(() => setF(page ?? { slug, title_ar: label('page_slug', slug), title_en: '', body_ar: '', body_en: '' }), [slug, page]);
  return (
    <div className="split">
      <div className="split-nav">
        {SLUGS.map((s) => (
          <button key={s} className={'split-item' + (slug === s ? ' on' : '')} onClick={() => setSlug(s)}>
            {slug === s && <motion.span layoutId="page-sel" className="split-bg" transition={spring} />}
            <FileText size={16} /><span>{label('page_slug', s)}</span>
            {!pages.find((p) => p.slug === s)?.body_ar && <small className="muted">فارغة</small>}
          </button>
        ))}
      </div>
      <Card title={label('page_slug', slug)} actions={<Segmented id="pl" value={lang} onChange={(v) => setLang(v as 'ar' | 'en')} items={[{ value: 'ar', text: 'العربية' }, { value: 'en', text: 'English' }]} />}>
        <form className="stack" onSubmit={(e) => { e.preventDefault(); run('/content/page', { ...f, slug }); }}>
          {lang === 'ar' ? (
            <>
              <Field label="العنوان"><input required minLength={2} maxLength={120} value={f.title_ar ?? ''} onChange={(e) => setF({ ...f, title_ar: e.target.value })} /></Field>
              <Field label="المحتوى"><textarea rows={14} maxLength={20000} value={f.body_ar ?? ''} onChange={(e) => setF({ ...f, body_ar: e.target.value })} /></Field>
            </>
          ) : (
            <>
              <Field label="Title"><input dir="ltr" maxLength={120} value={f.title_en ?? ''} onChange={(e) => setF({ ...f, title_en: e.target.value })} /></Field>
              <Field label="Content"><textarea dir="ltr" rows={14} maxLength={20000} value={f.body_en ?? ''} onChange={(e) => setF({ ...f, body_en: e.target.value })} /></Field>
            </>
          )}
          <div className="row-between">
            <small className="muted">{page ? 'آخر تحديث: ' + fmtDate(page.updated_at) : 'لم تُنشأ بعد'}</small>
            <Button variant="primary" loading={busy}>حفظ الصفحة</Button>
          </div>
        </form>
      </Card>
    </div>
  );
}

function HelpList({ kind, items }: { kind: 'faq' | 'guide'; items: Help[] }) {
  const [edit, setEdit] = useState<Partial<Help> | null>(null);
  const [del, setDel] = useState<Help | null>(null);
  const { run, busy } = useAction();
  const Icon = kind === 'faq' ? HelpCircle : BookOpen;
  return (
    <>
      <div className="row-between bottom-gap">
        <span className="muted">{items.length} عنصر · يظهر بالترتيب في التطبيق</span>
        <Button variant="primary" icon={<Plus size={16} />} onClick={() => setEdit({ kind, published: true, sort_order: (items.at(-1)?.sort_order ?? 0) + 10 })}>إضافة</Button>
      </div>
      {!items.length ? <Card><Empty text="لا توجد عناصر بعد" icon={<Icon size={26} />} /></Card> : (
        <motion.div className="cards-list" layout>
          <AnimatePresence>
            {items.map((h, i) => (
              <motion.article key={h.id} layout className={'msg-card' + (h.published ? '' : ' dim')} initial={{ opacity: 0, y: 12 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, scale: 0.95 }} transition={{ ...spring, delay: i * 0.03 }}>
                <div className="msg-head">
                  <span className="q-icon t-green"><Icon size={16} /></span>
                  <div className="grow"><b>{h.title_ar}</b>{h.title_en && <small className="muted" dir="ltr">{h.title_en}</small>}</div>
                  {!h.published && <Badge t="gray">مخفي</Badge>}
                  <button className="icon-btn" aria-label="تعديل" onClick={() => setEdit(h)}><Pencil size={16} /></button>
                  <button className="icon-btn danger" aria-label="حذف" onClick={() => setDel(h)}><Trash2 size={16} /></button>
                </div>
                <p className="msg-body clamp">{h.body_ar}</p>
              </motion.article>
            ))}
          </AnimatePresence>
        </motion.div>
      )}
      <Modal open={!!edit} onClose={() => setEdit(null)} title={edit?.id ? 'تعديل' : 'إضافة'}>
        {edit && (
          <form className="stack" onSubmit={async (e) => { e.preventDefault(); if (await run('/content/help', { ...edit, kind })) setEdit(null); }}>
            <Field label="العنوان (عربي)"><input required minLength={2} maxLength={200} value={edit.title_ar ?? ''} onChange={(e) => setEdit({ ...edit, title_ar: e.target.value })} /></Field>
            <Field label="المحتوى (عربي)"><textarea required rows={4} maxLength={4000} value={edit.body_ar ?? ''} onChange={(e) => setEdit({ ...edit, body_ar: e.target.value })} /></Field>
            <Field label="Title (English)"><input dir="ltr" maxLength={200} value={edit.title_en ?? ''} onChange={(e) => setEdit({ ...edit, title_en: e.target.value })} /></Field>
            <Field label="Content (English)"><textarea dir="ltr" rows={3} maxLength={4000} value={edit.body_en ?? ''} onChange={(e) => setEdit({ ...edit, body_en: e.target.value })} /></Field>
            <div className="grid-2f">
              <Field label="الترتيب"><input type="number" min={0} max={10000} value={edit.sort_order ?? 0} onChange={(e) => setEdit({ ...edit, sort_order: Number(e.target.value) })} /></Field>
              <div className="field"><span className="field-label">{edit.published ? <><Eye size={14} /> ظاهر في التطبيق</> : <><EyeOff size={14} /> مخفي</>}</span>
                <Toggle checked={!!edit.published} onChange={(published) => setEdit({ ...edit, published })} /></div>
            </div>
            <Button variant="primary" loading={busy}>حفظ</Button>
          </form>
        )}
      </Modal>
      <Modal open={!!del} onClose={() => setDel(null)} title="حذف العنصر">
        <div className="stack">
          <p>هل تريد حذف «{del?.title_ar}» نهائيًا؟</p>
          <Button variant="danger" loading={busy} onClick={async () => { if (del && await run(`/content/help/${del.id}/delete`)) setDel(null); }}>حذف</Button>
        </div>
      </Modal>
    </>
  );
}

const CONTACT_FIELDS: [string, string, boolean][] = [
  ['email', 'البريد الإلكتروني', true], ['phone', 'الهاتف', true], ['whatsapp', 'واتساب', true],
  ['website', 'الموقع (https://)', true], ['facebook', 'فيسبوك (https://)', true],
  ['address_ar', 'العنوان (عربي)', false], ['address_en', 'Address (English)', true],
  ['working_hours_ar', 'مواعيد العمل (عربي)', false], ['working_hours_en', 'Working hours (English)', true],
];

function ContactForm({ c }: { c: Contact }) {
  const [f, setF] = useState<Contact>(c);
  const { run, busy } = useAction();
  return (
    <Card title="بيانات تواصل معنا" icon={<Phone size={17} />}>
      <form className="stack" onSubmit={(e) => { e.preventDefault(); run('/content/contact', f); }}>
        <div className="grid-2f">
          {CONTACT_FIELDS.map(([k, l, ltr]) => (
            <Field key={k} label={l}><input dir={ltr ? 'ltr' : undefined} value={f[k] ?? ''} onChange={(e) => setF({ ...f, [k]: e.target.value })} /></Field>
          ))}
        </div>
        <Button variant="primary" loading={busy}>حفظ</Button>
      </form>
    </Card>
  );
}
