# حياة لغيرك | Life for Others — نموذج البيانات (Firestore + Storage)

> **وثيقة تاريخية:** تصف النسخة القديمة (Firebase/Firestore) ولا تطابق الكود الحالي. المرجع الحالي: ملفات supabase/migrations وتقارير docs/reports/HAYAT_*.md.

المصدر الملزم هو `firestore.rules` و`storage.rules`: أي حقل غير مذكور هناك يُرفض على الخادم.
هذا الملف شرح مختصر. **لا توجد ترحيلات (migrations) مدمّرة:** المجموعة القديمة `medications` باقية كما هي، والمسار الجديد يستخدم مجموعات جديدة بجانبها في نفس المشروع.

## المجموعات

| المجموعة | الغرض | من يقرأ | من يكتب |
|---|---|---|---|
| `users/{uid}` | الملف الأساسي: `displayName, role, accountStatus, governorate, locale, notificationPrefs, facilityId, lastRequestAt, deletionRequestedAt` | صاحبه، المدير | صاحبه (حقول محدودة)، المدير (الدور/الحالة/المنشأة، مع تدقيق) |
| `professionals/{uid}` | ملف الطبيب/الصيدلي: الاسم، التخصص، رقم الترخيص، جهة العمل، ملفات الترخيص، `verified` | صاحبه، المدير، والمستخدمون المسجلون للمعتمدين | صاحبه حتى التوثيق؛ المدير يوثّق |
| `facilities/{id}` | صيدلية أو جمعية: `name, type, governorate, address, phone, licenseNumber, ownerId, status` | المعتمدة للجميع المسجلين | التسجيل `pending`؛ المدير يعتمد أو يعلّق |
| `donations/{id}` | تبرع دواء من متبرع إلى منشأة معتمدة (حالات أدناه) | المتبرع، صيدلي المنشأة، المدير | المتبرع ينشئ أو يسحب؛ الصيدلي يراجع (مع `checks`) |
| `catalog/{donationId}` | إسقاط عام للدواء المتاح **بدون أي بيانات للمتبرع** | المستخدمون المسجلون | صيدلي المنشأة عندما يصبح التبرع `available` في نفس الدفعة |
| `requests/{id}` | طلب دواء من مستفيد (روشتة، منشأة، حالة، `assignedDoctorId`، `prescriptionHashes`، `riskFlags`، `appealCount`) | المستفيد، طاقم المنشأة، الطبيب المسند، المدير | انظر الانتقالات |
| `requests/{id}/private/contact` | الاسم والهاتف والعنوان واسم المريض والصلة | المستفيد، طاقم المنشأة، المدير — **ليس الطبيب** | المستفيد |
| `requests/{id}/notes` | ملاحظات داخلية للطاقم (append-only) | الطاقم المعني | الطاقم المعني |
| `requests/{id}/events` | الخط الزمني المرئي للمستفيد (append-only) | المستفيد والطاقم | من ينفّذ الانتقال |
| `notifications/{id}` | إشعارات داخل التطبيق | المستلم | الطاقم المرتبط بالعنصر؛ المستلم يغيّر `read` أو يحذف |
| `reports/{id}` | بلاغات المستخدمين | المُبلغ، المدير | أي مستخدم مسجل؛ المدير يعالج (مع تدقيق) |
| `auditLogs/{id}` | `actorId, actorRole, action, targetType, targetId, reason, at` | المدير | الطاقم والمدير، إنشاء فقط، **لا تعديل ولا حذف** |
| `settings/platform` | `dispensingEnabled` (افتراضيًا false)، `requireAdminMfa` | المسجلون | المدير (مع تدقيق) |
| `medications/{id}` | **قديم — الموقع الحالي.** باقٍ للتوافق | الجميع | إنشاء مُتحقق منه، و`active → claimed` فقط، ولا حذف |

## حالات الطلب

```
submitted → under_review → (needs_info ↔ submitted) → medical_review → pharmacy_review → approved → fulfilled*
                         ↘ approved / rejected        ↘ needs_info / rejected
rejected → appealed (مرة واحدة) → under_review | rejected     (المدير)
submitted / under_review / needs_info → cancelled               (المستفيد)
```
`*` الصرف (`fulfilled`) ممنوع ما دام `settings/platform.dispensingEnabled = false`.
الطبيب: `medical_review → pharmacy_review` (اعتماد طبي/إحالة للصيدلية) أو `needs_info` أو `rejected` بسبب.

## حالات التبرع

```
submitted → under_review → accepted (قائمة فحص: الانتهاء، العبوة، التخزين، غير مقيد) → received → available → dispensed*
          ↘ rejected (بسبب)                                                         ↘ withdrawn_by_facility
submitted → withdrawn (المتبرع)
```

## Storage

| المسار | المحتوى | القيود |
|---|---|---|
| `prescriptions/{uid}/{requestId}/{0-2}` | روشتات | صورة jpeg/png/webp أو PDF، أقل من 5 ميجا؛ الكتابة قبل إنشاء الطلب أو أثناء `needs_info` فقط |
| `donations/{uid}/{donationId}/{0-3}` | صور العبوة | صور فقط |
| `licenses/{uid}/{0-2}` | تراخيص المهنيين | صاحبها والمدير؛ مقفلة بعد التوثيق |

لا تُنشأ روابط تنزيل عامة؛ القراءة عبر SDK فقط وتخضع لنفس الصلاحيات.

## الفهارس

`firestore.indexes.json` (15 فهرسًا مركبًا) يطابق الاستعلامات في `mobile/lib/data/repositories/`.

## إعداد أولي مطلوب (يدوي، مرة واحدة)

1. نشر القواعد والفهارس: `firebase deploy --only firestore,storage` (بعد مراجعتك).
2. إنشاء أول مدير من Console: حساب عادي، ثم في `users/{uid}` اجعل `role = "admin"` و`accountStatus = "active"`.
3. إنشاء `settings/platform` بـ `{ dispensingEnabled: false, requireAdminMfa: false }` من Console. لا يُفعّل `requireAdminMfa` إلا بعد تفعيل Identity Platform وتسجيل MFA للمديرين.
