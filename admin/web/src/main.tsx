import { StrictMode, Suspense, lazy, type ReactNode } from 'react';
import { createRoot } from 'react-dom/client';
import { HashRouter, Route, Routes } from 'react-router-dom';
import { AnimatePresence, motion, MotionConfig } from 'framer-motion';
import '@fontsource/tajawal/400.css';
import '@fontsource/tajawal/500.css';
import '@fontsource/tajawal/700.css';
import '@fontsource/tajawal/800.css';
import './styles/app.css';
import { initTheme } from './lib/hooks';
import { BrandLogo, BrandProvider, useBrand } from './lib/brand';
import { SessionProvider, ToastProvider, useSession } from './lib/session';
import Layout from './components/Layout';
import Login, { Mfa } from './pages/Login';
import { SkeletonRows } from './components/ui';

// Code splitting: only the shell and the login screen ship in the main bundle;
// every page (and the libraries only it uses, e.g. recharts) loads on first visit.
const named = <K extends string>(load: () => Promise<Record<K, React.ComponentType>>, name: K) =>
  lazy(() => load().then((m) => ({ default: m[name] })));
const Requests = named(() => import('./pages/Requests'), 'Requests');
const Donations = named(() => import('./pages/Donations'), 'Donations');
const Catalog = named(() => import('./pages/Donations'), 'Catalog');
const Users = named(() => import('./pages/Users'), 'Users');
const Reports = named(() => import('./pages/Moderation'), 'Reports');
const Feedback = named(() => import('./pages/Moderation'), 'Feedback');
const Bans = named(() => import('./pages/Moderation'), 'Bans');
const Facilities = lazy(() => import('./pages/Facilities'));
const Content = lazy(() => import('./pages/Content'));
const Audit = lazy(() => import('./pages/Audit'));
const Broadcast = lazy(() => import('./pages/Broadcast'));
const SettingsPage = lazy(() => import('./pages/Settings'));
const Insights = lazy(() => import('./pages/Insights'));
const Campaigns = lazy(() => import('./pages/Campaigns'));
const Operations = lazy(() => import('./pages/Operations'));
const Inventory = lazy(() => import('./pages/Inventory'));
const Overview = lazy(() => import('./pages/Overview'));

const page = (el: ReactNode) => <Suspense fallback={<div className="card card-body"><SkeletonRows rows={6} cols={4} /></div>}>{el}</Suspense>;

initTheme();

function Gate() {
  const { session, ready } = useSession();
  const { brand } = useBrand();
  const needsMfa = !!session && session.mfa_required && session.aal !== 'aal2';
  const view = !ready ? 'boot' : !session ? 'login' : needsMfa ? 'mfa' : 'app';
  return (
    <AnimatePresence mode="wait">
      <motion.div key={view} initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} transition={{ duration: 0.25 }}>
        {view === 'boot' && <div className="boot"><BrandLogo size={58} className="boot-logo" /><span>{brand.name}</span></div>}
        {view === 'login' && <Login />}
        {view === 'mfa' && <Mfa />}
        {view === 'app' && (
          <Routes>
            <Route element={<Layout />}>
              <Route index element={page(<Overview />)} />
              <Route path="operations" element={page(<Operations />)} />
              <Route path="requests" element={page(<Requests />)}><Route path=":id" /></Route>
              <Route path="donations" element={page(<Donations />)}><Route path=":id" /></Route>
              <Route path="catalog" element={page(<Catalog />)} />
              <Route path="inventory" element={page(<Inventory />)} />
              <Route path="campaigns" element={page(<Campaigns />)} />
              <Route path="insights" element={page(<Insights />)} />
              <Route path="users" element={page(<Users />)}><Route path=":id" /></Route>
              <Route path="facilities" element={page(<Facilities />)} />
              <Route path="reports" element={page(<Reports />)} />
              <Route path="feedback" element={page(<Feedback />)} />
              <Route path="bans" element={page(<Bans />)} />
              <Route path="broadcast" element={page(<Broadcast />)} />
              <Route path="content" element={page(<Content />)} />
              <Route path="audit" element={page(<Audit />)} />
              <Route path="settings" element={page(<SettingsPage />)} />
              <Route path="*" element={page(<Overview />)} />
            </Route>
          </Routes>
        )}
      </motion.div>
    </AnimatePresence>
  );
}

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <MotionConfig reducedMotion="user">
      <HashRouter>
        <BrandProvider>
          <ToastProvider>
            <SessionProvider>
              <Gate />
            </SessionProvider>
          </ToastProvider>
        </BrandProvider>
      </HashRouter>
    </MotionConfig>
  </StrictMode>,
);
