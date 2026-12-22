# حياة لغيرك — قاعدة بيانات Supabase

| الملف | المحتوى |
|---|---|
| `migrations/20261206000000_fayed_schema.sql` | قاعدة البيانات كاملة: الجداول، RLS، الصلاحيات، الدوال، Storage |
| `migrations/20261207000000_onboarding_realtime.sql` | خطوة اختيار نوع الحساب + Realtime |
| `migrations/20261207100000_content_feedback_bans.sql` | صفحات المحتوى، الأسئلة الشائعة والدليل، تواصل معنا، الشكاوى والاقتراحات، الحظر بالبريد، الصورة الشخصية، المواقع |
| `migrations/20261207200000_app_config.sql` | إعدادات التطبيق العامة (الاسم، الشعار، الألوان، الروابط، التحديث الإجباري، وضع الصيانة، شريط الإعلان) |
| `migrations/20261207300000_broadcasts.sql` | الإشعارات الجماعية من لوحة التحكم (لكل المستخدمين أو لفئة/محافظة) + سجلها |
| `migrations/20261207400000_engagement.sql` | «أثرك» والشارات، رابط الدعوة، قائمة انتظار دوا، إيصال التسليم بـ QR، حملات التبرع، تذكير الصلاحية، تنبيه المخزون القريب من الانتهاء، التقارير والخريطة الحرارية، الوضع الليلي وتكبير الخط |
| `deploy-push.ps1` | سكربت بيفعّل إشعارات Push والتطبيق مقفول (أسرار + رفع الدالة + أمر الـ Webhook) |
| `migrations/20261222000000_rebrand_hayat_lighairak.sql` | تغيير الاسم إلى «حياة لغيرك» |
| `migrations/20261222100000_perf_security_hardening.sql` | فهارس الأداء وتشديد أمني |
| `migrations/20261222200000_inventory_matching_ops.sql` | حجز المخزون بالكميات (بدون حجز مزدوج)، المطابقة، مركز العمليات، المدير الرئيسي |
| `migrations/20261222300000_transparency_pages.sql` | صفحتا الشفافية وسياسة التبرع بالأدوية |
| `tests/security.test.mjs` | 290 اختبار أمان على Postgres محلي (PGlite) |
| `tests/inventory.test.mjs` | 75 اختبارًا للمخزون والمطابقة ومركز العمليات والمدير الرئيسي |
| `tests/race.test.mjs` | اختبار حجز متزامن على PostgreSQL حقيقي (قاعدة مؤقتة فقط) |
| `tests/perf.bench.mjs` | قياس زمن الاستعلامات ببيانات اصطناعية |

> شغّل الملفات بالترتيب من الأقدم للأحدث، كل ملف مرة واحدة.

## التشغيل على Supabase

**الطريقة 1 (الأسهل):** لوحة Supabase → SQL Editor → الصق محتوى ملف الـ migration كله → Run.

**الطريقة 2 (CLI):**
```bash
supabase link --project-ref <PROJECT_REF>
supabase db push
```

بعدها، من SQL Editor، اجعل أول حساب مديرًا:
```sql
update public.profiles set role = 'admin', account_status = 'active', onboarded = true
where id = (select id from auth.users where email = 'YOUR_ADMIN_EMAIL');
```

## تشغيل الاختبارات محليًا
```bash
cd supabase/tests
npm i
npm test            # security + inventory (كل الـ migrations بالترتيب)
npm run bench       # قياس الأداء
```

اختبار التزامن يحتاج PostgreSQL حقيقيًا **فارغًا ومؤقتًا** (ينشئ أدوارًا وجداول، لا تشغّله على الإنتاج):
```bash
PG_URL=postgres://postgres@127.0.0.1:54329/postgres npm run test:race
```

## كيف يكتب التطبيق البيانات
العميل لا يغيّر الحالات مباشرة. كل تغيير يتم بدالة RPC: `supabase.rpc('create_request', {...})`.

