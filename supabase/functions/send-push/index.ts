// FAYED — send-push
//
// Sends every new row of public.notifications to the recipient's phones via
// Firebase Cloud Messaging (HTTP v1), so alerts arrive while the app is closed.
//
// Triggered by a Database Webhook (INSERT on public.notifications) that sends
// the header  x-webhook-secret: <PUSH_WEBHOOK_SECRET>.
//
// Secrets (supabase secrets set …):
//   FCM_SERVICE_ACCOUNT   the whole Firebase service-account JSON (one line)
//   PUSH_WEBHOOK_SECRET   long random string, same value as the webhook header
// SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are provided by Supabase.
//
// Deploy:  supabase functions deploy send-push --no-verify-jwt
// (the webhook is authenticated by the secret header, not a user JWT)

import { createClient } from "npm:@supabase/supabase-js@2";

type NotificationRow = {
  id: string;
  user_id: string;
  type: string;
  title: string;
  body: string;
  ref_type: string | null;
  ref_id: string | null;
  push_sent_at: string | null;
};

type ServiceAccount = { project_id: string; client_email: string; private_key: string };

const db = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false } },
);

const STAFF = new Set(["pharmacist", "doctor", "charity", "admin"]);
const ADMIN_TYPES = new Set([
  "ban_request", "campaign_new", "deletion_request", "doctor_needed", "feedback_new", "request_appeal", "risk_flag",
]);

// Settings switch that controls a type; null = always delivered.
// Keep in sync with notificationPrefKey() in mobile/lib/state/providers.dart.
function prefKey(type: string): string | null {
  if (ADMIN_TYPES.has(type)) return "admin";
  if (type.startsWith("request_")) return "requestUpdates";
  if (type.startsWith("donation_")) return "donationUpdates";
  if (type.startsWith("availability")) return "availability";
  return null;
}

// Same as notificationRoute() in the app.
function routeFor(n: NotificationRow, staff: boolean): string {
  if (n.ref_type === "request" && n.ref_id) return staff ? `/review/request/${n.ref_id}` : `/requests/${n.ref_id}`;
  if (n.ref_type === "donation" && n.ref_id) return staff ? `/review/donation/${n.ref_id}` : `/donations/${n.ref_id}`;
  if (n.ref_type === "feedback") return "/feedback";
  if (n.type === "availability_waitlist" && n.ref_id) return `/catalog/${n.ref_id}`;
  if (n.type === "donation_reminder") return "/reminders";
  if (n.type === "invite_joined") return "/impact";
  if (n.type === "campaign_status" || n.type === "campaign_new") return "/campaigns";
  return "/notifications";
}

function safeEqual(a: string, b: string): boolean {
  const x = new TextEncoder().encode(a);
  const y = new TextEncoder().encode(b);
  if (x.length !== y.length) return false;
  let d = 0;
  for (let i = 0; i < x.length; i++) d |= x[i] ^ y[i];
  return d === 0;
}

// ---------------------------------------------------------------- Google auth
let sa: ServiceAccount | null = null;
let cached: { token: string; exp: number } | null = null;

function serviceAccount(): ServiceAccount {
  if (!sa) {
    const raw = Deno.env.get("FCM_SERVICE_ACCOUNT");
    if (!raw) throw new Error("FCM_SERVICE_ACCOUNT is not set");
    sa = JSON.parse(raw) as ServiceAccount;
  }
  return sa;
}

const b64url = (bytes: Uint8Array | string) =>
  btoa(typeof bytes === "string" ? bytes : String.fromCharCode(...bytes))
    .replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");

async function accessToken(): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cached && cached.exp - 60 > now) return cached.token;

  const acc = serviceAccount();
  const header = b64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claims = b64url(JSON.stringify({
    iss: acc.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  }));
  const pem = acc.private_key.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8", der, { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" }, false, ["sign"],
  );
  const sig = new Uint8Array(
    await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(`${header}.${claims}`)),
  );

  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "content-type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: `${header}.${claims}.${b64url(sig)}`,
    }),
  });
  if (!res.ok) throw new Error(`Google OAuth failed: ${res.status}`);
  const j = await res.json();
  cached = { token: j.access_token, exp: now + (j.expires_in ?? 3600) };
  return cached.token;
}

