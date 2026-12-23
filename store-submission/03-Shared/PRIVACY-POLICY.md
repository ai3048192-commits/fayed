# سياسة الخصوصية — مسودة للمراجعة القانونية / Privacy Policy — draft for legal review

> **ليست نصًا نهائيًا.** صيغت من سلوك الكود الفعلي، ومن صفحة الخصوصية الموجودة في التطبيق (`app_pages.privacy`). كل ما بين `[ ]` يملؤه المالك. المتاجر تشترط نشرها على **رابط ويب عام**، وأن تطابق ما في التطبيق. بعد اعتمادها، حدّث صفحة «الخصوصية» من لوحة الإدارة لتطابقها.
> **Not final.** Written from the actual code and the in-app privacy page. Fill in everything in `[ ]`. Both stores require it at a **public URL**, consistent with the in-app page.

---

## العربية

**آخر تحديث:** [التاريخ]
**الجهة المسؤولة:** [الاسم القانوني للجهة المالكة]، [العنوان]، [البريد].

### 1. ما نجمعه
- **بيانات الحساب:** الاسم، والبريد الإلكتروني (عند التسجيل بالبريد)، ورقم الهاتف المؤكد برمز تحقق، والمحافظة، والصورة الشخصية (اختيارية)، ولغة التطبيق.
- **عند طلب دواء:** بيانات الدواء، وصور الروشتة عند الحاجة، والاسم الكامل والعنوان ورقم الهاتف للتواصل، واسم المريض وصلة القرابة إن كان الطلب لشخص آخر.
- **عند التبرع:** بيانات الدواء (الاسم، والتركيز، والكمية، وتاريخ الصلاحية) وصور العبوة.
- **للحسابات المهنية** (صيدلي، أو طبيب، أو جمعية): رقم الترخيص ومستنداته.
- **رمز الجهاز للإشعارات** (Firebase Cloud Messaging)، إن سمحت بالإشعارات.
- **سجل تدقيق** للإجراءات الحساسة (من فعل ماذا ومتى) لأغراض الأمان ومنع الاحتيال.
- **ما تكتبه لنا:** الملاحظات والبلاغات والاعتراضات.

**ما لا نجمعه:** موقعك الجغرافي. يُستخدم على جهازك فقط لترتيب أقرب المنشآت، ولا يُرسل إلينا. ولا نجمع جهات الاتصال، ولا بيانات تحليلات أو تتبع، ولا بيانات دفع.

### 2. لماذا نستخدمها
تشغيل الخدمة فقط: مراجعة التبرعات والطلبات، ومطابقتها مع المخزون، وتسليم الدواء بإيصال QR، وإشعارك بالتحديثات، وحماية المنصة من الحسابات الوهمية والاحتيال. **لا نبيع بياناتك، ولا نستخدمها للإعلانات أو التسويق.**

### 3. من يطّلع عليها
- **الصيدلي والطبيب المكلّفان بطلبك** في المنشأة التي اخترتها، وذلك لتنفيذ الطلب. الطبيب المراجع لا يرى بيانات التواصل الخاصة بك.
- **إدارة المنصة** عند الحاجة. كل فتح لروشتة أو ترخيص من لوحة الإدارة يُسجَّل.
- **مزودو الخدمة** الذين يعالجون البيانات نيابةً عنا:
  - Supabase: قاعدة البيانات، والتخزين، وتسجيل الدخول. [منطقة الخادم: يحددها المالك].
  - Google Firebase Cloud Messaging: إرسال الإشعارات. نص الإشعار على شاشة القفل عنوان فقط، بدون تفاصيل طبية.
  - مزود الرسائل النصية: [يحدده المالك]، لإرسال رمز التحقق.
- **OpenStreetMap:** عند فتح الخريطة يُحمّل الجهاز صور الخريطة من خوادم OpenStreetMap، فيصلها عنوان IP الخاص بجهازك والمنطقة المعروضة.
- الجهات الرسمية إذا ألزمنا القانون بذلك.

### 4. الحماية
التشفير أثناء النقل (HTTPS)، وصلاحيات على مستوى قاعدة البيانات بحيث يرى كل مستخدم بياناته فقط، وتخزين الملفات الطبية في مخازن خاصة تُفتح بروابط مؤقتة، ومراجعة تراخيص الحسابات المهنية قبل تفعيلها.

### 5. مدة الاحتفاظ
[يحددها المالك والمستشار القانوني: مثلًا، الروشتات حتى إغلاق الطلب + X شهرًا، وسجل التدقيق Y سنوات، والحساب حتى حذفه.]

