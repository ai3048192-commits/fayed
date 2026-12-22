import { createContext, useCallback, useContext, useEffect, useState, type ReactNode } from 'react';
import { api } from './api';

/** App identity from app_config (Settings › الهوية). The dashboard uses the same name, logo and colors as the app. */
export type Brand = { name: string; name_en: string; tagline: string | null; primary: string; accent: string; logo_url: string | null };

/** Bundled logo (admin/web/public/logo.png), used until Settings › الهوية sets another. */
export const DEFAULT_LOGO = './logo.png';

export const DEFAULT_BRAND: Brand = { name: 'حياة لغيرك', name_en: 'Life for Others', tagline: null, primary: '#116B4D', accent: '#F4C96B', logo_url: null };

const Ctx = createContext<{ brand: Brand; refresh: () => Promise<void>; preview: (b: Partial<Brand>) => void }>(null!);
export const useBrand = () => useContext(Ctx);

// ---------------------------------------------------------------- color math
function hexToHsl(hex: string): [number, number, number] {
  const n = parseInt(hex.slice(1), 16);
  const r = ((n >> 16) & 255) / 255, g = ((n >> 8) & 255) / 255, b = (n & 255) / 255;
  const max = Math.max(r, g, b), min = Math.min(r, g, b);
  const l = (max + min) / 2;
  if (max === min) return [0, 0, l * 100];
  const d = max - min;
  const s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
  const h = max === r ? (g - b) / d + (g < b ? 6 : 0) : max === g ? (b - r) / d + 2 : (r - g) / d + 4;
  return [h * 60, s * 100, l * 100];
}
const hsl = (h: number, s: number, l: number) => `hsl(${h.toFixed(1)} ${s.toFixed(1)}% ${l.toFixed(1)}%)`;
const valid = (c?: string | null) => !!c && /^#[0-9a-f]{6}$/i.test(c);

/** Light theme keeps the exact app color (darkened only if too light to read on white); dark theme lifts it. */
export function applyBrand(b: Brand) {
  const root = document.documentElement.style;
  const primary = valid(b.primary) ? b.primary : DEFAULT_BRAND.primary;
  const accent = valid(b.accent) ? b.accent : DEFAULT_BRAND.accent;
  const [h, s, l] = hexToHsl(primary);
  root.setProperty('--brand-base', primary);
  root.setProperty('--brand-light', l > 45 ? hsl(h, s, 38) : primary);
  root.setProperty('--brand-dark', hsl(h, Math.min(s, 55), Math.max(l, 46)));
  root.setProperty('--brand-hue', h.toFixed(1));
  root.setProperty('--accent', accent);
  document.querySelector('meta[name="theme-color"]')?.setAttribute('content', primary);
  document.title = `${b.name || DEFAULT_BRAND.name} · لوحة التحكم`;
  const link = document.querySelector<HTMLLinkElement>('link[rel="icon"]');
  if (link) {
    link.href = b.logo_url ?? DEFAULT_LOGO;
  }
}

export function BrandProvider({ children }: { children: ReactNode }) {
  const [brand, setBrand] = useState<Brand>(() => {
    try { return { ...DEFAULT_BRAND, ...JSON.parse(localStorage.getItem('fayed-brand') ?? '{}') }; } catch { return DEFAULT_BRAND; }
  });
  useEffect(() => { applyBrand(brand); }, [brand]);

  const refresh = useCallback(async () => {
    try {
      const b = await api.get<Brand>('/branding');
      setBrand(b);
      try { localStorage.setItem('fayed-brand', JSON.stringify(b)); } catch { /* private mode */ }
    } catch { /* keep the cached brand */ }
  }, []);
  useEffect(() => { refresh(); }, [refresh]);

  const preview = useCallback((p: Partial<Brand>) => setBrand((b) => ({ ...b, ...p })), []);
  return <Ctx.Provider value={{ brand, refresh, preview }}>{children}</Ctx.Provider>;
}

/** The app logo (the bundled one when none is set). */
export function BrandLogo({ size = 40, className = '' }: { size?: number; className?: string }) {
  const { brand } = useBrand();
  return (
    <span className={'brand-logo ' + className} style={{ width: size, height: size, borderRadius: size * 0.3 }}>
      <img src={brand.logo_url || DEFAULT_LOGO} alt={brand.name} />
    </span>
  );
}
