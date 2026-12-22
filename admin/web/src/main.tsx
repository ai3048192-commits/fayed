import { StrictMode } from 'react';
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
import Overview from './pages/Overview';
import { Requests } from './pages/Requests';
import { Donations, Catalog } from './pages/Donations';
import { Users } from './pages/Users';
import Facilities from './pages/Facilities';
import { Reports, Feedback, Bans } from './pages/Moderation';
import Content from './pages/Content';
import Audit from './pages/Audit';
import Broadcast from './pages/Broadcast';
import SettingsPage from './pages/Settings';
import Insights from './pages/Insights';
import Campaigns from './pages/Campaigns';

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
              <Route index element={<Overview />} />
              <Route path="requests" element={<Requests />}><Route path=":id" /></Route>
              <Route path="donations" element={<Donations />}><Route path=":id" /></Route>
              <Route path="catalog" element={<Catalog />} />
              <Route path="campaigns" element={<Campaigns />} />
              <Route path="insights" element={<Insights />} />
              <Route path="users" element={<Users />}><Route path=":id" /></Route>
              <Route path="facilities" element={<Facilities />} />
              <Route path="reports" element={<Reports />} />
              <Route path="feedback" element={<Feedback />} />
              <Route path="bans" element={<Bans />} />
              <Route path="broadcast" element={<Broadcast />} />
              <Route path="content" element={<Content />} />
              <Route path="audit" element={<Audit />} />
              <Route path="settings" element={<SettingsPage />} />
              <Route path="*" element={<Overview />} />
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