| الدالة | من يستدعيها |
|---|---|
| `create_donation`, `withdraw_donation` | المتبرع |
| `create_request`, `cancel_request`, `answer_request_info`, `appeal_request`, `update_request_contact` | المستفيد |
| `review_donation`, `staff_transition_request` | الصيدلي / الجمعية / الطبيب المُسند / المدير |
| `admin_set_user`, `admin_verify_professional`, `admin_set_facility_status`, `admin_assign_request`, `admin_resolve_report`, `admin_update_settings`, `admin_stats` | المدير |
| `switch_my_role`, `request_account_deletion`, `register_device_token`, `mark_all_notifications_read`, `submit_feedback` | أي مستخدم |
| `is_email_banned`, `facility_locations` | أي أحد (حتى قبل تسجيل الدخول) |
| `staff_request_ban` | الطبيب / الصيدلي / الجمعية (على طلب أو تبرع يخصه) |
| `admin_save_page`, `admin_save_help_item`, `admin_delete_help_item`, `admin_save_contact_info`, `admin_reply_feedback`, `admin_ban_user`, `admin_decide_ban`, `admin_unban_email`, `admin_ban_requests`, `admin_search_users` | المدير |
| `set_facility_location` | المدير أو صاحب المنشأة |

## الحظر بالبريد الإلكتروني
1. الطبيب/الصيدلي يضغط أيقونة الحظر في شاشة مراجعة الطلب/التبرع ويكتب السبب → `ban_requests`.
2. المدير يوافق من «إدارة التطبيق ← الحظر» → الحساب يُوقف والبريد يُضاف إلى `banned_emails`.
3. Trigger على `auth.users` يرفض أي تسجيل جديد (أو تغيير بريد) لبريد محظور، ويتعامل مع `+tag` ونقاط Gmail.
4. رفع الحظر يعيد الحساب (والمهنيون يعودون «قيد المراجعة»).

الملفات تُرفع أولًا (`prescriptions/<uid>/<requestId>/0`) ثم تُستدعى الدالة بنفس الـ `requestId`، والدالة تتأكد أن الملفات موجودة فعلًا.

## إشعارات Push (FCM) — توصل والتطبيق مقفول

المسار: صف جديد في `public.notifications` ← Database Webhook ← Edge Function `send-push` ← Firebase Cloud Messaging ← الموبايل.
والتطبيق مفتوح يعرض الإشعار من Realtime، ولما يكون في الخلفية أو مقفول بيعرضه Android/iOS من FCM. الإشعار بيظهر مرة واحدة بس، لأن الاتنين بيستخدموا نفس `tag`.
الدالة بتطبّق إعدادات المستخدم: الصوت، وتحديثات الطلبات، والتبرعات، والإدارة. وبتمسح أي توكن جهاز اتشال منه التطبيق.

### 1) Firebase
1. Firebase Console ← Project settings ← **Your apps**: ضيف تطبيق Android بالمعرّف `app.fayed.fayed` (ولو عندك iOS ضيف تطبيق iOS كمان).
2. انسخ القيم دي في `mobile/env/prod.json` (دي معرّفات عامة، مش أسرار):
   `FIREBASE_API_KEY`، `FIREBASE_PROJECT_ID`، `FIREBASE_MESSAGING_SENDER_ID`، `FIREBASE_ANDROID_APP_ID` (والـ iOS: `FIREBASE_IOS_APP_ID`، `FIREBASE_IOS_BUNDLE_ID`).
   مش محتاج `google-services.json`. ولو سبت القيم فاضية، التطبيق هيشتغل عادي من غير Push.
3. **Service accounts** ← Generate new private key ← بينزّل ملف JSON. **ماترفعوش على GitHub** (الملف ده متجاهل في `.gitignore`).
4. iOS بس: ارفع مفتاح APNs (‎.p8) في Cloud Messaging، وفعّل Push Notifications و Background Modes ← Remote notifications في Xcode.

### 2) Edge Function
**الأسهل:** سكربت واحد بيعمل الخطوتين 2 و3 (بيولّد السر بنفسه ويطبع أمر SQL للـ Webhook):
```powershell
powershell -ExecutionPolicy Bypass -File supabase\deploy-push.ps1 -ServiceAccount C:\path\to\firebase-adminsdk.json
```
أو يدويًا:
```bash
supabase link --project-ref <PROJECT_REF>
supabase secrets set FCM_SERVICE_ACCOUNT="$(cat path/to/service-account.json)"
supabase secrets set PUSH_WEBHOOK_SECRET="<نص عشوائي طويل 32 حرف أو أكتر>"
supabase functions deploy send-push --no-verify-jwt
```
(`--no-verify-jwt` معناها إن الدالة بتتحقق من الطلب بالهيدر السري بدل JWT المستخدم.)

