-- =============================================================================
-- Public pages: Transparency + Medication donation policy
--
-- Two new app_pages slugs, editable from the admin panel like the others.
-- The default text describes only what the system actually enforces (see
-- the referenced functions); it contains no statistics. Have it reviewed by
-- the project's pharmacist / legal adviser before launch.
-- Safe on live data: widens a CHECK constraint, inserts two rows if missing.
-- =============================================================================
begin;

do $$
declare c text;
begin
  for c in
    select con.conname from pg_constraint con
    where con.conrelid = 'public.app_pages'::regclass and con.contype = 'c'
      and pg_get_constraintdef(con.oid) like '%slug%'
  loop
    execute format('alter table public.app_pages drop constraint %I', c);
  end loop;
end $$;

alter table public.app_pages add constraint app_pages_slug_check
  check (slug in ('about_us', 'about_app', 'privacy', 'security', 'terms', 'medical',
                  'transparency', 'donation_policy'));

insert into public.app_pages (slug, title_ar, title_en, body_ar, body_en) values
('transparency', 'الشفافية: كيف نعمل', 'Transparency: how we work',
'كيف تتم مراجعة التبرعات؟
المتبرع يسجّل الدواء بصوره ويختار صيدلية معتمدة لتسليمه. صيدلي هذه الصيدلية يراجع البيانات، ثم يفحص العبوة بنفسه عند استلامها: تاريخ الصلاحية، سلامة العبوة، ظروف التخزين، وأن الدواء ليس من الأدوية المقيدة. لا يظهر الدواء للمستفيدين إلا بعد اجتياز كل هذه الخطوات، وأي رفض يكون بسبب مكتوب يصل للمتبرع.

من المسؤول عن المراجعة؟
صيادلة مرخّصون يعملون في صيدليات راجعت الإدارة ترخيصها واعتمدتها. الأطباء الموثّقون يراجعون فقط الطلبات المحالة إليهم طبيًا، ولا يصرفون أدوية. لا يُفعَّل أي حساب مهني قبل مراجعة الترخيص.

كيف تتم مطابقة الطلبات؟
النظام يقترح على صيدلي المنشأة الأدوية المتاحة في مخزونها بنفس الاسم أو نفس المادة الفعالة، ويوضح أوجه الاختلاف (التركيز، الشكل الدوائي، الكمية، الصلاحية). النظام لا يستبدل دواء بآخر من تلقاء نفسه: أي بديل يحتاج قرار صيدلي المنشأة وسببًا مكتوبًا يُسجَّل. والكمية تُحجز للطلب بحيث لا يمكن حجز نفس العلبة لطلبين.

كيف يتم التسليم؟
داخل الصيدلية فقط، وليس بين الأفراد مباشرة. المستفيد يعرض إيصال QR خاصًا بطلبه، يُستخدم مرة واحدة، والصيدلي يسلّم الكمية المحجوزة فقط. الصرف كله يظل متوقفًا حتى تفعّله الإدارة.

كيف تُحمى بياناتك؟
الروشتات وصور الأدوية والتراخيص محفوظة في تخزين خاص، وتُفتح بروابط مؤقتة لمن له صلاحية فقط. الطبيب لا يرى رقم هاتفك أو عنوانك. كل اطلاع على مستند طبي من غير صاحبه يُسجَّل. إشعارات الهاتف لا تعرض اسم الدواء أو تفاصيل طبية على شاشة القفل.

كيف نتعامل مع الشكاوى؟
من «الشكاوى والاقتراحات» داخل التطبيق يصل طلبك للإدارة وتتابع الرد. إذا رُفض طلب دواء يمكنك التظلم مرة واحدة ويراجعه المدير. كل قرار على طلب أو تبرع أو حساب يُسجَّل في سجل عمليات لا يمكن تعديله أو حذفه.',
'How are donations reviewed?
The donor registers the medicine with photos and picks an approved pharmacy. That pharmacy''s pharmacist reviews the details, then inspects the box in person on receipt: expiry date, intact packaging, storage conditions, and that it is not a restricted medicine. A medicine is shown to beneficiaries only after all these steps; any rejection comes with a written reason.

Who is responsible?
Licensed pharmacists working in pharmacies whose licence the administration reviewed and approved. Verified doctors only review requests referred to them, and never dispense. No professional account is activated before its licence is reviewed.

How are requests matched?
The system suggests medicines from the facility''s stock with the same name or active ingredient and shows the differences (strength, dosage form, quantity, expiry). It never substitutes one medicine for another by itself: a substitute needs the facility pharmacist''s decision and a written, recorded reason. Quantities are reserved so the same box can never be promised twice.

How does handover work?
At the pharmacy only, never directly between people. The beneficiary shows a one-time QR receipt and the pharmacist hands over the reserved quantity only. Dispensing stays off until the administration enables it.

How is your data protected?
Prescriptions, medicine photos and licences are kept in private storage and opened through short-lived links by authorised people only. Doctors never see your phone number or address. Every view of a medical document by someone other than its owner is logged. Phone notifications never show medicine names or medical details on the lock screen.

How are complaints handled?
Use “Complaints & suggestions” in the app; the administration replies there. A rejected request can be appealed once and is reviewed by an administrator. Every decision on a request, donation or account is kept in an audit log that cannot be edited or deleted.'),
('donation_policy', 'سياسة التبرع بالأدوية', 'Medication donation policy',
'ما الذي يمكن التبرع به؟
- دواء صلاحيته لا تقل عن شهرين من وقت التسجيل.
- عبوة سليمة، محفوظة في الظروف المكتوبة عليها.
- ليس من الأدوية المقيدة أو التي تحتاج تداولًا خاصًا.
- من 1 إلى 100 علبة في التبرع الواحد، مع صورة واحدة على الأقل للعبوة وتاريخ الصلاحية.

كيف يتم التبرع؟
- التسليم يكون لصيدلية معتمدة على التطبيق فقط، ولا يتم تسليم أي دواء لشخص مباشرة.
- يمكنك سحب تبرعك قبل أن تبدأ الصيدلية مراجعته.
- الصيدلي قد يرفض التبرع بعد الفحص الفعلي، ويصلك السبب.

التبرع مجاني بالكامل، ولا يُسمح بأي مقابل مادي للمتبرع أو للمستفيد.
بيانات المتبرع لا تظهر للمستفيدين أبدًا.',
'What can be donated?
- Medicine with at least two months left before expiry at registration.
- Intact packaging, stored as its label says.
- Not a restricted medicine or one that needs special handling.
- 1 to 100 boxes per donation, with at least one photo of the box and expiry date.

How does donating work?
- Medicines are handed in at an approved pharmacy on the app only, never to a person directly.
- You can withdraw a donation before the pharmacy starts reviewing it.
- The pharmacist may reject a donation after inspecting it; you will get the reason.

Donating is completely free: no payment of any kind to donors or beneficiaries.
Donor details are never shown to beneficiaries.')
on conflict (slug) do nothing;

commit;
