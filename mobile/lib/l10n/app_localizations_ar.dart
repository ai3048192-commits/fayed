// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'حياة لغيرك';

  @override
  String get appFullName => 'حياة لغيرك | Life for Others';

  @override
  String get tagline => 'الخير اللي عندك.. حياة لغيرك.';

  @override
  String get commonContinue => 'متابعة';

  @override
  String get commonNext => 'التالي';

  @override
  String get commonBack => 'رجوع';

  @override
  String get commonSkip => 'تخطي';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get commonConfirm => 'تأكيد';

  @override
  String get commonSave => 'حفظ';

  @override
  String get commonSubmit => 'إرسال';

  @override
  String get commonRetry => 'إعادة المحاولة';

  @override
  String get commonClose => 'إغلاق';

  @override
  String get commonSeeAll => 'عرض الكل';

  @override
  String get commonOptional => 'اختياري';

  @override
  String get commonRequiredField => 'هذا الحقل مطلوب';

  @override
  String get commonLoading => 'جارٍ التحميل…';

  @override
  String get commonYes => 'نعم';

  @override
  String get commonNo => 'لا';

  @override
  String get commonShowPassword => 'إظهار كلمة المرور';

  @override
  String get commonHidePassword => 'إخفاء كلمة المرور';

  @override
  String get commonCamera => 'الكاميرا';

  @override
  String get commonGallery => 'معرض الصور';

  @override
  String get commonDone => 'تم';

  @override
  String get errorGeneric => 'حدث خطأ غير متوقع. حاول مرة أخرى.';

  @override
  String get errorNetwork => 'تعذر الاتصال. تحقق من الإنترنت وحاول مرة أخرى.';

  @override
  String get errorPermission => 'ليست لديك صلاحية لتنفيذ هذا الإجراء.';

  @override
  String get errorRateLimited => 'يمكنك إرسال طلب جديد بعد بضع دقائق.';

  @override
  String get errorAuthInvalid => 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';

  @override
  String get errorTooManyAttempts =>
      'محاولات كثيرة. انتظر قليلًا ثم حاول مرة أخرى.';

  @override
  String get errorEmailInUse =>
      'تعذر إنشاء الحساب بهذا البريد. جرّب تسجيل الدخول أو استعادة كلمة المرور.';

  @override
  String get errorOtpInvalid => 'الرمز غير صحيح أو انتهت صلاحيته.';

  @override
  String get errorPhoneInUse => 'رقم الهاتف مرتبط بحساب آخر.';

  @override
  String get errorEmailNotConfirmed =>
      'يجب تأكيد بريدك الإلكتروني أولًا. افتح الرسالة التي أرسلناها لك ثم سجّل الدخول.';

  @override
  String get offlineTitle => 'لا يوجد اتصال بالإنترنت';

  @override
  String get offlineBody =>
      'بعض البيانات قد لا تكون محدّثة. سنعيد المحاولة تلقائيًا عند عودة الاتصال.';

  @override
  String get configMissingTitle => 'التطبيق غير مُهيأ بعد';

  @override
  String get configMissingBody =>
      'لم يتم ضبط إعدادات الاتصال بالخادم لهذه النسخة. راجع ملف mobile/README.md.';

  @override
  String get onboarding1Title => 'دواؤك الفائض.. أمل لغيرك';

  @override
  String get onboarding1Body =>
      'تبرّع بالأدوية التي لم تعد تحتاجها بدل أن تنتهي صلاحيتها في الدرج.';

  @override
  String get onboarding2Title => 'مراجعة صيدلي مرخّص';

  @override
  String get onboarding2Body =>
      'كل دواء يُفحص ويُعتمد من صيدلية أو جهة مرخّصة قبل أن يصبح متاحًا.';

  @override
  String get onboarding3Title => 'تصل لمن يحتاجها فعلًا';

  @override
  String get onboarding3Body =>
      'طلبات المستفيدين تُراجع بعناية، ويتم الاستلام من جهة معتمدة فقط.';

  @override
  String get onboardingStart => 'ابدأ الآن';

  @override
  String get authLoginTitle => 'أهلًا بعودتك';

  @override
  String get authLoginSubtitle => 'سجّل دخولك لمتابعة تبرعاتك وطلباتك';

  @override
  String get authEmail => 'البريد الإلكتروني';

  @override
  String get authPassword => 'كلمة المرور';

  @override
  String get authLogin => 'تسجيل الدخول';

  @override
  String get authNoAccount => 'ليس لديك حساب؟';

  @override
  String get authCreateAccount => 'إنشاء حساب';

  @override
  String get authHaveAccount => 'لديك حساب بالفعل؟';

  @override
  String get authForgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get authResetSent =>
      'إذا كان البريد مسجلًا لدينا فستصلك رسالة لاستعادة كلمة المرور.';

  @override
  String get authCheckEmail =>
      'تم إنشاء الحساب. أرسلنا رسالة تأكيد إلى بريدك؛ افتحها ثم سجّل الدخول.';

  @override
  String get authRegisterTitle => 'إنشاء حساب جديد';

  @override
  String get authRegisterSubtitle => 'خطوة صغيرة لبداية خير كبير';

  @override
  String get authFullName => 'الاسم الكامل';

  @override
  String get authConfirmPassword => 'تأكيد كلمة المرور';

  @override
  String get authPasswordHint =>
      '12 حرفًا على الأقل. يمكنك استخدام عبارة يسهل تذكرها.';

  @override
  String get authPasswordTooShort =>
      'كلمة المرور يجب أن تكون 12 حرفًا على الأقل.';

  @override
  String get authPasswordCommon => 'كلمة المرور شائعة جدًا. اختر كلمة أقوى.';

  @override
  String get authPasswordMismatch => 'كلمتا المرور غير متطابقتين.';

  @override
  String get authEmailInvalid => 'أدخل بريدًا إلكترونيًا صحيحًا.';

  @override
  String get authAcceptTerms => 'أوافق على الشروط وسياسة الخصوصية';

  @override
  String get authMustAcceptTerms => 'يجب الموافقة على الشروط وسياسة الخصوصية.';

  @override
  String get authLogout => 'تسجيل الخروج';

  @override
  String get authLogoutConfirm => 'هل تريد تسجيل الخروج؟';

  @override
  String get roleChooseTitle => 'كيف تريد أن تشارك؟';

  @override
  String get roleChooseSubtitle =>
      'يمكنك تغيير الاختيار لاحقًا بين المتبرع والمستفيد.';

  @override
  String get roleDonor => 'متبرع';

  @override
  String get roleDonorDesc => 'لدي أدوية فائضة وأريد التبرع بها';

  @override
  String get roleBeneficiary => 'مستفيد';

  @override
  String get roleBeneficiaryDesc => 'أحتاج دواءً ولا أستطيع تحمل تكلفته';

  @override
  String get rolePharmacist => 'صيدلي / صيدلية';

  @override
  String get rolePharmacistDesc => 'جهة مرخّصة تستقبل الأدوية وتراجعها';

  @override
  String get roleDoctor => 'طبيب استشاري';

  @override
  String get roleDoctorDesc => 'مراجعة طبية للطلبات المحالة';

  @override
  String get roleCharity => 'جمعية خيرية';

  @override
  String get roleCharityDesc => 'المساعدة في التحقق والتوزيع';

  @override
  String get roleAdmin => 'الإدارة';

  @override
  String get roleProfessionalNote =>
      'الحسابات المهنية لا تُفعّل إلا بعد مراجعة المستندات من الإدارة.';

  @override
  String get governorate => 'المحافظة';

  @override
  String get governorateChoose => 'اختر المحافظة';

  @override
  String get otpTitle => 'تأكيد رقم الهاتف';

  @override
  String get otpSubtitle =>
      'نحتاج لتأكيد رقمك لحماية المنصة من الطلبات الوهمية.';

  @override
  String get otpPhone => 'رقم الهاتف المحمول';

  @override
  String get otpPhoneHint => 'مثال: 01012345678';

  @override
  String get otpPhoneInvalid => 'أدخل رقم هاتف مصري صحيحًا.';

  @override
  String get otpSend => 'إرسال الرمز';

  @override
  String get otpCode => 'رمز التحقق';

  @override
  String otpSentTo(String phone) {
    return 'أرسلنا رمزًا مكونًا من 6 أرقام إلى $phone';
  }

  @override
  String get otpVerify => 'تأكيد';

  @override
  String get otpResend => 'إعادة إرسال الرمز';

  @override
  String otpResendIn(int seconds) {
    return 'إعادة الإرسال بعد $seconds ث';
  }

  @override
  String get otpVerified => 'تم تأكيد رقم الهاتف';

  @override
  String get otpRequiredTitle => 'تأكيد الهاتف مطلوب';

  @override
  String get otpRequiredBody =>
      'لإرسال طلب أو تبرع، يجب تأكيد رقم هاتفك أولًا.';

  @override
  String get pendingTitle => 'حسابك قيد المراجعة';

  @override
  String get pendingBody =>
      'شكرًا لانضمامك. ستراجع الإدارة بياناتك ومستنداتك المهنية، وسنخطرك فور التفعيل.';

  @override
  String get pendingCompleteProfile => 'استكمال البيانات المهنية';

  @override
  String get pendingStepsTitle => 'خطوات تفعيل حسابك';

  @override
  String get pendingStepAccount => 'إنشاء الحساب واختيار نوعه';

  @override
  String get pendingStepAccountDesc =>
      'البريد الإلكتروني، الاسم، المحافظة ونوع الحساب';

  @override
  String get pendingStepProfile => 'البيانات المهنية والترخيص';

  @override
  String get pendingStepProfileDesc =>
      'التخصص، رقم القيد بالنقابة، جهة العمل وصورة الكارنيه أو الترخيص';

  @override
  String get pendingStepFacility => 'تسجيل الصيدلية / الجمعية';

  @override
  String get pendingStepFacilityDesc =>
      'اسم الجهة، المحافظة، العنوان، الهاتف ورقم ترخيص الجهة';

  @override
  String get pendingStepReview => 'مراجعة الإدارة والتفعيل';

  @override
  String get pendingStepReviewDesc =>
      'تراجع الإدارة المستندات وتفعّل الحساب، وتصلك رسالة فور التفعيل';

  @override
  String get pendingStepDone => 'تم';

  @override
  String get pendingStepStart => 'ابدأ';

  @override
  String get pendingStepEdit => 'تعديل';

  @override
  String get pendingStepWaiting => 'قيد المراجعة';

  @override
  String get suspendedTitle => 'الحساب موقوف';

  @override
  String get suspendedBody =>
      'تم إيقاف هذا الحساب. تواصل مع الدعم لمزيد من المعلومات.';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navSearch => 'البحث';

  @override
  String get navMyRequests => 'طلباتي';

  @override
  String get navNotifications => 'الإشعارات';

  @override
  String get navAccount => 'حسابي';

  @override
  String get navDonate => 'تبرع';

  @override
  String get navMyDonations => 'تبرعاتي';

  @override
  String get navDashboard => 'لوحة التحكم';

  @override
  String get navTasks => 'المهام';

  @override
  String get navHistory => 'السجل';

  @override
  String get navAdmin => 'الإدارة';

  @override
  String homeGreeting(String name) {
    return 'أهلًا، $name';
  }

  @override
  String get homeMessageBeneficiary =>
      'نحن هنا لنساعدك في الوصول لدوائك بأمان.';

  @override
  String get homeMessageDonor => 'تبرعك القادم قد يكون سببًا في شفاء أحدهم.';

  @override
  String get homeSearchHint => 'ابحث باسم الدواء أو المادة الفعالة';

  @override
  String get homeNeedMedicine => 'محتاج دواء';

  @override
  String get homeNeedMedicineSub => 'قدّم طلبًا وسنراجعه';

  @override
  String get homeHaveSurplus => 'عندي دواء فائض';

  @override
  String get homeHaveSurplusSub => 'تبرّع عبر جهة معتمدة';

  @override
  String get homeServices => 'كل الخدمات';

  @override
  String get homeLocationUnset => 'اختر محافظتك';

  @override
  String get homeBanner1Title => 'دواك الزيادة';

  @override
  String get homeBanner1Accent => 'ينقذ غيرك';

  @override
  String get homeBanner1Sub => 'تبرّع بأدويتك السليمة عن طريق صيدلية معتمدة';

  @override
  String get homeBanner1Cta => 'تبرّع الآن';

  @override
  String get homeBanner2Title => 'محتاج دوا؟';

  @override
  String get homeBanner2Accent => 'اطلبه مجانًا';

  @override
  String get homeBanner2Sub => 'قدّم طلبك وصيدلي مرخّص هيراجعه';

  @override
  String get homeBanner2Cta => 'اطلب دوا';

  @override
  String get homeBanner3Title => 'أقرب صيدلية';

  @override
  String get homeBanner3Accent => 'مشاركة جنبك';

  @override
  String get homeBanner3Sub => 'اعرف أماكن التسليم والاستلام في محافظتك';

  @override
  String get homeBanner3Cta => 'افتح الخريطة';

  @override
  String get homePerkFree => 'مجاني تمامًا';

  @override
  String get homePerkVerified => 'مراجعة صيدلي';

  @override
  String get homePerkSafe => 'آمن وموثوق';

  @override
  String get homeAvailable => 'أدوية معتمدة ومتاحة';

  @override
  String get homeFacilities => 'جهات مشاركة';

  @override
  String get homeLatestUpdates => 'آخر التحديثات';

  @override
  String get homeHowItWorks => 'كيف يعمل حياة لغيرك؟';

  @override
  String get how1 => 'تسجّل التبرع بالدواء وتسلّمه لصيدلية معتمدة';

  @override
  String get how2 => 'يفحص الصيدلي الصلاحية والعبوة وظروف التخزين';

  @override
  String get how3 => 'يُعرض الدواء المعتمد فقط للمستفيدين';

  @override
  String get how4 => 'يُراجع طلب المستفيد ويُستلم الدواء من الجهة المعتمدة';

  @override
  String get homeImpact => 'أثر المنصة';

  @override
  String get homeImpactAvailable => 'دواء متاح';

  @override
  String get homeImpactFacilities => 'جهة معتمدة';

  @override
  String get homeNoUpdates => 'لا توجد تحديثات بعد';

  @override
  String get searchTitle => 'البحث عن دواء';

  @override
  String get searchHint => 'اسم الدواء أو المادة الفعالة';

  @override
  String get searchAllGovernorates => 'كل المحافظات';

  @override
  String get searchNoResults => 'لا توجد نتائج مطابقة';

  @override
  String get searchNoResultsBody =>
      'لم نجد دواءً معتمدًا بهذا الاسم الآن. يمكنك تقديم طلب وسنخطرك عند توفره.';

  @override
  String get searchRequestInstead => 'قدّم طلبًا لهذا الدواء';

  @override
  String get searchEmptyCatalog => 'لا توجد أدوية معتمدة متاحة حاليًا';

  @override
  String get searchEmptyCatalogBody =>
      'الأدوية تظهر هنا فقط بعد فحصها واعتمادها من صيدلية مرخّصة.';

  @override
  String get medicineDetails => 'تفاصيل الدواء';

  @override
  String get medicineName => 'اسم الدواء';

  @override
  String get medicineNameHint => 'مثال: Concor 5mg';

  @override
  String get activeIngredient => 'المادة الفعالة';

  @override
  String get strength => 'التركيز';

  @override
  String get strengthHint => 'مثال: 500 مجم';

  @override
  String get dosageForm => 'الشكل الدوائي';

  @override
  String get quantity => 'الكمية (عدد العبوات)';

  @override
  String get category => 'الفئة';

  @override
  String get expiry => 'تاريخ الصلاحية';

  @override
  String get expiryMonth => 'الشهر';

  @override
  String get expiryYear => 'السنة';

  @override
  String get expiryTooSoon =>
      'يجب أن تكون الصلاحية بعد شهرين على الأقل من الشهر الحالي.';

  @override
  String get availableAt => 'متاح لدى';

  @override
  String get approvedByFacility => 'تم فحصه واعتماده من جهة مرخّصة';

  @override
  String get medicalDisclaimer =>
      'لا تستخدم أي دواء دون استشارة طبيب. الصرف يتم فقط عبر صيدلي في جهة معتمدة.';

  @override
  String get requestThisMedicine => 'اطلب هذا الدواء';

  @override
  String get reportProblem => 'الإبلاغ عن مشكلة';

  @override
  String get formTablets => 'أقراص';

  @override
  String get formCapsules => 'كبسولات';

  @override
  String get formSyrup => 'شراب';

  @override
  String get formInjection => 'حقن';

  @override
  String get formCream => 'كريم / مرهم';

  @override
  String get formDrops => 'قطرة';

  @override
  String get formInhaler => 'بخاخ';

  @override
  String get formOther => 'أخرى';

  @override
  String get donateTitle => 'إضافة تبرع';

  @override
  String get donateStepMedicine => 'بيانات الدواء';

  @override
  String get donateStepPhotos => 'صور الدواء';

  @override
  String get donateStepDropoff => 'جهة التسليم';

  @override
  String get donateStepReview => 'المراجعة';

  @override
  String get donateRulesTitle => 'قبل أن تتبرع';

  @override
  String get donateRule1 => 'العبوة أصلية ومغلقة والشرائط سليمة';

  @override
  String get donateRule2 => 'الصلاحية متبقية لشهرين على الأقل';

  @override
  String get donateRule3 =>
      'لا أدوية سائلة مفتوحة أو أدوية تحتاج تبريدًا مستمرًا';

  @override
  String get donateRule4 => 'التبرع مجاني تمامًا ولا يُقبل أي مقابل';

  @override
  String get donateRulesAccept => 'أؤكد أن الدواء يطابق الشروط';

  @override
  String get storageNote => 'ملاحظات التخزين';

  @override
  String get storageNoteHint =>
      'مثال: محفوظ في درجة حرارة الغرفة بعيدًا عن الشمس';

  @override
  String get photosHint => 'أضف من 1 إلى 4 صور واضحة للعبوة وتاريخ الصلاحية';

  @override
  String get photosAdd => 'إضافة صورة';

  @override
  String get photosRequired => 'أضف صورة واحدة على الأقل';

  @override
  String get photoTooLarge => 'حجم الصورة أكبر من 5 ميجابايت';

  @override
  String get dropoffHint =>
      'اختر الصيدلية أو الجهة المعتمدة التي ستسلّم إليها الدواء. لا يتم التسليم بين الأفراد.';

  @override
  String get dropoffNone => 'لا توجد جهات معتمدة في هذه المحافظة بعد';

  @override
  String get donateSubmit => 'إرسال التبرع للمراجعة';

  @override
  String get donateSuccessTitle => 'تم إرسال تبرعك';

  @override
  String get donateSuccessBody =>
      'ستراجع الصيدلية بياناتك. سلّم الدواء للجهة المختارة عندما يُطلب منك ذلك.';

  @override
  String get myDonations => 'تبرعاتي';

  @override
  String get myDonationsEmpty => 'لم تضف أي تبرعات بعد';

  @override
  String get myDonationsEmptyBody => 'ابدأ بأول تبرع، وتابع حالته خطوة بخطوة.';

  @override
  String get donationDetails => 'تفاصيل التبرع';

  @override
  String get withdrawDonation => 'سحب التبرع';

  @override
  String get withdrawConfirm => 'هل تريد سحب هذا التبرع؟';

  @override
  String get requestTitle => 'طلب دواء';

  @override
  String get requestStepMedicine => 'الدواء المطلوب';

  @override
  String get requestStepPrescription => 'الروشتة';

  @override
  String get requestStepContact => 'بيانات التواصل';

  @override
  String get requestStepFacility => 'جهة الاستلام';

  @override
  String get requestForSomeoneElse => 'أطلب لشخص آخر';

  @override
  String get patientName => 'اسم المريض';

  @override
  String get relation => 'صلة القرابة';

  @override
  String get notes => 'ملاحظات';

  @override
  String get notesHint => 'أي معلومات تساعد في مراجعة الطلب';

  @override
  String get requiresPrescription => 'هذا الدواء يحتاج روشتة';

  @override
  String get prescriptionHint =>
      'ارفع صورة واضحة للروشتة (حتى 3 ملفات). تُعرض فقط للمختصين المكلّفين بطلبك.';

  @override
  String get prescriptionAdd => 'رفع الروشتة';

  @override
  String get prescriptionRequired => 'الروشتة مطلوبة لهذا الدواء';

  @override
  String get contactName => 'الاسم بالكامل';

  @override
  String get contactAddress => 'العنوان (المنطقة)';

  @override
  String get contactPrivacy =>
      'بياناتك لا تظهر للطبيب، وتظهر فقط للصيدلي المسؤول عن طلبك.';

  @override
  String get facilityChoose => 'اختر جهة الاستلام';

  @override
  String get requestSubmit => 'إرسال الطلب';

  @override
  String get requestSuccessTitle => 'تم إرسال طلبك';

  @override
  String get requestSuccessBody =>
      'سيتم مراجعة الطلب من مختص. تابع الحالة من «طلباتي».';

  @override
  String get myRequests => 'طلباتي';

  @override
  String get myRequestsEmpty => 'لا توجد طلبات بعد';

  @override
  String get myRequestsEmptyBody => 'عندما تقدم طلبًا ستتابع حالته هنا.';

  @override
  String get requestDetails => 'تفاصيل الطلب';

  @override
  String get requestTimeline => 'سجل التحديثات';

  @override
  String get approvedPickupBody =>
      'تمت الموافقة على طلبك. يُصرف الدواء فقط من خلال الصيدلي في الجهة المعتمدة المختارة، مع إبراز إثبات الهوية.';

  @override
  String get cancelRequest => 'إلغاء الطلب';

  @override
  String get cancelRequestConfirm => 'هل تريد إلغاء هذا الطلب؟';

  @override
  String get infoRequested => 'مطلوب معلومات إضافية';

  @override
  String get infoResponse => 'ردك';

  @override
  String get sendResponse => 'إرسال الرد';

  @override
  String get rejectionReason => 'سبب الرفض';

  @override
  String get appeal => 'تقديم اعتراض';

  @override
  String get appealReason => 'سبب الاعتراض';

  @override
  String get appealHint =>
      'اشرح لماذا تعتقد أن القرار يحتاج مراجعة (10 أحرف على الأقل)';

  @override
  String get appealSent => 'تم إرسال الاعتراض وسيُراجع من الإدارة';

  @override
  String get appealUsed => 'تم استخدام حق الاعتراض لهذا الطلب';

  @override
  String get statusSubmitted => 'تم الإرسال';

  @override
  String get statusUnderReview => 'قيد المراجعة';

  @override
  String get statusNeedsInfo => 'مطلوب استكمال';

  @override
  String get statusMedicalReview => 'مراجعة طبية';

  @override
  String get statusPharmacyReview => 'مراجعة صيدلانية';

  @override
  String get statusApproved => 'معتمد';

  @override
  String get statusRejected => 'مرفوض';

  @override
  String get statusAppealed => 'اعتراض قيد المراجعة';

  @override
  String get statusFulfilled => 'تم الصرف';

  @override
  String get statusCancelled => 'ملغي';

  @override
  String get statusAccepted => 'مقبول';

  @override
  String get statusReceived => 'تم الاستلام بالصيدلية';

  @override
  String get statusAvailable => 'متاح للمستفيدين';

  @override
  String get statusDispensed => 'تم الصرف';

  @override
  String get statusWithdrawn => 'مسحوب';

  @override
  String get statusWithdrawnByFacility => 'أُزيل من القائمة';

  @override
  String get statusPending => 'قيد المراجعة';

  @override
  String get statusActive => 'مفعّل';

  @override
  String get statusSuspended => 'موقوف';

  @override
  String get staffDashboard => 'لوحة التحكم';

  @override
  String get staffQueueNew => 'جديدة';

  @override
  String get staffQueueInReview => 'قيد المراجعة';

  @override
  String get staffQueueNeedsInfo => 'تحتاج استكمال';

  @override
  String get staffQueueDone => 'منتهية';

  @override
  String get staffTotalAssigned => 'إجمالي المحال إليك';

  @override
  String get staffRequests => 'طلبات الأدوية';

  @override
  String get staffDonations => 'التبرعات الواردة';

  @override
  String get staffNoTasks => 'لا توجد مهام حاليًا';

  @override
  String get staffNoTasksBody => 'ستظهر هنا الطلبات والتبرعات المحالة إليك.';

  @override
  String get staffHistoryEmpty => 'لا يوجد سجل بعد';

  @override
  String get reviewRequest => 'مراجعة الطلب';

  @override
  String get reviewDonation => 'مراجعة التبرع';

  @override
  String get reviewDocuments => 'المستندات الطبية';

  @override
  String get reviewNoDocuments => 'لا توجد مستندات مرفقة';

  @override
  String get reviewDocumentLoadFailed => 'تعذر عرض المستند';

  @override
  String get reviewInternalNotes => 'ملاحظات مهنية داخلية';

  @override
  String get reviewAddNote => 'إضافة ملاحظة';

  @override
  String get reviewNoteHint => 'تظهر للمراجعين فقط، ولا تظهر للمستفيد';

  @override
  String get reviewRiskFlags => 'مؤشرات تحتاج انتباه';

  @override
  String get riskDuplicatePrescription =>
      'نفس صورة الروشتة استُخدمت في طلب آخر';

  @override
  String get riskManyRequests => 'عدد كبير من الطلبات من نفس الحساب مؤخرًا';

  @override
  String get riskNoPrescription => 'دواء يحتاج روشتة بدون مرفقات';

  @override
  String get riskNone =>
      'لا توجد مؤشرات خطر تلقائية. القرار النهائي يعود للمراجع.';

  @override
  String get riskAutoNote =>
      'المؤشرات مساعدة فقط ولا تعني الرفض. لا يُعتمد أي طلب آليًا.';

  @override
  String get actionStartReview => 'بدء المراجعة';

  @override
  String get actionApprove => 'اعتماد';

  @override
  String get actionApproveMedical => 'اعتماد المراجعة الطبية';

  @override
  String get actionReject => 'رفض';

  @override
  String get actionRequestInfo => 'طلب معلومات إضافية';

  @override
  String get actionSendToDoctor => 'إحالة لمراجعة طبية';

  @override
  String get actionSendToPharmacy => 'تحويل لمراجعة صيدلانية';

  @override
  String get actionFulfil => 'تسجيل الصرف';

  @override
  String get actionAccept => 'قبول التبرع';

  @override
  String get actionMarkReceived => 'تأكيد الاستلام';

  @override
  String get actionMakeAvailable => 'إتاحة للمستفيدين';

  @override
  String get actionUnlist => 'إزالة من القائمة';

  @override
  String get actionReasonHint => 'اكتب السبب بوضوح (5 أحرف على الأقل)';

  @override
  String get actionInfoHint => 'ما المطلوب من المستفيد؟';

  @override
  String get actionDone => 'تم تحديث الحالة';

  @override
  String get dispensingDisabled =>
      'الصرف الفعلي غير مفعّل بعد على المنصة حتى اعتماد المسار القانوني والطبي.';

  @override
  String get doctorScopeNote =>
      'المراجعة الطبية لا تتضمن تشخيصًا أو إصدار وصفات، ولا تعتمد صرف الدواء.';

  @override
  String get checksTitle => 'فحص الصيدلي';

  @override
  String get checkExpiry => 'الصلاحية مطابقة ومتبقية لفترة كافية';

  @override
  String get checkPackaging => 'العبوة أصلية وسليمة';

  @override
  String get checkStorage => 'ظروف التخزين مناسبة';

  @override
  String get checkNotRestricted => 'ليس من الأدوية المقيدة أو المخدرة';

  @override
  String get batchNumber => 'رقم التشغيلة';

  @override
  String get checksRequired => 'يجب تأكيد جميع الفحوصات قبل القبول';

  @override
  String get adminTitle => 'الإدارة';

  @override
  String get adminMobileNote =>
      'هذه نسخة مختصرة للمتابعة السريعة. لوحة الإدارة الكاملة على الويب.';

  @override
  String get adminPendingAccounts => 'حسابات بانتظار الاعتماد';

  @override
  String get adminPendingFacilities => 'جهات بانتظار الاعتماد';

  @override
  String get adminNoPending => 'لا توجد حسابات بانتظار الاعتماد';

  @override
  String get adminAwaitingDoctor => 'طلبات بانتظار إسناد طبيب';

  @override
  String get adminAppeals => 'اعتراضات';

  @override
  String get adminActivate => 'تفعيل';

  @override
  String get adminRejectAccount => 'رفض';

  @override
  String get adminSuspend => 'إيقاف';

  @override
  String get adminAssignDoctor => 'إسناد لطبيب';

  @override
  String get adminChooseDoctor => 'اختر الطبيب';

  @override
  String get adminFacility => 'الجهة التابع لها';

  @override
  String get adminStatUsers => 'المستخدمون';

  @override
  String get adminStatOpenRequests => 'طلبات مفتوحة';

  @override
  String get adminStatDonations => 'تبرعات';

  @override
  String get notificationsTitle => 'الإشعارات';

  @override
  String get notificationsEmpty => 'لا توجد إشعارات';

  @override
  String get notificationsEmptyBody =>
      'سنخطرك هنا بأي تحديث على طلباتك وتبرعاتك.';

  @override
  String get notificationsMarkAllRead => 'تحديد الكل كمقروء';

  @override
  String get profileTitle => 'حسابي';

  @override
  String get profileEdit => 'تعديل البيانات';

  @override
  String get profilePhone => 'الهاتف';

  @override
  String get profilePhoneNotVerified => 'غير مؤكد';

  @override
  String get profileVerifyPhone => 'تأكيد الهاتف';

  @override
  String profileSwitchRole(String role) {
    return 'التبديل إلى $role';
  }

  @override
  String get profileProfessional => 'البيانات المهنية';

  @override
  String get profileDeleteAccount => 'طلب حذف الحساب والبيانات';

  @override
  String get profileDeleteConfirm =>
      'سيتم إرسال طلب حذف حسابك وبياناتك للإدارة، وتنفيذه خلال 30 يومًا وفق سياسة الاحتفاظ بالبيانات. هل أنت متأكد؟';

  @override
  String get profileDeleteRequested => 'تم استلام طلب حذف الحساب';

  @override
  String get profileSaved => 'تم حفظ البيانات';

  @override
  String get professionalTitle => 'البيانات المهنية';

  @override
  String get professionalSpecialty => 'التخصص';

  @override
  String get professionalLicense => 'رقم الترخيص / القيد المهني';

  @override
  String get professionalWorkplace => 'جهة العمل';

  @override
  String get professionalYears => 'سنوات الخبرة';

  @override
  String get professionalBio => 'نبذة تعريفية';

  @override
  String get professionalLinks => 'روابط مهنية';

  @override
  String get professionalLicenseFiles => 'مستندات الترخيص';

  @override
  String get professionalLicenseFilesHint =>
      'صورة أو PDF لكارنيه النقابة أو الترخيص. تُعرض للإدارة فقط.';

  @override
  String get professionalVerified => 'تم التحقق';

  @override
  String get professionalNotVerified => 'بانتظار التحقق';

  @override
  String get professionalLockedNote =>
      'بيانات الترخيص لا يمكن تعديلها بعد التحقق. تواصل مع الإدارة لأي تصحيح.';

  @override
  String get facilityRegisterTitle => 'تسجيل الجهة';

  @override
  String get facilityName => 'اسم الصيدلية / الجهة';

  @override
  String get facilityAddress => 'العنوان';

  @override
  String get facilityPhone => 'هاتف الجهة';

  @override
  String get facilityLicense => 'رقم ترخيص الجهة';

  @override
  String get facilityTypePharmacy => 'صيدلية';

  @override
  String get facilityTypeCharity => 'جمعية خيرية';

  @override
  String get facilitySubmitted => 'تم إرسال بيانات الجهة للمراجعة';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get settingsTheme => 'المظهر';

  @override
  String get themeSystem => 'حسب النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get settingsNotifications => 'تفضيلات الإشعارات';

  @override
  String get notifRequestUpdates => 'تحديثات الطلبات';

  @override
  String get notifDonationUpdates => 'تحديثات التبرعات';

  @override
  String get notifAvailability => 'توفر دواء طلبته';

  @override
  String get notifAdmin => 'إشعارات إدارية مهمة';

  @override
  String get supportTitle => 'الدعم والمساعدة';

  @override
  String get supportFaq1Q => 'هل يمكنني تسليم الدواء مباشرة لشخص محتاج؟';

  @override
  String get supportFaq1A =>
      'لا. حفاظًا على سلامة المرضى، يتم التسليم والصرف فقط عبر صيدلية أو جهة مرخّصة بعد الفحص.';

  @override
  String get supportFaq2Q => 'لماذا رُفض تبرعي؟';

  @override
  String get supportFaq2A =>
      'يُرفض الدواء إذا كانت صلاحيته قريبة أو العبوة غير سليمة أو ظروف تخزينه غير مناسبة. ستجد السبب في تفاصيل التبرع.';

  @override
  String get supportFaq3Q => 'من يرى روشتتي؟';

  @override
  String get supportFaq3A =>
      'فقط المختصون المكلّفون بطلبك (الصيدلي و/أو الطبيب المراجع) والإدارة عند الحاجة.';

  @override
  String get supportFaq4Q => 'هل الخدمة مجانية؟';

  @override
  String get supportFaq4A =>
      'نعم، حياة لغيرك مبادرة خيرية ولا يُسمح بأي مقابل مادي.';

  @override
  String get supportReport => 'الإبلاغ عن مشكلة';

  @override
  String get reportTitle => 'الإبلاغ عن مشكلة';

  @override
  String get reportType => 'نوع البلاغ';

  @override
  String get reportTypeMedicine => 'دواء مشكوك فيه';

  @override
  String get reportTypeFacility => 'جهة';

  @override
  String get reportTypeRequest => 'طلب أو عملية';

  @override
  String get reportTypeApp => 'مشكلة في التطبيق';

  @override
  String get reportReason => 'العنوان';

  @override
  String get reportDetails => 'التفاصيل';

  @override
  String get reportSent => 'تم إرسال البلاغ. شكرًا لمساعدتك.';

  @override
  String get aboutTitle => 'عن حياة لغيرك';

  @override
  String get aboutBody =>
      'حياة لغيرك مبادرة مجتمعية لتقليل هدر الأدوية وإيصال الأدوية الفائضة السليمة إلى من يحتاجها، عبر صيدليات وجهات مرخّصة، وبمراجعة مختصين.';

  @override
  String get aboutNotPharmacy =>
      'حياة لغيرك ليس صيدلية إلكترونية، ولا يبيع الأدوية، ولا يسمح بتداولها بين الأفراد.';

  @override
  String aboutVersion(String version) {
    return 'الإصدار $version';
  }

  @override
  String get legalTerms => 'الشروط والأحكام';

  @override
  String get legalPrivacy => 'سياسة الخصوصية';

  @override
  String get legalMedical => 'إخلاء المسؤولية الطبية';

  @override
  String get legalDraftNote =>
      'مسودة أولية — يجب مراجعتها قانونيًا قبل الإطلاق.';

  @override
  String get legalTermsBody =>
      '1. حياة لغيرك منصة خيرية تنظيمية ولا تبيع الأدوية.\n2. يُمنع عرض أو طلب أي مقابل مادي.\n3. يتم استلام الأدوية وفحصها وصرفها عبر جهات مرخّصة فقط.\n4. للمنصة والجهات المعتمدة رفض أي دواء أو طلب لا يطابق الضوابط.\n5. يُحظر تقديم بيانات أو مستندات غير صحيحة، وقد يؤدي ذلك لإيقاف الحساب.\n6. يحق للمستخدم الاعتراض مرة واحدة على قرار رفض الطلب.';

  @override
  String get legalPrivacyBody =>
      'نجمع الحد الأدنى من البيانات اللازمة لتشغيل الخدمة: الاسم، رقم الهاتف المؤكد، المحافظة، بيانات الأدوية، والروشتات عند الحاجة.\n\nالروشتات والمستندات الطبية تُخزن بشكل خاص ولا يصل إليها إلا المختصون المكلّفون بطلبك والإدارة عند الحاجة. الطبيب المراجع لا يرى بيانات التواصل الخاصة بك.\n\nكل وصول أو إجراء حساس يُسجل في سجل تدقيق.\n\nيمكنك طلب حذف حسابك وبياناتك من صفحة «حسابي»، ويتم التنفيذ خلال 30 يومًا، مع الاحتفاظ بما يلزم قانونًا من سجلات.';

  @override
  String get legalMedicalBody =>
      'المعلومات في التطبيق ليست نصيحة طبية. لا تستخدم أي دواء دون استشارة طبيب. المراجعة الطبية في حياة لغيرك تقتصر على التحقق من ملاءمة الطلب، ولا تشمل التشخيص أو إصدار وصفات.';

  @override
  String get adminAdd => 'إضافة';

  @override
  String get adminAll => 'الكل';

  @override
  String get adminAnswerAr => 'الإجابة (عربي)';

  @override
  String get adminAnswerEn => 'الإجابة (إنجليزي)';

  @override
  String get adminBanApprove => 'تأكيد الحظر';

  @override
  String get adminBanReject => 'رفض الطلب';

  @override
  String adminBanRequestedBy(String name) {
    return 'طلب الحظر: $name';
  }

  @override
  String get adminBanRequests => 'طلبات الحظر';

  @override
  String get adminBanUser => 'حظر';

  @override
  String get adminBannedEmails => 'البريد المحظور';

  @override
  String get adminBansHint =>
      'طلبات الأطباء والصيادلة، والبريد المحظور، وحظر مستخدم';

  @override
  String get adminBansTitle => 'الحظر';

  @override
  String get adminBodyAr => 'المحتوى (عربي)';

  @override
  String get adminBodyEn => 'المحتوى (إنجليزي)';

  @override
  String get adminContactHint => 'الهاتف وواتساب والبريد والعنوان';

  @override
  String get adminCoordsHint =>
      'انسخ الإحداثيات من خرائط جوجل (اضغط مطولًا على المكان).';

  @override
  String get adminDelete => 'حذف';

  @override
  String get adminEdit => 'تعديل';

  @override
  String get adminEditPage => 'تعديل الصفحة';

  @override
  String get adminFeedbackHint => 'اقرأ الشكاوى والاقتراحات ورُد عليها';

  @override
  String get adminHasCoords => 'على الخريطة';

  @override
  String get adminHelpHint => 'إضافة وتعديل وترتيب وإخفاء';

  @override
  String get adminHidden => 'مخفي';

  @override
  String get adminLatitude => 'خط العرض';

  @override
  String get adminLocationsHint => 'إحداثيات ومواعيد عمل الصيدليات والجمعيات';

  @override
  String get adminLongitude => 'خط الطول';

  @override
  String get adminManageHint =>
      'المحتوى، الشكاوى، الحظر، المواقع، بيانات التواصل';

  @override
  String get adminManageTitle => 'إدارة التطبيق';

  @override
  String get adminNoBanned => 'لا يوجد بريد محظور';

  @override
  String get adminNoCoords => 'بدون إحداثيات';

  @override
  String get adminOpenReference => 'فتح الطلب/التبرع';

  @override
  String get adminPagesHint => 'من نحن، عن التطبيق، الخصوصية، الأمان، الشروط';

  @override
  String get adminPagesTitle => 'صفحات المحتوى';

  @override
  String get adminPublished => 'منشور (ظاهر للمستخدمين)';

  @override
  String get adminQuestionAr => 'السؤال (عربي)';

  @override
  String get adminQuestionEn => 'السؤال (إنجليزي)';

  @override
  String get adminReviewHint => 'الحسابات والمنشآت والطلبات المعلقة';

  @override
  String get adminSearchUsers => 'ابحث بالاسم أو البريد';

  @override
  String get adminSortOrder => 'الترتيب';

  @override
  String get adminStatBanRequests => 'طلبات حظر';

  @override
  String get adminStatBanned => 'محظور';

  @override
  String get adminStatFeedback => 'رسائل مفتوحة';

  @override
  String get adminStatusActive => 'مفعّل';

  @override
  String get adminStatusPending => 'قيد المراجعة';

  @override
  String get adminStatusRejected => 'مرفوض';

  @override
  String get adminStatusSuspended => 'موقوف';

  @override
  String get adminTitleAr => 'العنوان (عربي)';

  @override
  String get adminTitleEn => 'العنوان (إنجليزي)';

  @override
  String get adminUnban => 'رفع الحظر';

  @override
  String get adminUsers => 'المستخدمون';

  @override
  String get authEmailBanned =>
      'هذا البريد الإلكتروني محظور من التسجيل في حياة لغيرك.';

  @override
  String get banRequestHint => 'اكتب سبب طلب الحظر بوضوح (مثال: روشتة مزورة)';

  @override
  String get banRequestSend => 'إرسال للمدير';

  @override
  String get banRequestSent => 'تم إرسال طلب الحظر للمدير';

  @override
  String get banRequestTitle => 'طلب حظر المستخدم';

  @override
  String get feedbackAdminReply => 'رد الإدارة';

  @override
  String get feedbackComplaint => 'شكوى';

  @override
  String get feedbackLoginBody =>
      'سجّل الدخول لإرسال شكوى أو اقتراح ومتابعة الرد عليه. ويمكنك التواصل معنا مباشرة من صفحة «تواصل معنا».';

  @override
  String get feedbackLoginTitle => 'سجّل الدخول أولًا';

  @override
  String get feedbackMessage => 'الرسالة';

  @override
  String get feedbackMessageHint => 'اكتب التفاصيل (10 أحرف على الأقل)';

  @override
  String get feedbackMine => 'رسائلي';

  @override
  String get feedbackNone => 'لا توجد رسائل';

  @override
  String get feedbackSent => 'تم الإرسال، سنرد عليك قريبًا';

  @override
  String get feedbackStatusClosed => 'تم الحل';

  @override
  String get feedbackStatusInProgress => 'قيد المتابعة';

  @override
  String get feedbackStatusOpen => 'جديدة';

  @override
  String get feedbackSuggestion => 'اقتراح';

  @override
  String get feedbackTitle => 'الشكاوى والاقتراحات';

  @override
  String get infoAboutUs => 'من نحن';

  @override
  String get infoAddress => 'العنوان';

  @override
  String get infoAllGovernorates => 'كل المحافظات';

  @override
  String get infoCall => 'اتصال';

  @override
  String get infoCharity => 'جمعية';

  @override
  String get infoContact => 'تواصل معنا';

  @override
  String get infoContactEmpty =>
      'لم تُضف بيانات التواصل بعد. يمكنك إرسال رسالة من «الشكاوى والاقتراحات».';

  @override
  String get infoContactIntro => 'يسعدنا تواصلك معنا لأي سؤال أو مشكلة.';

  @override
  String get infoFaq => 'الأسئلة الشائعة';

  @override
  String get infoGuide => 'دليل التطبيق';

  @override
  String get infoGuideIntro => 'خطوات بسيطة لاستخدام حياة لغيرك.';

  @override
  String get infoHubTitle => 'عن حياة لغيرك والمساعدة';

  @override
  String get infoLocations => 'المواقع الجغرافية';

  @override
  String get infoNoLocations => 'لا توجد مواقع';

  @override
  String get infoNoLocationsBody =>
      'لا توجد صيدليات أو جمعيات معتمدة في هذه المحافظة بعد.';

  @override
  String get infoNothingYet => 'لا يوجد محتوى بعد';

  @override
  String get infoOpenMap => 'الخريطة';

  @override
  String get infoPharmacy => 'صيدلية';

  @override
  String get infoPrivacySecurity => 'الخصوصية والأمان';

  @override
  String get infoSecurity => 'الأمان';

  @override
  String get infoSecurityBody =>
      'بياناتك مشفّرة أثناء النقل، وكل مستخدم يرى بياناته فقط، والملفات الطبية محفوظة بشكل خاص.';

  @override
  String get infoStillNeedHelp => 'لم تجد إجابتك؟ تواصل معنا';

  @override
  String infoUpdatedAt(String date) {
    return 'آخر تحديث: $date';
  }

  @override
  String get infoWebsite => 'الموقع الإلكتروني';

  @override
  String get infoWhatsapp => 'واتساب';

  @override
  String get infoWorkingHours => 'مواعيد العمل';

  @override
  String get profileChoosePhoto => 'اختيار صورة';

  @override
  String get profilePhotoSaved => 'تم حفظ الصورة';

  @override
  String get profileRemovePhoto => 'حذف الصورة';

  @override
  String get profileTakePhoto => 'التقاط صورة';

  @override
  String get settingsNotificationSound => 'صوت الإشعارات';

  @override
  String get settingsNotificationSoundHint => 'تشغيل صوت عند وصول إشعار جديد';

  @override
  String get infoCannotOpen => 'تعذّر فتح الرابط على هذا الجهاز';

  @override
  String get engagementSection => 'التبرع والأثر';

  @override
  String get commonEdit => 'تعديل';

  @override
  String get settingsTextSize => 'حجم الخط';

  @override
  String get textSizeNormal => 'عادي';

  @override
  String get textSizeLarge => 'كبير';

  @override
  String get textSizeLargest => 'كبير جدًا';

  @override
  String get textSizeHint => 'يكبّر الكتابة في كل التطبيق لسهولة القراءة.';

  @override
  String get maintenanceTitle => 'التطبيق تحت الصيانة';

  @override
  String get maintenanceBody =>
      'بنحسّن التطبيق دلوقتي وهنرجع قريب. شكرًا لصبرك.';

  @override
  String get updateRequiredTitle => 'لازم تحدّث التطبيق';

  @override
  String get updateRequiredBody =>
      'النسخة دي قديمة ومش مدعومة. حدّث التطبيق عشان تكمل.';

  @override
  String get updateNow => 'حدّث الآن';

  @override
  String get updateAvailable => 'فيه نسخة جديدة من التطبيق. اضغط للتحديث.';

  @override
  String get featurePausedTitle => 'متوقف مؤقتًا';

  @override
  String get featurePausedDonations =>
      'استقبال التبرعات متوقف مؤقتًا. جرّب تاني بعد شوية.';

  @override
  String get featurePausedRequests =>
      'استقبال طلبات الأدوية متوقف مؤقتًا. جرّب تاني بعد شوية.';

  @override
  String get featurePausedRegistration => 'إنشاء حسابات جديدة متوقف مؤقتًا.';

  @override
  String get impactTitle => 'أثرك';

  @override
  String impactHeroPatients(int count) {
    return 'تبرعاتك وصلت لـ $count مريض 💚';
  }

  @override
  String impactHeroBoxes(int count) {
    return 'اتقبل منك $count علبة دوا 💚';
  }

  @override
  String get impactHeroEmpty => 'أول علبة تتبرع بيها ممكن تفرق مع حد';

  @override
  String get impactHeroSub => 'كل علبة سليمة بتوصل لمريض محتاجها بدل ما تترمي.';

  @override
  String get impactBoxes => 'علب اتقبلت';

  @override
  String get impactPatients => 'مرضى استفادوا';

  @override
  String get impactValue => 'قيمة تقريبية وفّرتها';

  @override
  String impactValueEgp(String amount) {
    return '$amount ج.م';
  }

  @override
  String impactValueNote(String amount) {
    return 'القيمة تقديرية: متوسط $amount ج.م للعلبة.';
  }

  @override
  String get impactDonations => 'تبرعات سجّلتها';

  @override
  String get impactBadges => 'شاراتك';

  @override
  String get impactDonateAgain => 'اتبرع تاني';

  @override
  String get badgeFirstBox => 'أول خطوة';

  @override
  String get badgeFirstBoxBody => 'أول علبة اتقبلت منك.';

  @override
  String get badgeFiveBoxes => 'متبرع منتظم';

  @override
  String get badgeTwentyBoxes => 'إيد الخير';

  @override
  String get badgeFiftyBoxes => 'بطل التبرع';

  @override
  String badgeBoxesBody(int count) {
    return '$count علبة اتقبلت منك.';
  }

  @override
  String get badgeFirstPatient => 'وصلت لمريض';

  @override
  String get badgeFirstPatientBody => 'أول مريض استلم دوا اتبرعت بيه.';

  @override
  String get badgeTenPatients => 'سند لعشرة';

  @override
  String badgePatientsBody(int count) {
    return '$count مرضى استلموا أدوية منك.';
  }

  @override
  String get badgeCampaigner => 'مشارك في حملة';

  @override
  String get badgeCampaignerBody => 'تبرعت ضمن حملة تبرع.';

  @override
  String get badgeAmbassador => 'سفير حياة لغيرك';

  @override
  String badgeAmbassadorBody(int count) {
    return '$count أصحاب انضموا بدعوتك.';
  }

  @override
  String get inviteTitle => 'ادعُ أصحابك';

  @override
  String get inviteHeadline => 'الخير بيكبر لما نتشارك';

  @override
  String get inviteBody =>
      'ابعت التطبيق لأصحابك وأهلك. كل حد ينضم ممكن يتبرع بعلبة توصل لمريض محتاج.';

  @override
  String get inviteYourCode => 'كود الدعوة بتاعك';

  @override
  String get inviteCopy => 'انسخ الرسالة';

  @override
  String get inviteCopied => 'اتنسخت';

  @override
  String get inviteShare => 'شارك التطبيق';

  @override
  String inviteDefaultMessage(String app) {
    return 'عندك أدوية زيادة في البيت؟ اتبرع بيها على تطبيق $app وتوصل لمريض محتاجها، أو اطلب دوا محتاجه.';
  }

  @override
  String inviteCodeLine(String code) {
    return 'كود الدعوة: $code';
  }

  @override
  String inviteCount(int count) {
    return '$count أصحاب انضموا بدعوتك. شكرًا!';
  }

  @override
  String get inviteHaveCode => 'معاك كود دعوة؟';

  @override
  String get inviteEnterCode => 'اكتب الكود (8 حروف)';

  @override
  String get inviteRedeem => 'تأكيد الكود';

  @override
  String get inviteRedeemed => 'تم! صاحبك هيعرف إنك انضميت.';

  @override
  String get inviteCodeInvalid => 'الكود لازم يكون 8 حروف وأرقام.';

  @override
  String get waitlistTitle => 'قائمة انتظار دوا';

  @override
  String get waitlistAdd => 'ضيف دوا';

  @override
  String get waitlistEmpty => 'مش مستني أي دوا';

  @override
  String get waitlistEmptyBody =>
      'لو الدوا اللي محتاجه مش موجود، سجّله هنا ويجيلك إشعار أول ما حد يتبرع بيه.';

  @override
  String get waitlistExplain =>
      'أول ما الدوا يتوفر في صيدلية في محافظتك هيجيلك إشعار على طول.';

  @override
  String get waitlistJoinTitle => 'بلّغني لما الدوا يتوفر';

  @override
  String get waitlistJoinBody =>
      'اكتب اسم الدوا أو المادة الفعالة، واختار المحافظة.';

  @override
  String get waitlistNotifyMe => 'بلّغني';

  @override
  String waitlistNotifyMeFor(String name) {
    return 'بلّغني لما «$name» يتوفر';
  }

  @override
  String get waitlistAddedTitle => 'تمام، هنبلّغك';

  @override
  String get waitlistAddedBody =>
      'أول ما حد يتبرع بالدوا ده ويتراجع في صيدلية، هيجيلك إشعار.';

  @override
  String get waitlistRemove => 'شيل من القائمة';

  @override
  String get waitlistRemoveConfirm => 'تشيل الدوا ده من قائمة الانتظار؟';

  @override
  String waitlistLastAlert(String date) {
    return 'آخر تنبيه: $date';
  }

  @override
  String get remindersTitle => 'تذكير بتاريخ الصلاحية';

  @override
  String get remindersAdd => 'ضيف دوا عندك';

  @override
  String get remindersEdit => 'تعديل التذكير';

  @override
  String get remindersEmpty => 'مفيش أدوية متسجلة';

  @override
  String get remindersEmptyBody =>
      'سجّل الأدوية الزيادة اللي في بيتك، وهنفكّرك قبل صلاحيتها ما تقرب عشان تتبرع بيها في الوقت المناسب.';

  @override
  String get remindersExplain =>
      'الصيدلية بتقبل الدوا لو فاضل على صلاحيته شهرين أو أكتر، فبنفكّرك قبلها.';

  @override
  String get remindersDonateNow => 'اتبرع دلوقتي';

  @override
  String get remindersDonateBtn => 'اتبرع بيه';

  @override
  String remindersMonthsLeft(int count) {
    return 'فاضل $count شهر';
  }

  @override
  String get remindersExpired => 'انتهت صلاحيته';

  @override
  String get remindersTooLate => 'صلاحيته قربت';

  @override
  String get remindersRemindBefore => 'فكّرني قبلها بـ';

  @override
  String remindersMonths(int count) {
    return '$count شهور';
  }

  @override
  String get remindersSheetHint =>
      'هيجيلك إشعار قبل انتهاء الصلاحية بالمدة اللي اخترتها.';

  @override
  String get remindersDelete => 'حذف';

  @override
  String get remindersDeleteConfirm => 'تحذف التذكير ده؟';

  @override
  String get donationGuideTitle => 'إزاي أعرف الدوا صالح للتبرع؟';

  @override
  String get donationGuideTeaser =>
      'بصّ على الصور قبل ما تتبرع عشان تبرعك ميترفضش.';

  @override
  String get guideIntro =>
      'الصيدلي بيفحص كل علبة قبل ما يقبلها. لو الدوا مطابق للنقط دي، تبرعك غالبًا هيتقبل.';

  @override
  String get guideAcceptTitle => 'بيتقبل ✓';

  @override
  String get guideRefuseTitle => 'مبيتقبلش ✗';

  @override
  String get guideSealedTitle => 'العلبة مقفولة وسليمة';

  @override
  String get guideSealedBody =>
      'العلبة أو الشريط مقفول زي ما اشتريته، ومفيش كسر أو بلل.';

  @override
  String get guideExpiryTitle => 'فاضل شهرين أو أكتر';

  @override
  String get guideExpiryBody =>
      'تاريخ الصلاحية مكتوب وواضح على العلبة، وفاضل عليه شهرين أو أكتر.';

  @override
  String get guideLeafletTitle => 'الاسم والنشرة واضحين';

  @override
  String get guideLeafletBody =>
      'اسم الدوا والتركيز ورقم التشغيلة مقروءين، والنشرة جوه العلبة لو موجودة.';

  @override
  String get guideStorageTitle => 'متخزّن صح';

  @override
  String get guideStorageBody => 'كان في مكان ناشف وبعيد عن الشمس والحرارة.';

  @override
  String get guideFridgeTitle => 'أدوية الثلاجة';

  @override
  String get guideFridgeBody =>
      'الإنسولين والحقن والأدوية اللي لازم تتحفظ في التلاجة مش بتتقبل.';

  @override
  String get guideShortExpiryTitle => 'صلاحية قريبة';

  @override
  String get guideShortExpiryBody =>
      'لو فاضل على الصلاحية أقل من شهرين، مش هيلحق يوصل لمريض.';

  @override
  String get guideOpenedTitle => 'علبة مفتوحة أو شراب مفتوح';

  @override
  String get guideOpenedBody =>
      'أي زجاجة أو أنبوبة أو نقط اتفتحت قبل كده مبتتقبلش.';

  @override
  String get guideCutTitle => 'شرايط متقطعة';

  @override
  String get guideCutBody =>
      'الشريط المقصوص اللي ملوش اسم أو صلاحية مكتوبة مبيتقبلش.';

  @override
  String get guideControlledTitle => 'أدوية مراقبة';

  @override
  String get guideControlledBody =>
      'أدوية الجدول والمخدرات والمهدئات المراقبة مبتتقبلش.';

  @override
  String get guideFinalNote =>
      'القرار النهائي للصيدلي بعد الفحص، وده لحماية المريض.';

  @override
  String get guideReadyToDonate => 'دوايا مطابق، هتبرع';

  @override
  String get handoverReceiptTitle => 'إيصال الاستلام';

  @override
  String get handoverReceiptBody =>
      'وريّ الكود ده للصيدلي وقت الاستلام. أول ما يمسحه الطلب بيتقفل ويتوثّق إنك استلمت الدوا.';

  @override
  String get handoverManualCode => 'كود الاستلام';

  @override
  String get handoverKeepPrivate =>
      'متبعتش الكود لحد غير الصيدلي وقت ما تستلم بنفسك.';

  @override
  String get handoverDoneTitle => 'تم الاستلام';

  @override
  String handoverDoneBody(String date) {
    return 'اتسلّم الدوا واتأكد بمسح الإيصال في $date.';
  }

  @override
  String get handoverScanTitle => 'مسح إيصال التسليم';

  @override
  String get handoverScanSub => 'سلّم الدوا للمستفيد';

  @override
  String get handoverScanHint =>
      'وجّه الكاميرا على كود QR اللي في موبايل المستفيد.';

  @override
  String get handoverTypeHint =>
      'لو الكاميرا مش شغالة، اكتب كود الاستلام اللي ظاهر تحت الـ QR.';

  @override
  String get handoverTypeCode => 'اكتب الكود';

  @override
  String get handoverUseCamera => 'استخدم الكاميرا';

  @override
  String get handoverTorch => 'الكشاف';

  @override
  String get handoverConfirm => 'تأكيد التسليم';

  @override
  String get handoverCameraError =>
      'مش قادرين نفتح الكاميرا. اسمح بالوصول للكاميرا أو اكتب الكود يدويًا.';

  @override
  String get handoverSuccessTitle => 'تم التسليم ✓';

  @override
  String handoverSuccessBody(String medicine, int quantity) {
    return 'اتسجّل تسليم $medicine (الكمية $quantity) واتقفل الطلب.';
  }

  @override
  String get campaignsTitle => 'حملات التبرع';

  @override
  String get campaignsTeaser =>
      'شارك في حملة ليها هدف، زي أدوية الضغط لشهر رمضان.';

  @override
  String get campaignsStaffSub => 'اعمل حملة لجمعيتك';

  @override
  String get campaignsEmpty => 'مفيش حملات دلوقتي';

  @override
  String get campaignsEmptyBody => 'لما تبدأ حملة تبرع جديدة هتظهر هنا.';

  @override
  String get campaignNew => 'حملة جديدة';

  @override
  String get campaignPending => 'بانتظار الموافقة';

  @override
  String get campaignActive => 'شغالة';

  @override
  String get campaignEnded => 'انتهت';

  @override
  String get campaignRejected => 'مرفوضة';

  @override
  String campaignProgress(String done, String target) {
    return '$done من $target علبة';
  }

  @override
  String campaignPledged(int count) {
    return '$count علبة في الطريق';
  }

  @override
  String campaignDonors(int count) {
    return '$count متبرع';
  }

  @override
  String campaignDaysLeft(int days) {
    return 'فاضل $days يوم';
  }

  @override
  String get campaignDonate => 'اتبرع للحملة';

  @override
  String get campaignApprove => 'موافقة ونشر';

  @override
  String get campaignReject => 'رفض';

  @override
  String get campaignRejectReason => 'سبب الرفض';

  @override
  String get campaignEnd => 'إنهاء الحملة';

  @override
  String get campaignTitleField => 'اسم الحملة';

  @override
  String get campaignTitleHint => 'مثلًا: أدوية الضغط لشهر رمضان';

  @override
  String get campaignDescription => 'وصف الحملة';

  @override
  String get campaignKeywords => 'الأدوية المطلوبة';

  @override
  String get campaignKeywordsHint =>
      'افصل بينها بفاصلة، مثلًا: كونكور، أملوديبين';

  @override
  String get campaignTarget => 'الهدف (عدد العلب)';

  @override
  String get campaignTargetInvalid => 'اكتب رقم من 1 لـ 100000';

  @override
  String get campaignStarts => 'من';

  @override
  String get campaignEnds => 'لحد';

  @override
  String get campaignReviewNote => 'الحملة هتظهر للناس بعد موافقة الإدارة.';

  @override
  String get campaignSubmittedTitle => 'اتبعتت للمراجعة';

  @override
  String get campaignSubmittedBody =>
      'هنبلّغك أول ما الإدارة توافق على الحملة.';

  @override
  String get campaignJoinLabel => 'احسب تبرعك ضمن حملة';

  @override
  String get campaignNone => 'من غير حملة';

  @override
  String get expiringTitle => 'أدوية قرّبت صلاحيتها';

  @override
  String get expiringSub => 'وزّعها الأول';

  @override
  String expiringWithin(int months) {
    return 'خلال $months شهر';
  }

  @override
  String get expiringEmpty => 'مفيش أدوية قرّبت تخلص';

  @override
  String get expiringEmptyBody =>
      'كل الأدوية اللي في المخزن صلاحيتها لسه بعيدة.';

  @override
  String expiringExplain(int items, int boxes) {
    return '$items صنف ($boxes علبة) في المخزن ومتسلمتش، وزّعهم بسرعة.';
  }

  @override
  String expiringOpenRequests(int count) {
    return '$count طلب مفتوح ممكن يستفيد منه';
  }

  @override
  String get expiringThisMonth => 'الشهر ده';

  @override
  String get mapNearMe => 'الأقرب ليّ';

  @override
  String get mapNearestTitle => 'أقرب صيدلية';

  @override
  String get mapShowList => 'عرض كقائمة';

  @override
  String get mapShowMap => 'عرض على الخريطة';

  @override
  String get mapDirections => 'الاتجاهات';

  @override
  String get mapHoursUnknown => 'مواعيد العمل غير محددة';

  @override
  String mapMeters(int m) {
    return '$m م';
  }

  @override
  String mapKm(String km) {
    return '$km كم';
  }

  @override
  String get mapLocationOff => 'شغّل خدمة الموقع (GPS) الأول.';

  @override
  String get mapLocationDenied =>
      'محتاجين إذن الموقع عشان نرتب الأماكن حسب الأقرب.';

  @override
  String get mapLocationError => 'مقدرناش نحدد موقعك. جرّب تاني.';

  @override
  String mapSomeWithoutPin(int count) {
    return '$count مكان من غير موقع على الخريطة — هتلاقيهم في القائمة.';
  }

  @override
  String get phoneLoginButton => 'الدخول برقم الموبايل';

  @override
  String get phoneLoginTitle => 'الدخول برقم الموبايل';

  @override
  String get phoneLoginSubtitle => 'هنبعتلك كود في رسالة SMS. من غير باسورد.';

  @override
  String get phoneLoginChangeNumber => 'تغيير الرقم';

  @override
  String get phoneLoginNote =>
      'لو الرقم جديد هنعمل لك حساب جديد بيه. لو عندك حساب بالبريد ووثّقت الرقم ده عليه، هتدخل على نفس الحساب.';

  @override
  String get phoneLoginUseEmail => 'الدخول بالبريد وكلمة المرور';

  @override
  String get stockTitle => 'المخزون والمطابقة';

  @override
  String get stockNote =>
      'اقتراحات فقط. أي اختلاف في الاسم أو التركيز أو الشكل الدوائي يحتاج قرارك كصيدلي وسببًا مكتوبًا، ويتسجّل في سجل العمليات.';

  @override
  String get stockViewOnly => 'للعرض فقط: حجز المخزون يقوم به صيدلي المنشأة.';

  @override
  String get stockReserved => 'محجوز لهذا الطلب';

  @override
  String stockReservedQty(int count) {
    return '$count علبة محجوزة';
  }

  @override
  String get stockExact => 'مطابق';

  @override
  String get stockSubstitute => 'بديل';

  @override
  String stockFree(int count) {
    return 'المتاح: $count';
  }

  @override
  String stockExpiry(String date) {
    return 'الصلاحية $date';
  }

  @override
  String get stockReserve => 'حجز';

  @override
  String get stockReserveQty => 'الكمية المراد حجزها';

  @override
  String get stockSubstituteReason => 'سبب اعتماد البديل (يُسجَّل)';

  @override
  String get stockSubstituteHint =>
      'مثال: نفس المادة الفعالة والتركيز، وتمت مراجعة الروشتة';

  @override
  String get stockRelease => 'إلغاء الحجز';

  @override
  String get stockReleaseReason => 'سبب إلغاء الحجز';

  @override
  String get stockNone => 'لا يوجد دواء مطابق متاح في مخزون المنشأة الآن';

  @override
  String get stockReservedDone => 'تم حجز الكمية للطلب';

  @override
  String get stockReleasedDone => 'تم إلغاء الحجز ورجعت الكمية للمخزون';

  @override
  String get homeActionNeedsInfo => 'طلبك محتاج معلومات إضافية';

  @override
  String homeActionNeedsInfoBody(String medicine) {
    return '$medicine: رُد على الصيدلية علشان نكمّل';
  }

  @override
  String get homeActionReady => 'دواك جاهز للاستلام';

  @override
  String homeActionReadyBody(String medicine) {
    return '$medicine: اعرض إيصال الاستلام (QR) في الصيدلية';
  }

  @override
  String get homeActionDropoff => 'تبرعك اتقبل، سلّمه للصيدلية';

  @override
  String homeActionDropoffBody(String medicine) {
    return '$medicine: سلّمه في الصيدلية اللي اخترتها';
  }

  @override
  String get infoTransparency => 'الشفافية: كيف نعمل';

  @override
  String get infoTransparencyFallback =>
      'كل تبرع يراجعه صيدلي مرخّص ويفحص العبوة بنفسه قبل أن يظهر للمستفيدين. المطابقة اقتراحات فقط، وأي بديل يحتاج قرار الصيدلي. التسليم داخل الصيدلية فقط بإيصال QR يُستخدم مرة واحدة، وبياناتك الطبية محفوظة في تخزين خاص.';

  @override
  String get infoDonationPolicy => 'سياسة التبرع بالأدوية';

  @override
  String get infoDonationPolicyFallback =>
      'نقبل الأدوية السليمة التي لا تقل صلاحيتها عن شهرين، في عبوة سليمة ومحفوظة جيدًا، وغير المقيدة. التسليم لصيدلية معتمدة فقط، والتبرع مجاني بالكامل.';

  @override
  String get invScreenTitle => 'مخزون المنشأة';

  @override
  String get invScreenSub => 'المتاح والمحجوز وقريب الانتهاء';

  @override
  String get invViewAvailable => 'المتاح';

  @override
  String get invViewIncoming => 'قيد الاستلام';

  @override
  String get invViewExpiring => 'قريب الانتهاء';

  @override
  String get invViewAll => 'الكل';

  @override
  String get invFree => 'متاح';

  @override
  String get invReserved => 'محجوز';

  @override
  String get invExpiringSoon => 'قريب الانتهاء';

  @override
  String get invEmpty => 'لا يوجد مخزون هنا';

  @override
  String get invEmptyBody => 'الأدوية المقبولة في منشأتك تظهر هنا بعد استلامها.';

  @override
  String get invHandedOver => 'سُلّم';

  @override
  String get invExpired => 'منتهي الصلاحية';

  @override
  String get staffReportTitle => 'تقرير المنشأة';

  @override
  String get staffReportSub => 'نشاط منشأتك خلال فترة';

  @override
  String get staffReportDays => 'يوم';

  @override
  String get staffReportDonations => 'تبرعات مستلمة';

  @override
  String get staffReportRequests => 'طلبات جديدة';

  @override
  String get staffReportOpenNow => 'طلبات مفتوحة الآن';

  @override
  String get staffReportHandovers => 'تسليمات';

  @override
  String get staffReportBoxes => 'علب سُلّمت';

  @override
  String get staffReportAvgHours => 'متوسط ساعات التسليم';

  @override
  String get staffReportSubstitutes => 'بدائل معتمدة';

  @override
  String get staffReportReleased => 'حجوزات أُلغيت';

  @override
  String get infoTeam => 'فريقنا';

  @override
  String get infoTeamFallback => 'تُضاف معلومات فريق «حياة لغيرك» قريبًا.';
}