### 3) Database Webhook
لوحة Supabase ← Database ← Webhooks ← Create:
- Table: `public.notifications`، Events: **Insert**
- Type: **Supabase Edge Functions** ← `send-push`، Method: POST
- HTTP Headers: ضيف `x-webhook-secret` = نفس قيمة `PUSH_WEBHOOK_SECRET`

### التجربة
سجّل دخول من الموبايل (التوكن هيتسجل في `device_tokens`)، اقفل التطبيق خالص، وبعدين من SQL Editor:
```sql
insert into public.notifications (user_id, type, title, body)
values ('<USER_ID>', 'account_status', 'تجربة إشعار', 'لو شايف ده، FCM شغال');
```
بعدها عمود `push_sent_at` هيتملا. ولو الإشعار ماوصلش، راجع Edge Functions ← send-push ← Logs.

## الإشعارات الجماعية
من لوحة التحكم ← «إرسال إشعار»: اختار الفئة (أدوار و/أو محافظة)، شوف عدد المستلمين، وابعت.
كل مستلم بيوصله صف في `notifications` بنوع `broadcast`، فيظهر في التطبيق فورًا ويوصله Push بنفس المسار اللي فوق.
الحد: إشعار كل 30 ثانية و20 في اليوم. السجل في جدول `broadcasts` وفي سجل العمليات.
ملحوظة: الـ Webhook بيشتغل لكل صف، فإشعار لـ 5000 مستخدم = 5000 استدعاء للدالة. ده مناسب في البداية، ولو العدد كبر جدًا نحوّله لـ FCM topics.

## التفاعل والتقارير (`20261207400000_engagement.sql`)

| الدالة | مين يستدعيها | الوظيفة |
|---|---|---|
| `my_impact()` | أي مستخدم | العلب المتبرَّع بيها، المرضى اللي استفادوا، القيمة التقريبية (`app_config.avg_box_value_egp`)، الشارات |
| `my_invite_code()` / `redeem_invite(code)` | أي مستخدم | كود الدعوة؛ الحساب الجديد (أقل من 30 يوم) يدخل كود صاحبه مرة واحدة |
| `join_waitlist(name, ingredient)` / `leave_waitlist(id)` | المستفيد | أول ما دوا مطابق يتعرض يوصله إشعار `availability_waitlist` (مرة كل 6 ساعات بالكتير) |
| `confirm_handover(code)` | الصيدلي | يقرا QR الإيصال ويقفل الطلب «تم التسليم». غير كده ماحدش يقدر يقفله غير المدير. 8 محاولات غلط كل 15 دقيقة |
| `save_campaign(...)` / `campaigns_list()` / `link_donation_campaign(...)` | المدير / الجمعية / المتبرع | حملة المدير تتنشر فورًا، حملة الجمعية تستنى موافقة المدير |
| `save_expiry_reminder(...)` / `run_my_expiry_reminders()` | المتبرع | تذكير قبل انتهاء صلاحية دوا عنده، والتطبيق يشغّله كل ما المستخدم يفتح |
| `expiring_stock(months)` | الصيدلي / المدير | الأدوية اللي في المخزون وقرّبت تنتهي ولسه ماتسلّمتش |
| `admin_report(from, to)` / `admin_demand_heatmap(days, top)` | المدير | تقارير Excel/PDF والخريطة الحرارية للطلب في لوحة التحكم |
| `admin_run_expiry_jobs()` | المدير | يبعت التذكيرات وتنبيهات المخزون فورًا (زرار في صفحة التقارير) |

### تشغيل التنبيهات تلقائيًا (اختياري)
لو فعّلت إضافة **pg_cron** من Database → Extensions، شغّل:

```sql
select cron.schedule('fayed-expiry-reminders', '0 8 * * *', 'select public.cron_expiry_reminders()');
select cron.schedule('fayed-expiring-stock', '0 9 * * 0', 'select public.cron_expiring_stock_alerts()');
```

من غيرها: التذكيرات بتشتغل لما المتبرع يفتح التطبيق، والمدير يقدر يشغّلها كلها من «التقارير والإحصاءات».

### الدخول برقم الموبايل (OTP)
فعّل **Authentication → Providers → Phone** واربط مزود SMS (Twilio / MessageBird / Vonage …). من غيره شاشة «الدخول برقم الموبايل» هتظهر رسالة خطأ.