// ------------------------------------------------------------- privacy
// Lock screens are public. Bodies of request / donation / availability
// notifications name medicines or carry a medical reason: push the title only,
// the full text is in the app. Keep in sync with notificationBodyIsPrivate()
// in mobile/lib/state/providers.dart.
function bodyIsPrivate(n: NotificationRow): boolean {
  return n.ref_type === "request" || n.ref_type === "donation" || n.type.startsWith("request_") ||
    n.type.startsWith("donation_") || n.type.startsWith("availability") || n.type === "risk_flag";
}

// ---------------------------------------------------------------- send
type SendResult = "ok" | "dead" | "error";

async function sendOne(
  token: string, n: NotificationRow, route: string, sound: boolean,
): Promise<SendResult> {
  const message = {
    token,
    notification: { title: n.title, ...(n.body && !bodyIsPrivate(n) ? { body: n.body } : {}) },
    data: { notification_id: n.id, route, type: n.type },
    android: {
      priority: "HIGH",
      notification: {
        channel_id: sound ? "fayed_alerts" : "fayed_alerts_silent",
        tag: n.id, // the app's in-app alert uses the same tag, so no duplicates
        ...(sound ? { default_sound: true } : {}),
      },
    },
    apns: {
      headers: { "apns-priority": "10" },
      payload: { aps: { ...(sound ? { sound: "default" } : {}), "thread-id": n.ref_id ?? n.type } },
    },
  };

  const res = await fetch(
    `https://fcm.googleapis.com/v1/projects/${serviceAccount().project_id}/messages:send`,
    {
      method: "POST",
      headers: { authorization: `Bearer ${await accessToken()}`, "content-type": "application/json" },
      body: JSON.stringify({ message }),
    },
  );
  if (res.ok) return "ok";

  const err = await res.json().catch(() => ({}));
  const code = err?.error?.details?.find((d: { errorCode?: string }) => d.errorCode)?.errorCode;
  const msg = String(err?.error?.message ?? "");
  // The app was uninstalled or the token is stale: forget it. (Other
  // INVALID_ARGUMENT errors are about the message itself, not the device.)
  if (code === "UNREGISTERED" || (code === "INVALID_ARGUMENT" && /registration token/i.test(msg))) return "dead";
  console.error("FCM send failed", res.status, code ?? "");
  return "error";
}

// ---------------------------------------------------------------- handler
Deno.serve(async (req) => {
  if (req.method !== "POST") return new Response("method not allowed", { status: 405 });

  const secret = Deno.env.get("PUSH_WEBHOOK_SECRET") ?? "";
  if (secret.length < 16 || !safeEqual(req.headers.get("x-webhook-secret") ?? "", secret)) {
    return new Response("unauthorized", { status: 401 });
  }

  const payload = await req.json().catch(() => null);
  const id = payload?.record?.id;
  if (payload?.type !== "INSERT" || payload?.table !== "notifications" || typeof id !== "string") {
    return new Response("ignored", { status: 200 });
  }
  // Read the row itself rather than trusting the request body.
  const { data: n } = await db.from("notifications")
    .select("id, user_id, type, title, body, ref_type, ref_id, push_sent_at")
    .eq("id", id).maybeSingle<NotificationRow>();
  if (!n) return new Response("not found", { status: 200 });
  if (n.push_sent_at) return new Response("already sent", { status: 200 });

  const [{ data: profile }, { data: tokens }] = await Promise.all([
    db.from("profiles").select("role, account_status, notification_prefs").eq("id", n.user_id).maybeSingle(),
    db.from("device_tokens").select("token").eq("user_id", n.user_id),
  ]);

  const prefs = (profile?.notification_prefs ?? {}) as Record<string, unknown>;
  const key = prefKey(n.type);
  const wanted = profile && (key === null || prefs[key] !== false);

  let sent = 0;
  if (wanted && tokens?.length) {
    const route = routeFor(n, STAFF.has(profile.role));
    const sound = prefs.sound !== false;
    const results = await Promise.all(tokens.map((t) => sendOne(t.token, n, route, sound)));
    const dead = tokens.filter((_, i) => results[i] === "dead").map((t) => t.token);
    if (dead.length) await db.from("device_tokens").delete().in("token", dead);
    sent = results.filter((r) => r === "ok").length;
  }

  // Mark the row handled (also when muted or no device) so it is not retried.
  await db.from("notifications").update({ push_sent_at: new Date().toISOString() }).eq("id", n.id);

  return Response.json({ sent });
});
