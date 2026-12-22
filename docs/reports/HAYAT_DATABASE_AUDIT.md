# حياة لغيرك — فحص قاعدة البيانات

المصدر: `supabase/migrations/*.sql` (10 ملفات). لم أتصل بأي مشروع Supabase حقيقي، ولا أعرف ما هو مطبّق في الإنتاج.

## 1. ملفات الترحيل
| الملف | المحتوى | الحالة |
|---|---|---|
| `20261206000000_fayed_schema.sql` | المخطط الأساسي، RLS، Storage، الدوال | موجود سابقًا |
| `20261207000000` … `20261207400000` | onboarding، Realtime، المحتوى، الشكاوى، الحظر، الإعدادات، البث، التفاعل | موجود سابقًا |
| `20261222000000_rebrand_hayat_lighairak.sql` | تغيير الاسم | موجود سابقًا |
| `20261222100000_perf_security_hardening.sql` | فهارس وتشديد أمني (من الجلسة السابقة، **غير مرفوع على git**) | جديد، غير مطبّق |
| `20261222200000_inventory_matching_ops.sql` | المخزون، المطابقة، مركز العمليات، المدير الرئيسي | **جديد، غير مطبّق** |
| `20261222300000_transparency_pages.sql` | صفحتا الشفافية وسياسة التبرع | **جديد، غير مطبّق** |

**لم أعدّل أي ترحيل قديم.** كل التغييرات في ملفات جديدة.

## 2. الجداول (28)
app_config, app_pages, audit_logs, ban_requests, banned_emails, broadcasts, campaigns, catalog, contact_info, device_tokens, donations, expiry_reminders, facilities, feedback, handover_failures, help_items, medicine_waitlist, notifications, platform_settings, professionals, profiles, reports, request_contacts, request_events, request_handovers, request_notes, requests, **stock_reservations (جديد)**.

- RLS مفعّل على الـ28 كلها (يتحقق منه اختبار في `security.test.mjs`).
- بيانات التواصل الحساسة معزولة في `request_contacts`، والطبيب لا يقرؤها.
- `audit_logs` و`request_events` للإضافة فقط: لا تعديل ولا حذف.

## 3. ما أُضيف في `20261222200000`
### جدول `stock_reservations`
| العمود | الغرض |
|---|---|
| `donation_id`، `request_id`، `quantity` | ما المحجوز ولمن |
| `status` (`reserved`/`consumed`/`released`) | نوع `reservation_status` |
| `match_kind` (`exact`/`substitute`) | البديل يتطلب `substitution_note` من الصيدلي (قيد CHECK) |
| `reserved_by`، `reserved_role`، `closed_by`، `closed_at`، `close_reason` | من فعل ماذا ومتى |

- فهرس فريد: **حجز حيّ واحد فقط لكل طلب**.
- محفز `guard_reservation`: الحجز المغلق لا يتغير، ولا يمكن حذف أي حجز.
- محفز `guard_reserved_donation`: التبرع المحجوز لا يخرج من حالة «متاح» إلا عبر دوال المخزون.
- عمود `catalog.available_quantity`: الكمية الحرة (الإجمالي − المحجوز − المصروف). العلبة تختفي من الكتالوج عندما تُحجز كاملة وتعود عند فك الحجز.
- عمود `profiles.is_super_admin`.

### منع الحجز المزدوج
`staff_reserve_stock` يقفل صف التبرع (`SELECT … FOR UPDATE`) ثم يحسب الكمية الحرة. الطلب الثاني ينتظر حتى ينتهي الأول، ثم يُرفض إذا لم تبقَ كمية كافية. **تم التحقق على PostgreSQL 16 حقيقي بجلستين متزامنتين و10 جلسات متوازية** (`race.test.mjs`).

### دورة الحجز
| الحدث | النتيجة |
|---|---|
| صيدلي/مدير يحجز | `reserved`، والطلب يظهر «متوفر» |
| رفض الطلب أو إلغاؤه | فك الحجز تلقائيًا (محفز `request_stock_follow`) |
| `confirm_handover` (مسح QR) أو تحويل الطلب إلى `fulfilled` | `consumed`. التبرع يصبح `dispensed` **فقط عند صرف كل علبه** |
| `staff_release_reservation` | `released` مع سبب إلزامي |
| طلب قديم مرتبط بعلبة كتالوج بلا حجز | يُحجز تلقائيًا `min(المتاح، المطلوب)` عند التسليم (توافق مع البيانات الحالية) |

### دوال RPC جديدة
| الدالة | من يستدعيها |
|---|---|
| `staff_match_candidates(p_request, p_limit)` | صيدلي/جمعية (منشأتهم)، المدير (نفس المحافظة) |
| `staff_reserve_stock(p_request, p_donation, p_quantity, p_substitution_note)` | صيدلي المنشأة أو المدير. **البديل للصيدلي فقط** مع ملاحظة من 10 إلى 500 حرف |
| `staff_release_reservation(p_request, p_reason)` | صيدلي المنشأة أو المدير |
| `admin_operations_center()` | المدير |
| `admin_set_super_admin(p_user_id, p_on, p_reason)` | المدير الرئيسي فقط، ولا يمكن إزالة آخر مدير رئيسي |

### دوال أُعيدت كتابتها بنفس التوقيع
- `confirm_handover`: لم يعد يصرف التبرع كله، ويعيد الكمية المصروفة.
- `admin_set_user`: تغيير دور المدير أو تعديل حساب مدير يتطلب مدير رئيسي.

تأكدت من المستهلكين: `contract_test.dart` (التطبيق) و`admin/lib/routes/*.php` تستخدم نفس الأسماء والمعاملات.

### المطابقة
`staff_match_candidates` يعيد لكل تبرع مرشح: نوع التطابق (`exact` بنفس عنصر الكتالوج أو نفس الاسم والتركيز والشكل، أو `substitute` بنفس المادة الفعالة)، والكمية الحرة، وتاريخ الصلاحية، والأسباب والاختلافات بالعربية. **النظام يقترح فقط**، والصيدلي هو من يقرر ويكتب سبب البديل. لا يوجد أي استبدال تلقائي.

## 4. `20261222300000_transparency_pages.sql`
يوسّع قيد `app_pages.slug` ليقبل `transparency` و`donation_policy`، ويضيف نصوصًا عربية وإنجليزية بـ`ON CONFLICT DO NOTHING` (لا يكتب فوق أي تعديل للمدير). النص لا يحتوي أرقام أثر مخترعة. **يحتاج مراجعة قانونية قبل النشر.**

## 5. التوصيات
- تطبيق الترحيلات الثلاثة بالترتيب بعد نسخة احتياطية (انظر التقرير النهائي).
- ~~الترحيل يجعل أقدم مدير نشط مديرًا رئيسيًا~~ **تغيّر في المراجعة النهائية:** الترحيل لا يرقّي أحدًا؛ المالك يُحدَّد صراحةً بـ `private.bootstrap_super_admin(id, email)`. انظر `HAYAT_PRE_DEPLOYMENT_CHECKLIST.md` §3.
- `pg_cron` اختياري لتنظيف دوري. لم أعتمد عليه.
