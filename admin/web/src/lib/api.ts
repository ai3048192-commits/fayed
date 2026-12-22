// Thin client for admin/public/api.php. The Supabase session lives in the PHP
// session cookie; the browser only holds a CSRF token for state-changing calls.

let csrf = '';
export const setCsrf = (t: string) => { csrf = t; };

export class ApiError extends Error {
  constructor(message: string, public status: number, public code?: string) { super(message); }
}

const BASE = 'api.php';

async function call<T>(method: 'GET' | 'POST', path: string, body?: unknown): Promise<T> {
  let res: Response;
  try {
    res = await fetch(BASE + path, {
      method,
      credentials: 'same-origin',
      headers: method === 'POST' ? { 'Content-Type': 'application/json', 'X-CSRF-Token': csrf } : { Accept: 'application/json' },
      body: method === 'POST' ? JSON.stringify(body ?? {}) : undefined,
    });
  } catch {
    throw new ApiError('تعذّر الاتصال بالخادم. تأكد من تشغيل خادم PHP.', 0);
  }
  let data: any = null;
  try { data = await res.json(); } catch { /* empty / not JSON */ }
  if (!res.ok) {
    const err = new ApiError(data?.error ?? `خطأ ${res.status}`, res.status, data?.code);
    if ((res.status === 401 || data?.code === 'mfa_required') && !path.startsWith('/session') && !path.startsWith('/login')) {
      window.dispatchEvent(new CustomEvent('fayed:auth', { detail: err }));
    }
    throw err;
  }
  return data as T;
}

export const api = {
  get: <T,>(path: string, params?: Record<string, string | number | boolean | undefined | null>) => {
    const qs = new URLSearchParams();
    for (const [k, v] of Object.entries(params ?? {})) {
      if (v !== undefined && v !== null && v !== '' && v !== false) qs.set(k, String(v === true ? 1 : v));
    }
    const s = qs.toString();
    return call<T>('GET', path + (s ? '?' + s : ''));
  },
  post: <T = { ok: true; message: string },>(path: string, body?: unknown) => call<T>('POST', path, body),
};

export type Paged<T> = { rows: T[]; total: number; page: number; pages: number };