### 6. حذف الحساب
يمكنك حذف حسابك من داخل التطبيق: «حسابي» ← «حذف الحساب»، أو بطلب من [رابط صفحة الحذف على الويب]. الحذف فوري ونهائي:
- **نحذف:** صورتك الشخصية، وصور الروشتات والتبرعات وملفات الترخيص، وبيانات التواصل الخاصة بالتسليم (الاسم والهاتف والعنوان واسم المريض)، ورقم الترخيص المهني، ورموز الإشعارات، والإشعارات، وقوائم الانتظار والتذكيرات، وملاحظاتك المكتوبة في الطلبات والتبرعات، والآراء التي أرسلتها. ونحذف بريدك ورقم هاتفك من بيانات الدخول، وتُغلق كل جلساتك.
- **نلغي:** طلباتك المفتوحة، والتبرعات التي لم تُستلم بعد.
- **نحتفظ دون بيانات تعرّف بك:** سجلات الطلبات والتبرعات المنفّذة لتتبّع الأدوية والمخزون، وسجل التدقيق الأمني، وسجلات البلاغات والحظر، وذلك لمدة [المدة التي يحددها المالك والمستشار القانوني].
> ⚠ لا تنشر هذا البند قبل تطبيق ترحيل الحذف (`20261222600000_missing_pages.sql`) على الإنتاج وتجربته بحساب اختباري.

### 7. حقوقك
الاطلاع على بياناتك وتصحيحها وحذفها، والتواصل معنا على [البريد]. [أضف ما يلزم وفق القانون المصري لحماية البيانات الشخصية رقم 151 لسنة 2020، إن انطبق، بعد المراجعة القانونية.]

### 8. الأطفال
الخدمة موجهة للبالغين [18+]. لا نجمع بيانات الأطفال عن علم.

### 9. التعديلات
نخطرك داخل التطبيق بأي تعديل جوهري.

---

## English

**Last updated:** [date]
**Controller:** [legal owner name], [address], [email].

### 1. What we collect
- **Account:** name, email (email sign-up), phone number verified by a one-time code, governorate, optional profile photo, app language.
- **Medicine requests:** medicine details, prescription images when required, full name, address and phone for contact, and the patient's name and relation when you request for someone else.
- **Donations:** medicine details (name, strength, quantity, expiry) and photos of the package.
- **Professional accounts** (pharmacist, doctor, charity): licence number and licence documents.
- **Device token** for notifications (Firebase Cloud Messaging), if you allow notifications.
- **Audit log** of sensitive actions (who did what, when), for security and fraud prevention.
- **What you send us:** feedback, reports, appeals.

**We do not collect:** your location (used on your device only to sort nearby facilities, never sent to us), contacts, analytics or tracking data, or payment data.

### 2. Why
Only to run the service: review donations and requests, match them with stock, hand over medicine with a QR receipt, notify you of updates, and protect the platform from fake accounts and fraud. **We do not sell your data or use it for advertising or marketing.**

### 3. Who sees it
- **The pharmacist and doctor assigned to your request** at the facility you chose, to fulfil it. Reviewing doctors do not see your contact details.
- **Platform administrators** when needed. Every opening of a prescription or licence from the admin panel is logged.
- **Service providers** processing data on our behalf: Supabase (database, storage, authentication; [server region]); Google Firebase Cloud Messaging (push notifications; lock-screen text is a title only, with no medical details); [SMS provider] for verification codes.
- **OpenStreetMap:** when you open the map, your device loads map tiles from OpenStreetMap servers, which receive your IP address and the area shown.
- Authorities, where the law requires.

### 4. Security
Encryption in transit (HTTPS); database-level permissions so each user sees only their own data; medical files in private storage opened through short-lived links; licence review before professional accounts are activated.

### 5. Retention
[To be set by the owner and legal adviser.]

### 6. Account deletion
Delete your account in the app: My account → Delete account, or at [web deletion URL]. Deletion is immediate and permanent:
- **We delete:** your profile photo; prescription, donation and licence files; handover contact details (name, phone, address, patient name); your professional licence number; push tokens and notifications; waitlists and reminders; free text you wrote on requests and donations; feedback you sent. Your email and phone are removed from your sign-in record and all sessions are ended.
- **We cancel:** your open requests and donations not yet received.
- **We keep, without anything that identifies you:** completed request and donation records (for medicine and stock traceability), the security audit log, and report and ban records, for [period set by the owner and legal adviser].
> ⚠ Do not publish this section until the deletion migration (`20261222600000_missing_pages.sql`) is applied to production and tested with a test account.

### 7. Your rights
Access, correction and deletion: [email]. [Add rights under Egypt's Personal Data Protection Law No. 151 of 2020 if applicable, after legal review.]

### 8. Children
The service is for adults [18+]. We do not knowingly collect children's data.

### 9. Changes
We will notify you in the app of material changes.
