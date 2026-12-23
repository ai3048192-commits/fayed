# حياة لغيرك — اختبار الأدوار والصلاحيات

> 2026-12-22. كل الحسابات المستخدمة اصطناعية (`@test.invalid` أو معرّفات عشوائية). لم أنشئ أي حساب ولم أعدّل أي بيانات على الإنتاج.

## أين اختُبر
| المستوى | البيئة | النتيجة |
|---|---|---|
| قاعدة البيانات، كل الأدوار، كل الترحيلات من الصفر | PGlite (`npm test` في `supabase/tests`) | أمان **290/290**، ومخزون **91/91**، وأدوات الموظفين والمدير المساعد **42/42**، ورسائل الخادم **147/147** |
| التزامن (جلسات متوازية حقيقية) | PostgreSQL 17.12 محلي | **11/11** |
| نسخة مستعادة من الإنتاج (بيانات وهيكل حقيقيان) | PostgreSQL 17.12 محلي، داخل transaction يُلغى في النهاية | **24/24** |
| واجهة التطبيق | اختبارات Flutter | **51/51** |
| واجهة التطبيق ولوحة الإدارة بدخول فعلي لكل دور | — | **NOT TESTED.** يحتاج حسابات اختبار على مشروع Supabase وجهازًا أو محاكيًا |

## الأدوار
| الدور | قاعدة البيانات | الواجهة بدخول فعلي |
|---|---|---|
| مدير رئيسي | READY (مجموعة PGlite + الإنتاج المستعاد) | NOT TESTED |
| مدير | READY | NOT TESTED |
| مدير مساعد | READY (42 اختبارًا + 5 على الإنتاج المستعاد) | NOT TESTED |
| مستفيد | READY | NOT TESTED |
| متبرع | READY (ومن ضمنه الحساب الحقيقي على النسخة المستعادة، قراءة فقط) | NOT TESTED |
| طبيب | READY | NOT TESTED |
| صيدلي | READY | NOT TESTED |
| جمعية | READY | NOT TESTED |
| صيدلية أو منشأة | READY | NOT TESTED |
| موظف منشأة | **في هذا النظام موظف المنشأة هو الصيدلي أو حساب الجمعية المرتبط بها** (`profiles.facility_id`). لا يوجد دور منفصل باسم «موظف منشأة» | NOT TESTED |

## الصلاحيات الحساسة (أمثلة من نتائج فعلية)
| الشرط | النتيجة |
|---|---|
| المستفيد لا يرى بيانات مستفيد آخر | ok: `ben2 cannot read ben request rx`، و`ben2 cannot read ben handover code` |
| المتبرع لا يعتمد تبرعه | ok: الاعتماد عبر RPC للصيدلي أو المدير فقط. المستفيد لا يرى التبرعات |
| الطبيب لا يملك صلاحيات الصيدلي | ok: `doctor cannot approve directly`، و`doctor cannot confirm handover`، و`doctor CANNOT read contact` |
| الصيدلي لا يملك صلاحيات المدير | ok: `pharmacist has no admin access`، و`pharmacist cannot list staff` |
| الجمعية لا ترى خارج نطاقها | ok: `charity of another facility sees none`، و`charity cannot approve own campaign` |
| موظف المنشأة لا يرى منشآت أخرى | ok: `pharmacist cannot read another facility` |
| المدير المساعد لا يرقّي نفسه | ok (على الإنتاج المستعاد): لا يجعل نفسه مديرًا رئيسيًا، ولا يوسّع صلاحياته، ولا يرقّي غيره، ولا يوقف المدير الرئيسي |
| آخر مدير رئيسي لا يُزال | ok: `لا يمكن إزالة آخر مدير رئيسي` |
| الملفات الطبية لا تُفتح من حساب غير مخوّل | ok: `ben2 cannot read ben request rx`، و`user cannot upload avatar for another user`، والزائر بلا حساب لا يرى أي ملف خاص |
| تغيير الدور بتعديل مباشر للجدول | ok: `user cannot self-promote role`، و`onboarding cannot run twice` |

## دورة العمليات
| الخطوة | مُختبرة في |
|---|---|
| إنشاء طلب (مع روشتة) | security: `ben uploads rx`، و`request without uploaded rx refused` |
| إضافة تبرع، ومراجعته، وقبوله أو رفضه | security: `# donations`، و`# reject / appeal` |
| المخزون والمطابقة | inventory: `# catalog quantities`، و`# matching` |
| حجز الكمية (كاملة أو جزئية) والإلغاء | inventory: `# reservations`، و`# release` |
| QR: إنشاؤه والتحقق منه والتسليم، ومنع إعادة الاستخدام | security: `QR payload confirms handover`، و`code cannot be reused`، و`wrong code rejected` |
| التسليم يستهلك الكمية المحجوزة بالضبط | inventory: `# handover consumes exactly the reserved boxes` |
| انتهاء الصلاحية | inventory: `# expired stock is never handed over` |
| طلب استكمال بيانات | security: `needs_info without text refused` |
| فشل التسليم | جدول `handover_failures` + security |
| الطلبات المكررة | security: `duplicate_prescription_other_account` |
| العمليات المتزامنة | race: آخر علبة يفوز بها حجز واحد من 10، ومسحا QR متزامنان ينتج عنهما تسليم واحد |
| سجل التدقيق | security: `# admin MFA / audit`، وstaff_tools: `scope change audited` |

## لم يُختبر
- دخول فعلي إلى التطبيق واللوحة بكل دور، والإشعارات الفعلية (FCM/APNs)، ورفع ملف حقيقي من جهاز. السبب: لا توجد حسابات اختبار على مشروع Supabase، ولا جهاز متصل. **لم أنشئ حسابات اختبار على الإنتاج**، لأن ذلك تعديل لبيانات حقيقية ويحتاج موافقتك.
- **مقترح:** مشروع Supabase تجريبي مجاني، تُستعاد عليه النسخة الاحتياطية، ويُنشأ فيه حساب لكل دور.
