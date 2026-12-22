import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In ar, this message translates to:
  /// **'حياة لغيرك'**
  String get appName;

  /// No description provided for @appFullName.
  ///
  /// In ar, this message translates to:
  /// **'حياة لغيرك | Life for Others'**
  String get appFullName;

  /// No description provided for @tagline.
  ///
  /// In ar, this message translates to:
  /// **'الخير اللي عندك.. حياة لغيرك.'**
  String get tagline;

  /// No description provided for @commonContinue.
  ///
  /// In ar, this message translates to:
  /// **'متابعة'**
  String get commonContinue;

  /// No description provided for @commonNext.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get commonNext;

  /// No description provided for @commonBack.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get commonBack;

  /// No description provided for @commonSkip.
  ///
  /// In ar, this message translates to:
  /// **'تخطي'**
  String get commonSkip;

  /// No description provided for @commonCancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get commonCancel;

  /// No description provided for @commonConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get commonConfirm;

  /// No description provided for @commonSave.
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get commonSave;

  /// No description provided for @commonSubmit.
  ///
  /// In ar, this message translates to:
  /// **'إرسال'**
  String get commonSubmit;

  /// No description provided for @commonRetry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get commonRetry;

  /// No description provided for @commonClose.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get commonClose;

  /// No description provided for @commonSeeAll.
  ///
  /// In ar, this message translates to:
  /// **'عرض الكل'**
  String get commonSeeAll;

  /// No description provided for @commonOptional.
  ///
  /// In ar, this message translates to:
  /// **'اختياري'**
  String get commonOptional;

  /// No description provided for @commonRequiredField.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحقل مطلوب'**
  String get commonRequiredField;

  /// No description provided for @commonLoading.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحميل…'**
  String get commonLoading;

  /// No description provided for @commonYes.
  ///
  /// In ar, this message translates to:
  /// **'نعم'**
  String get commonYes;

  /// No description provided for @commonNo.
  ///
  /// In ar, this message translates to:
  /// **'لا'**
  String get commonNo;

  /// No description provided for @commonShowPassword.
  ///
  /// In ar, this message translates to:
  /// **'إظهار كلمة المرور'**
  String get commonShowPassword;

  /// No description provided for @commonHidePassword.
  ///
  /// In ar, this message translates to:
  /// **'إخفاء كلمة المرور'**
  String get commonHidePassword;

  /// No description provided for @commonCamera.
  ///
  /// In ar, this message translates to:
  /// **'الكاميرا'**
  String get commonCamera;

  /// No description provided for @commonGallery.
  ///
  /// In ar, this message translates to:
  /// **'معرض الصور'**
  String get commonGallery;

  /// No description provided for @commonDone.
  ///
  /// In ar, this message translates to:
  /// **'تم'**
  String get commonDone;

  /// No description provided for @errorGeneric.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ غير متوقع. حاول مرة أخرى.'**
  String get errorGeneric;

  /// No description provided for @errorNetwork.
  ///
  /// In ar, this message translates to:
  /// **'تعذر الاتصال. تحقق من الإنترنت وحاول مرة أخرى.'**
  String get errorNetwork;

  /// No description provided for @errorPermission.
  ///
  /// In ar, this message translates to:
  /// **'ليست لديك صلاحية لتنفيذ هذا الإجراء.'**
  String get errorPermission;

  /// No description provided for @errorRateLimited.
  ///
  /// In ar, this message translates to:
  /// **'يمكنك إرسال طلب جديد بعد بضع دقائق.'**
  String get errorRateLimited;

  /// No description provided for @errorAuthInvalid.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني أو كلمة المرور غير صحيحة.'**
  String get errorAuthInvalid;

  /// No description provided for @errorTooManyAttempts.
  ///
  /// In ar, this message translates to:
  /// **'محاولات كثيرة. انتظر قليلًا ثم حاول مرة أخرى.'**
  String get errorTooManyAttempts;

  /// No description provided for @errorEmailInUse.
  ///
  /// In ar, this message translates to:
  /// **'تعذر إنشاء الحساب بهذا البريد. جرّب تسجيل الدخول أو استعادة كلمة المرور.'**
  String get errorEmailInUse;

  /// No description provided for @errorOtpInvalid.
  ///
  /// In ar, this message translates to:
  /// **'الرمز غير صحيح أو انتهت صلاحيته.'**
  String get errorOtpInvalid;

  /// No description provided for @errorPhoneInUse.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف مرتبط بحساب آخر.'**
  String get errorPhoneInUse;

  /// No description provided for @errorEmailNotConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'يجب تأكيد بريدك الإلكتروني أولًا. افتح الرسالة التي أرسلناها لك ثم سجّل الدخول.'**
  String get errorEmailNotConfirmed;

  /// No description provided for @offlineTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال بالإنترنت'**
  String get offlineTitle;

  /// No description provided for @offlineBody.
  ///
  /// In ar, this message translates to:
  /// **'بعض البيانات قد لا تكون محدّثة. سنعيد المحاولة تلقائيًا عند عودة الاتصال.'**
  String get offlineBody;

  /// No description provided for @configMissingTitle.
  ///
  /// In ar, this message translates to:
  /// **'التطبيق غير مُهيأ بعد'**
  String get configMissingTitle;

  /// No description provided for @configMissingBody.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم ضبط إعدادات الاتصال بالخادم لهذه النسخة. راجع ملف mobile/README.md.'**
  String get configMissingBody;

  /// No description provided for @onboarding1Title.
  ///
  /// In ar, this message translates to:
  /// **'دواؤك الفائض.. أمل لغيرك'**
  String get onboarding1Title;

  /// No description provided for @onboarding1Body.
  ///
  /// In ar, this message translates to:
  /// **'تبرّع بالأدوية التي لم تعد تحتاجها بدل أن تنتهي صلاحيتها في الدرج.'**
  String get onboarding1Body;

  /// No description provided for @onboarding2Title.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة صيدلي مرخّص'**
  String get onboarding2Title;

  /// No description provided for @onboarding2Body.
  ///
  /// In ar, this message translates to:
  /// **'كل دواء يُفحص ويُعتمد من صيدلية أو جهة مرخّصة قبل أن يصبح متاحًا.'**
  String get onboarding2Body;

  /// No description provided for @onboarding3Title.
  ///
  /// In ar, this message translates to:
  /// **'تصل لمن يحتاجها فعلًا'**
  String get onboarding3Title;

  /// No description provided for @onboarding3Body.
  ///
  /// In ar, this message translates to:
  /// **'طلبات المستفيدين تُراجع بعناية، ويتم الاستلام من جهة معتمدة فقط.'**
  String get onboarding3Body;

  /// No description provided for @onboardingStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ الآن'**
  String get onboardingStart;

  /// No description provided for @authLoginTitle.
  ///
  /// In ar, this message translates to:
  /// **'أهلًا بعودتك'**
  String get authLoginTitle;

  /// No description provided for @authLoginSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دخولك لمتابعة تبرعاتك وطلباتك'**
  String get authLoginSubtitle;

  /// No description provided for @authEmail.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get authPassword;

  /// No description provided for @authLogin.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get authLogin;

  /// No description provided for @authNoAccount.
  ///
  /// In ar, this message translates to:
  /// **'ليس لديك حساب؟'**
  String get authNoAccount;

  /// No description provided for @authCreateAccount.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حساب'**
  String get authCreateAccount;

  /// No description provided for @authHaveAccount.
  ///
  /// In ar, this message translates to:
  /// **'لديك حساب بالفعل؟'**
  String get authHaveAccount;

  /// No description provided for @authForgotPassword.
  ///
  /// In ar, this message translates to:
  /// **'نسيت كلمة المرور؟'**
  String get authForgotPassword;

  /// No description provided for @authResetSent.
  ///
  /// In ar, this message translates to:
  /// **'إذا كان البريد مسجلًا لدينا فستصلك رسالة لاستعادة كلمة المرور.'**
  String get authResetSent;

  /// No description provided for @authCheckEmail.
  ///
  /// In ar, this message translates to:
  /// **'تم إنشاء الحساب. أرسلنا رسالة تأكيد إلى بريدك؛ افتحها ثم سجّل الدخول.'**
  String get authCheckEmail;

  /// No description provided for @authRegisterTitle.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حساب جديد'**
  String get authRegisterTitle;

  /// No description provided for @authRegisterSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'خطوة صغيرة لبداية خير كبير'**
  String get authRegisterSubtitle;

  /// No description provided for @authFullName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الكامل'**
  String get authFullName;

  /// No description provided for @authConfirmPassword.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد كلمة المرور'**
  String get authConfirmPassword;

  /// No description provided for @authPasswordHint.
  ///
  /// In ar, this message translates to:
  /// **'12 حرفًا على الأقل. يمكنك استخدام عبارة يسهل تذكرها.'**
  String get authPasswordHint;

  /// No description provided for @authPasswordTooShort.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور يجب أن تكون 12 حرفًا على الأقل.'**
  String get authPasswordTooShort;

  /// No description provided for @authPasswordCommon.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور شائعة جدًا. اختر كلمة أقوى.'**
  String get authPasswordCommon;

  /// No description provided for @authPasswordMismatch.
  ///
  /// In ar, this message translates to:
  /// **'كلمتا المرور غير متطابقتين.'**
  String get authPasswordMismatch;

  /// No description provided for @authEmailInvalid.
  ///
  /// In ar, this message translates to:
  /// **'أدخل بريدًا إلكترونيًا صحيحًا.'**
  String get authEmailInvalid;

  /// No description provided for @authAcceptTerms.
  ///
  /// In ar, this message translates to:
  /// **'أوافق على الشروط وسياسة الخصوصية'**
  String get authAcceptTerms;

  /// No description provided for @authMustAcceptTerms.
  ///
  /// In ar, this message translates to:
  /// **'يجب الموافقة على الشروط وسياسة الخصوصية.'**
  String get authMustAcceptTerms;

  /// No description provided for @authLogout.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get authLogout;

  /// No description provided for @authLogoutConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد تسجيل الخروج؟'**
  String get authLogoutConfirm;

  /// No description provided for @roleChooseTitle.
  ///
  /// In ar, this message translates to:
  /// **'كيف تريد أن تشارك؟'**
  String get roleChooseTitle;

  /// No description provided for @roleChooseSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'يمكنك تغيير الاختيار لاحقًا بين المتبرع والمستفيد.'**
  String get roleChooseSubtitle;

  /// No description provided for @roleDonor.
  ///
  /// In ar, this message translates to:
  /// **'متبرع'**
  String get roleDonor;

  /// No description provided for @roleDonorDesc.
  ///
  /// In ar, this message translates to:
  /// **'لدي أدوية فائضة وأريد التبرع بها'**
  String get roleDonorDesc;

  /// No description provided for @roleBeneficiary.
  ///
  /// In ar, this message translates to:
  /// **'مستفيد'**
  String get roleBeneficiary;

  /// No description provided for @roleBeneficiaryDesc.
  ///
  /// In ar, this message translates to:
  /// **'أحتاج دواءً ولا أستطيع تحمل تكلفته'**
  String get roleBeneficiaryDesc;

  /// No description provided for @rolePharmacist.
  ///
  /// In ar, this message translates to:
  /// **'صيدلي / صيدلية'**
  String get rolePharmacist;

  /// No description provided for @rolePharmacistDesc.
  ///
  /// In ar, this message translates to:
  /// **'جهة مرخّصة تستقبل الأدوية وتراجعها'**
  String get rolePharmacistDesc;

  /// No description provided for @roleDoctor.
  ///
  /// In ar, this message translates to:
  /// **'طبيب استشاري'**
  String get roleDoctor;

  /// No description provided for @roleDoctorDesc.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة طبية للطلبات المحالة'**
  String get roleDoctorDesc;

  /// No description provided for @roleCharity.
  ///
  /// In ar, this message translates to:
  /// **'جمعية خيرية'**
  String get roleCharity;

  /// No description provided for @roleCharityDesc.
  ///
  /// In ar, this message translates to:
  /// **'المساعدة في التحقق والتوزيع'**
  String get roleCharityDesc;

  /// No description provided for @roleAdmin.
  ///
  /// In ar, this message translates to:
  /// **'الإدارة'**
  String get roleAdmin;

  /// No description provided for @roleProfessionalNote.
  ///
  /// In ar, this message translates to:
  /// **'الحسابات المهنية لا تُفعّل إلا بعد مراجعة المستندات من الإدارة.'**
  String get roleProfessionalNote;

  /// No description provided for @governorate.
  ///
  /// In ar, this message translates to:
  /// **'المحافظة'**
  String get governorate;

  /// No description provided for @governorateChoose.
  ///
  /// In ar, this message translates to:
  /// **'اختر المحافظة'**
  String get governorateChoose;

  /// No description provided for @otpTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد رقم الهاتف'**
  String get otpTitle;

  /// No description provided for @otpSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'نحتاج لتأكيد رقمك لحماية المنصة من الطلبات الوهمية.'**
  String get otpSubtitle;

  /// No description provided for @otpPhone.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف المحمول'**
  String get otpPhone;

  /// No description provided for @otpPhoneHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: 01012345678'**
  String get otpPhoneHint;

  /// No description provided for @otpPhoneInvalid.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقم هاتف مصري صحيحًا.'**
  String get otpPhoneInvalid;

  /// No description provided for @otpSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الرمز'**
  String get otpSend;

  /// No description provided for @otpCode.
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق'**
  String get otpCode;

  /// No description provided for @otpSentTo.
  ///
  /// In ar, this message translates to:
  /// **'أرسلنا رمزًا مكونًا من 6 أرقام إلى {phone}'**
  String otpSentTo(String phone);

  /// No description provided for @otpVerify.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get otpVerify;

  /// No description provided for @otpResend.
  ///
  /// In ar, this message translates to:
  /// **'إعادة إرسال الرمز'**
  String get otpResend;

  /// No description provided for @otpResendIn.
  ///
  /// In ar, this message translates to:
  /// **'إعادة الإرسال بعد {seconds} ث'**
  String otpResendIn(int seconds);

  /// No description provided for @otpVerified.
  ///
  /// In ar, this message translates to:
  /// **'تم تأكيد رقم الهاتف'**
  String get otpVerified;

  /// No description provided for @otpRequiredTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الهاتف مطلوب'**
  String get otpRequiredTitle;

  /// No description provided for @otpRequiredBody.
  ///
  /// In ar, this message translates to:
  /// **'لإرسال طلب أو تبرع، يجب تأكيد رقم هاتفك أولًا.'**
  String get otpRequiredBody;

  /// No description provided for @pendingTitle.
  ///
  /// In ar, this message translates to:
  /// **'حسابك قيد المراجعة'**
  String get pendingTitle;

  /// No description provided for @pendingBody.
  ///
  /// In ar, this message translates to:
  /// **'شكرًا لانضمامك. ستراجع الإدارة بياناتك ومستنداتك المهنية، وسنخطرك فور التفعيل.'**
  String get pendingBody;

  /// No description provided for @pendingCompleteProfile.
  ///
  /// In ar, this message translates to:
  /// **'استكمال البيانات المهنية'**
  String get pendingCompleteProfile;

  /// No description provided for @pendingStepsTitle.
  ///
  /// In ar, this message translates to:
  /// **'خطوات تفعيل حسابك'**
  String get pendingStepsTitle;

  /// No description provided for @pendingStepAccount.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء الحساب واختيار نوعه'**
  String get pendingStepAccount;

  /// No description provided for @pendingStepAccountDesc.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني، الاسم، المحافظة ونوع الحساب'**
  String get pendingStepAccountDesc;

  /// No description provided for @pendingStepProfile.
  ///
  /// In ar, this message translates to:
  /// **'البيانات المهنية والترخيص'**
  String get pendingStepProfile;

  /// No description provided for @pendingStepProfileDesc.
  ///
  /// In ar, this message translates to:
  /// **'التخصص، رقم القيد بالنقابة، جهة العمل وصورة الكارنيه أو الترخيص'**
  String get pendingStepProfileDesc;

  /// No description provided for @pendingStepFacility.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الصيدلية / الجمعية'**
  String get pendingStepFacility;

  /// No description provided for @pendingStepFacilityDesc.
  ///
  /// In ar, this message translates to:
  /// **'اسم الجهة، المحافظة، العنوان، الهاتف ورقم ترخيص الجهة'**
  String get pendingStepFacilityDesc;

  /// No description provided for @pendingStepReview.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة الإدارة والتفعيل'**
  String get pendingStepReview;

  /// No description provided for @pendingStepReviewDesc.
  ///
  /// In ar, this message translates to:
  /// **'تراجع الإدارة المستندات وتفعّل الحساب، وتصلك رسالة فور التفعيل'**
  String get pendingStepReviewDesc;

  /// No description provided for @pendingStepDone.
  ///
  /// In ar, this message translates to:
  /// **'تم'**
  String get pendingStepDone;

  /// No description provided for @pendingStepStart.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ'**
  String get pendingStepStart;

  /// No description provided for @pendingStepEdit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get pendingStepEdit;

  /// No description provided for @pendingStepWaiting.
  ///
  /// In ar, this message translates to:
  /// **'قيد المراجعة'**
  String get pendingStepWaiting;

  /// No description provided for @suspendedTitle.
  ///
  /// In ar, this message translates to:
  /// **'الحساب موقوف'**
  String get suspendedTitle;

  /// No description provided for @suspendedBody.
  ///
  /// In ar, this message translates to:
  /// **'تم إيقاف هذا الحساب. تواصل مع الدعم لمزيد من المعلومات.'**
  String get suspendedBody;

  /// No description provided for @navHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navHome;

  /// No description provided for @navSearch.
  ///
  /// In ar, this message translates to:
  /// **'البحث'**
  String get navSearch;

  /// No description provided for @navMyRequests.
  ///
  /// In ar, this message translates to:
  /// **'طلباتي'**
  String get navMyRequests;

  /// No description provided for @navNotifications.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get navNotifications;

  /// No description provided for @navAccount.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get navAccount;

  /// No description provided for @navDonate.
  ///
  /// In ar, this message translates to:
  /// **'تبرع'**
  String get navDonate;

  /// No description provided for @navMyDonations.
  ///
  /// In ar, this message translates to:
  /// **'تبرعاتي'**
  String get navMyDonations;

  /// No description provided for @navDashboard.
  ///
  /// In ar, this message translates to:
  /// **'لوحة التحكم'**
  String get navDashboard;

  /// No description provided for @navTasks.
  ///
  /// In ar, this message translates to:
  /// **'المهام'**
  String get navTasks;

  /// No description provided for @navHistory.
  ///
  /// In ar, this message translates to:
  /// **'السجل'**
  String get navHistory;

  /// No description provided for @navAdmin.
  ///
  /// In ar, this message translates to:
  /// **'الإدارة'**
  String get navAdmin;

  /// No description provided for @homeGreeting.
  ///
  /// In ar, this message translates to:
  /// **'أهلًا، {name}'**
  String homeGreeting(String name);

  /// No description provided for @homeMessageBeneficiary.
  ///
  /// In ar, this message translates to:
  /// **'نحن هنا لنساعدك في الوصول لدوائك بأمان.'**
  String get homeMessageBeneficiary;

  /// No description provided for @homeMessageDonor.
  ///
  /// In ar, this message translates to:
  /// **'تبرعك القادم قد يكون سببًا في شفاء أحدهم.'**
  String get homeMessageDonor;

  /// No description provided for @homeSearchHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث باسم الدواء أو المادة الفعالة'**
  String get homeSearchHint;

  /// No description provided for @homeNeedMedicine.
  ///
  /// In ar, this message translates to:
  /// **'محتاج دواء'**
  String get homeNeedMedicine;

  /// No description provided for @homeNeedMedicineSub.
  ///
  /// In ar, this message translates to:
  /// **'قدّم طلبًا وسنراجعه'**
  String get homeNeedMedicineSub;

  /// No description provided for @homeHaveSurplus.
  ///
  /// In ar, this message translates to:
  /// **'عندي دواء فائض'**
  String get homeHaveSurplus;

  /// No description provided for @homeHaveSurplusSub.
  ///
  /// In ar, this message translates to:
  /// **'تبرّع عبر جهة معتمدة'**
  String get homeHaveSurplusSub;

  /// No description provided for @homeServices.
  ///
  /// In ar, this message translates to:
  /// **'كل الخدمات'**
  String get homeServices;

  /// No description provided for @homeLocationUnset.
  ///
  /// In ar, this message translates to:
  /// **'اختر محافظتك'**
  String get homeLocationUnset;

  /// No description provided for @homeBanner1Title.
  ///
  /// In ar, this message translates to:
  /// **'دواك الزيادة'**
  String get homeBanner1Title;

  /// No description provided for @homeBanner1Accent.
  ///
  /// In ar, this message translates to:
  /// **'ينقذ غيرك'**
  String get homeBanner1Accent;

  /// No description provided for @homeBanner1Sub.
  ///
  /// In ar, this message translates to:
  /// **'تبرّع بأدويتك السليمة عن طريق صيدلية معتمدة'**
  String get homeBanner1Sub;

  /// No description provided for @homeBanner1Cta.
  ///
  /// In ar, this message translates to:
  /// **'تبرّع الآن'**
  String get homeBanner1Cta;

  /// No description provided for @homeBanner2Title.
  ///
  /// In ar, this message translates to:
  /// **'محتاج دوا؟'**
  String get homeBanner2Title;

  /// No description provided for @homeBanner2Accent.
  ///
  /// In ar, this message translates to:
  /// **'اطلبه مجانًا'**
  String get homeBanner2Accent;

  /// No description provided for @homeBanner2Sub.
  ///
  /// In ar, this message translates to:
  /// **'قدّم طلبك وصيدلي مرخّص هيراجعه'**
  String get homeBanner2Sub;

  /// No description provided for @homeBanner2Cta.
  ///
  /// In ar, this message translates to:
  /// **'اطلب دوا'**
  String get homeBanner2Cta;

  /// No description provided for @homeBanner3Title.
  ///
  /// In ar, this message translates to:
  /// **'أقرب صيدلية'**
  String get homeBanner3Title;

  /// No description provided for @homeBanner3Accent.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة جنبك'**
  String get homeBanner3Accent;

  /// No description provided for @homeBanner3Sub.
  ///
  /// In ar, this message translates to:
  /// **'اعرف أماكن التسليم والاستلام في محافظتك'**
  String get homeBanner3Sub;

  /// No description provided for @homeBanner3Cta.
  ///
  /// In ar, this message translates to:
  /// **'افتح الخريطة'**
  String get homeBanner3Cta;

  /// No description provided for @homePerkFree.
  ///
  /// In ar, this message translates to:
  /// **'مجاني تمامًا'**
  String get homePerkFree;

  /// No description provided for @homePerkVerified.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة صيدلي'**
  String get homePerkVerified;

  /// No description provided for @homePerkSafe.
  ///
  /// In ar, this message translates to:
  /// **'آمن وموثوق'**
  String get homePerkSafe;

  /// No description provided for @homeAvailable.
  ///
  /// In ar, this message translates to:
  /// **'أدوية معتمدة ومتاحة'**
  String get homeAvailable;

  /// No description provided for @homeFacilities.
  ///
  /// In ar, this message translates to:
  /// **'جهات مشاركة'**
  String get homeFacilities;

  /// No description provided for @homeLatestUpdates.
  ///
  /// In ar, this message translates to:
  /// **'آخر التحديثات'**
  String get homeLatestUpdates;

  /// No description provided for @homeHowItWorks.
  ///
  /// In ar, this message translates to:
  /// **'كيف يعمل حياة لغيرك؟'**
  String get homeHowItWorks;

  /// No description provided for @how1.
  ///
  /// In ar, this message translates to:
  /// **'تسجّل التبرع بالدواء وتسلّمه لصيدلية معتمدة'**
  String get how1;

  /// No description provided for @how2.
  ///
  /// In ar, this message translates to:
  /// **'يفحص الصيدلي الصلاحية والعبوة وظروف التخزين'**
  String get how2;

  /// No description provided for @how3.
  ///
  /// In ar, this message translates to:
  /// **'يُعرض الدواء المعتمد فقط للمستفيدين'**
  String get how3;

  /// No description provided for @how4.
  ///
  /// In ar, this message translates to:
  /// **'يُراجع طلب المستفيد ويُستلم الدواء من الجهة المعتمدة'**
  String get how4;

  /// No description provided for @homeImpact.
  ///
  /// In ar, this message translates to:
  /// **'أثر المنصة'**
  String get homeImpact;

  /// No description provided for @homeImpactAvailable.
  ///
  /// In ar, this message translates to:
  /// **'دواء متاح'**
  String get homeImpactAvailable;

  /// No description provided for @homeImpactFacilities.
  ///
  /// In ar, this message translates to:
  /// **'جهة معتمدة'**
  String get homeImpactFacilities;

  /// No description provided for @homeNoUpdates.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تحديثات بعد'**
  String get homeNoUpdates;

  /// No description provided for @searchTitle.
  ///
  /// In ar, this message translates to:
  /// **'البحث عن دواء'**
  String get searchTitle;

  /// No description provided for @searchHint.
  ///
  /// In ar, this message translates to:
  /// **'اسم الدواء أو المادة الفعالة'**
  String get searchHint;

  /// No description provided for @searchAllGovernorates.
  ///
  /// In ar, this message translates to:
  /// **'كل المحافظات'**
  String get searchAllGovernorates;

  /// No description provided for @searchNoResults.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد نتائج مطابقة'**
  String get searchNoResults;

  /// No description provided for @searchNoResultsBody.
  ///
  /// In ar, this message translates to:
  /// **'لم نجد دواءً معتمدًا بهذا الاسم الآن. يمكنك تقديم طلب وسنخطرك عند توفره.'**
  String get searchNoResultsBody;

  /// No description provided for @searchRequestInstead.
  ///
  /// In ar, this message translates to:
  /// **'قدّم طلبًا لهذا الدواء'**
  String get searchRequestInstead;

  /// No description provided for @searchEmptyCatalog.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أدوية معتمدة متاحة حاليًا'**
  String get searchEmptyCatalog;

  /// No description provided for @searchEmptyCatalogBody.
  ///
  /// In ar, this message translates to:
  /// **'الأدوية تظهر هنا فقط بعد فحصها واعتمادها من صيدلية مرخّصة.'**
  String get searchEmptyCatalogBody;

  /// No description provided for @medicineDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الدواء'**
  String get medicineDetails;

  /// No description provided for @medicineName.
  ///
  /// In ar, this message translates to:
  /// **'اسم الدواء'**
  String get medicineName;

  /// No description provided for @medicineNameHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: Concor 5mg'**
  String get medicineNameHint;

  /// No description provided for @activeIngredient.
  ///
  /// In ar, this message translates to:
  /// **'المادة الفعالة'**
  String get activeIngredient;

  /// No description provided for @strength.
  ///
  /// In ar, this message translates to:
  /// **'التركيز'**
  String get strength;

  /// No description provided for @strengthHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: 500 مجم'**
  String get strengthHint;

  /// No description provided for @dosageForm.
  ///
  /// In ar, this message translates to:
  /// **'الشكل الدوائي'**
  String get dosageForm;

  /// No description provided for @quantity.
  ///
  /// In ar, this message translates to:
  /// **'الكمية (عدد العبوات)'**
  String get quantity;

  /// No description provided for @category.
  ///
  /// In ar, this message translates to:
  /// **'الفئة'**
  String get category;

  /// No description provided for @expiry.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الصلاحية'**
  String get expiry;

  /// No description provided for @expiryMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر'**
  String get expiryMonth;

  /// No description provided for @expiryYear.
  ///
  /// In ar, this message translates to:
  /// **'السنة'**
  String get expiryYear;

  /// No description provided for @expiryTooSoon.
  ///
  /// In ar, this message translates to:
  /// **'يجب أن تكون الصلاحية بعد شهرين على الأقل من الشهر الحالي.'**
  String get expiryTooSoon;

  /// No description provided for @availableAt.
  ///
  /// In ar, this message translates to:
  /// **'متاح لدى'**
  String get availableAt;

  /// No description provided for @approvedByFacility.
  ///
  /// In ar, this message translates to:
  /// **'تم فحصه واعتماده من جهة مرخّصة'**
  String get approvedByFacility;

  /// No description provided for @medicalDisclaimer.
  ///
  /// In ar, this message translates to:
  /// **'لا تستخدم أي دواء دون استشارة طبيب. الصرف يتم فقط عبر صيدلي في جهة معتمدة.'**
  String get medicalDisclaimer;

  /// No description provided for @requestThisMedicine.
  ///
  /// In ar, this message translates to:
  /// **'اطلب هذا الدواء'**
  String get requestThisMedicine;

  /// No description provided for @reportProblem.
  ///
  /// In ar, this message translates to:
  /// **'الإبلاغ عن مشكلة'**
  String get reportProblem;

  /// No description provided for @formTablets.
  ///
  /// In ar, this message translates to:
  /// **'أقراص'**
  String get formTablets;

  /// No description provided for @formCapsules.
  ///
  /// In ar, this message translates to:
  /// **'كبسولات'**
  String get formCapsules;

  /// No description provided for @formSyrup.
  ///
  /// In ar, this message translates to:
  /// **'شراب'**
  String get formSyrup;

  /// No description provided for @formInjection.
  ///
  /// In ar, this message translates to:
  /// **'حقن'**
  String get formInjection;

  /// No description provided for @formCream.
  ///
  /// In ar, this message translates to:
  /// **'كريم / مرهم'**
  String get formCream;

  /// No description provided for @formDrops.
  ///
  /// In ar, this message translates to:
  /// **'قطرة'**
  String get formDrops;

  /// No description provided for @formInhaler.
  ///
  /// In ar, this message translates to:
  /// **'بخاخ'**
  String get formInhaler;

  /// No description provided for @formOther.
  ///
  /// In ar, this message translates to:
  /// **'أخرى'**
  String get formOther;

  /// No description provided for @donateTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة تبرع'**
  String get donateTitle;

  /// No description provided for @donateStepMedicine.
  ///
  /// In ar, this message translates to:
  /// **'بيانات الدواء'**
  String get donateStepMedicine;

  /// No description provided for @donateStepPhotos.
  ///
  /// In ar, this message translates to:
  /// **'صور الدواء'**
  String get donateStepPhotos;

  /// No description provided for @donateStepDropoff.
  ///
  /// In ar, this message translates to:
  /// **'جهة التسليم'**
  String get donateStepDropoff;

  /// No description provided for @donateStepReview.
  ///
  /// In ar, this message translates to:
  /// **'المراجعة'**
  String get donateStepReview;

  /// No description provided for @donateRulesTitle.
  ///
  /// In ar, this message translates to:
  /// **'قبل أن تتبرع'**
  String get donateRulesTitle;

  /// No description provided for @donateRule1.
  ///
  /// In ar, this message translates to:
  /// **'العبوة أصلية ومغلقة والشرائط سليمة'**
  String get donateRule1;

  /// No description provided for @donateRule2.
  ///
  /// In ar, this message translates to:
  /// **'الصلاحية متبقية لشهرين على الأقل'**
  String get donateRule2;

  /// No description provided for @donateRule3.
  ///
  /// In ar, this message translates to:
  /// **'لا أدوية سائلة مفتوحة أو أدوية تحتاج تبريدًا مستمرًا'**
  String get donateRule3;

  /// No description provided for @donateRule4.
  ///
  /// In ar, this message translates to:
  /// **'التبرع مجاني تمامًا ولا يُقبل أي مقابل'**
  String get donateRule4;

  /// No description provided for @donateRulesAccept.
  ///
  /// In ar, this message translates to:
  /// **'أؤكد أن الدواء يطابق الشروط'**
  String get donateRulesAccept;

  /// No description provided for @storageNote.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات التخزين'**
  String get storageNote;

  /// No description provided for @storageNoteHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: محفوظ في درجة حرارة الغرفة بعيدًا عن الشمس'**
  String get storageNoteHint;

  /// No description provided for @photosHint.
  ///
  /// In ar, this message translates to:
  /// **'أضف من 1 إلى 4 صور واضحة للعبوة وتاريخ الصلاحية'**
  String get photosHint;

  /// No description provided for @photosAdd.
  ///
  /// In ar, this message translates to:
  /// **'إضافة صورة'**
  String get photosAdd;

  /// No description provided for @photosRequired.
  ///
  /// In ar, this message translates to:
  /// **'أضف صورة واحدة على الأقل'**
  String get photosRequired;

  /// No description provided for @photoTooLarge.
  ///
  /// In ar, this message translates to:
  /// **'حجم الصورة أكبر من 5 ميجابايت'**
  String get photoTooLarge;

  /// No description provided for @dropoffHint.
  ///
  /// In ar, this message translates to:
  /// **'اختر الصيدلية أو الجهة المعتمدة التي ستسلّم إليها الدواء. لا يتم التسليم بين الأفراد.'**
  String get dropoffHint;

  /// No description provided for @dropoffNone.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد جهات معتمدة في هذه المحافظة بعد'**
  String get dropoffNone;

  /// No description provided for @donateSubmit.
  ///
  /// In ar, this message translates to:
  /// **'إرسال التبرع للمراجعة'**
  String get donateSubmit;

  /// No description provided for @donateSuccessTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال تبرعك'**
  String get donateSuccessTitle;

  /// No description provided for @donateSuccessBody.
  ///
  /// In ar, this message translates to:
  /// **'ستراجع الصيدلية بياناتك. سلّم الدواء للجهة المختارة عندما يُطلب منك ذلك.'**
  String get donateSuccessBody;

  /// No description provided for @myDonations.
  ///
  /// In ar, this message translates to:
  /// **'تبرعاتي'**
  String get myDonations;

  /// No description provided for @myDonationsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لم تضف أي تبرعات بعد'**
  String get myDonationsEmpty;

  /// No description provided for @myDonationsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ بأول تبرع، وتابع حالته خطوة بخطوة.'**
  String get myDonationsEmptyBody;

  /// No description provided for @donationDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل التبرع'**
  String get donationDetails;

  /// No description provided for @withdrawDonation.
  ///
  /// In ar, this message translates to:
  /// **'سحب التبرع'**
  String get withdrawDonation;

  /// No description provided for @withdrawConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد سحب هذا التبرع؟'**
  String get withdrawConfirm;

  /// No description provided for @requestTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلب دواء'**
  String get requestTitle;

  /// No description provided for @requestStepMedicine.
  ///
  /// In ar, this message translates to:
  /// **'الدواء المطلوب'**
  String get requestStepMedicine;

  /// No description provided for @requestStepPrescription.
  ///
  /// In ar, this message translates to:
  /// **'الروشتة'**
  String get requestStepPrescription;

  /// No description provided for @requestStepContact.
  ///
  /// In ar, this message translates to:
  /// **'بيانات التواصل'**
  String get requestStepContact;

  /// No description provided for @requestStepFacility.
  ///
  /// In ar, this message translates to:
  /// **'جهة الاستلام'**
  String get requestStepFacility;

  /// No description provided for @requestForSomeoneElse.
  ///
  /// In ar, this message translates to:
  /// **'أطلب لشخص آخر'**
  String get requestForSomeoneElse;

  /// No description provided for @patientName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المريض'**
  String get patientName;

  /// No description provided for @relation.
  ///
  /// In ar, this message translates to:
  /// **'صلة القرابة'**
  String get relation;

  /// No description provided for @notes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات'**
  String get notes;

  /// No description provided for @notesHint.
  ///
  /// In ar, this message translates to:
  /// **'أي معلومات تساعد في مراجعة الطلب'**
  String get notesHint;

  /// No description provided for @requiresPrescription.
  ///
  /// In ar, this message translates to:
  /// **'هذا الدواء يحتاج روشتة'**
  String get requiresPrescription;

  /// No description provided for @prescriptionHint.
  ///
  /// In ar, this message translates to:
  /// **'ارفع صورة واضحة للروشتة (حتى 3 ملفات). تُعرض فقط للمختصين المكلّفين بطلبك.'**
  String get prescriptionHint;

  /// No description provided for @prescriptionAdd.
  ///
  /// In ar, this message translates to:
  /// **'رفع الروشتة'**
  String get prescriptionAdd;

  /// No description provided for @prescriptionRequired.
  ///
  /// In ar, this message translates to:
  /// **'الروشتة مطلوبة لهذا الدواء'**
  String get prescriptionRequired;

  /// No description provided for @contactName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم بالكامل'**
  String get contactName;

  /// No description provided for @contactAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان (المنطقة)'**
  String get contactAddress;

  /// No description provided for @contactPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'بياناتك لا تظهر للطبيب، وتظهر فقط للصيدلي المسؤول عن طلبك.'**
  String get contactPrivacy;

  /// No description provided for @facilityChoose.
  ///
  /// In ar, this message translates to:
  /// **'اختر جهة الاستلام'**
  String get facilityChoose;

  /// No description provided for @requestSubmit.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الطلب'**
  String get requestSubmit;

  /// No description provided for @requestSuccessTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال طلبك'**
  String get requestSuccessTitle;

  /// No description provided for @requestSuccessBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم مراجعة الطلب من مختص. تابع الحالة من «طلباتي».'**
  String get requestSuccessBody;

  /// No description provided for @myRequests.
  ///
  /// In ar, this message translates to:
  /// **'طلباتي'**
  String get myRequests;

  /// No description provided for @myRequestsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد طلبات بعد'**
  String get myRequestsEmpty;

  /// No description provided for @myRequestsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'عندما تقدم طلبًا ستتابع حالته هنا.'**
  String get myRequestsEmptyBody;

  /// No description provided for @requestDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الطلب'**
  String get requestDetails;

  /// No description provided for @requestTimeline.
  ///
  /// In ar, this message translates to:
  /// **'سجل التحديثات'**
  String get requestTimeline;

  /// No description provided for @approvedPickupBody.
  ///
  /// In ar, this message translates to:
  /// **'تمت الموافقة على طلبك. يُصرف الدواء فقط من خلال الصيدلي في الجهة المعتمدة المختارة، مع إبراز إثبات الهوية.'**
  String get approvedPickupBody;

  /// No description provided for @cancelRequest.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الطلب'**
  String get cancelRequest;

  /// No description provided for @cancelRequestConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد إلغاء هذا الطلب؟'**
  String get cancelRequestConfirm;

  /// No description provided for @infoRequested.
  ///
  /// In ar, this message translates to:
  /// **'مطلوب معلومات إضافية'**
  String get infoRequested;

  /// No description provided for @infoResponse.
  ///
  /// In ar, this message translates to:
  /// **'ردك'**
  String get infoResponse;

  /// No description provided for @sendResponse.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الرد'**
  String get sendResponse;

  /// No description provided for @rejectionReason.
  ///
  /// In ar, this message translates to:
  /// **'سبب الرفض'**
  String get rejectionReason;

  /// No description provided for @appeal.
  ///
  /// In ar, this message translates to:
  /// **'تقديم اعتراض'**
  String get appeal;

  /// No description provided for @appealReason.
  ///
  /// In ar, this message translates to:
  /// **'سبب الاعتراض'**
  String get appealReason;

  /// No description provided for @appealHint.
  ///
  /// In ar, this message translates to:
  /// **'اشرح لماذا تعتقد أن القرار يحتاج مراجعة (10 أحرف على الأقل)'**
  String get appealHint;

  /// No description provided for @appealSent.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال الاعتراض وسيُراجع من الإدارة'**
  String get appealSent;

  /// No description provided for @appealUsed.
  ///
  /// In ar, this message translates to:
  /// **'تم استخدام حق الاعتراض لهذا الطلب'**
  String get appealUsed;

  /// No description provided for @statusSubmitted.
  ///
  /// In ar, this message translates to:
  /// **'تم الإرسال'**
  String get statusSubmitted;

  /// No description provided for @statusUnderReview.
  ///
  /// In ar, this message translates to:
  /// **'قيد المراجعة'**
  String get statusUnderReview;

  /// No description provided for @statusNeedsInfo.
  ///
  /// In ar, this message translates to:
  /// **'مطلوب استكمال'**
  String get statusNeedsInfo;

  /// No description provided for @statusMedicalReview.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة طبية'**
  String get statusMedicalReview;

  /// No description provided for @statusPharmacyReview.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة صيدلانية'**
  String get statusPharmacyReview;

  /// No description provided for @statusApproved.
  ///
  /// In ar, this message translates to:
  /// **'معتمد'**
  String get statusApproved;

  /// No description provided for @statusRejected.
  ///
  /// In ar, this message translates to:
  /// **'مرفوض'**
  String get statusRejected;

  /// No description provided for @statusAppealed.
  ///
  /// In ar, this message translates to:
  /// **'اعتراض قيد المراجعة'**
  String get statusAppealed;

  /// No description provided for @statusFulfilled.
  ///
  /// In ar, this message translates to:
  /// **'تم الصرف'**
  String get statusFulfilled;

  /// No description provided for @statusCancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغي'**
  String get statusCancelled;

  /// No description provided for @statusAccepted.
  ///
  /// In ar, this message translates to:
  /// **'مقبول'**
  String get statusAccepted;

  /// No description provided for @statusReceived.
  ///
  /// In ar, this message translates to:
  /// **'تم الاستلام بالصيدلية'**
  String get statusReceived;

  /// No description provided for @statusAvailable.
  ///
  /// In ar, this message translates to:
  /// **'متاح للمستفيدين'**
  String get statusAvailable;

  /// No description provided for @statusDispensed.
  ///
  /// In ar, this message translates to:
  /// **'تم الصرف'**
  String get statusDispensed;

  /// No description provided for @statusWithdrawn.
  ///
  /// In ar, this message translates to:
  /// **'مسحوب'**
  String get statusWithdrawn;

  /// No description provided for @statusWithdrawnByFacility.
  ///
  /// In ar, this message translates to:
  /// **'أُزيل من القائمة'**
  String get statusWithdrawnByFacility;

  /// No description provided for @statusPending.
  ///
  /// In ar, this message translates to:
  /// **'قيد المراجعة'**
  String get statusPending;

  /// No description provided for @statusActive.
  ///
  /// In ar, this message translates to:
  /// **'مفعّل'**
  String get statusActive;

  /// No description provided for @statusSuspended.
  ///
  /// In ar, this message translates to:
  /// **'موقوف'**
  String get statusSuspended;

  /// No description provided for @staffDashboard.
  ///
  /// In ar, this message translates to:
  /// **'لوحة التحكم'**
  String get staffDashboard;

  /// No description provided for @staffQueueNew.
  ///
  /// In ar, this message translates to:
  /// **'جديدة'**
  String get staffQueueNew;

  /// No description provided for @staffQueueInReview.
  ///
  /// In ar, this message translates to:
  /// **'قيد المراجعة'**
  String get staffQueueInReview;

  /// No description provided for @staffQueueNeedsInfo.
  ///
  /// In ar, this message translates to:
  /// **'تحتاج استكمال'**
  String get staffQueueNeedsInfo;

  /// No description provided for @staffQueueDone.
  ///
  /// In ar, this message translates to:
  /// **'منتهية'**
  String get staffQueueDone;

  /// No description provided for @staffTotalAssigned.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المحال إليك'**
  String get staffTotalAssigned;

  /// No description provided for @staffRequests.
  ///
  /// In ar, this message translates to:
  /// **'طلبات الأدوية'**
  String get staffRequests;

  /// No description provided for @staffDonations.
  ///
  /// In ar, this message translates to:
  /// **'التبرعات الواردة'**
  String get staffDonations;

  /// No description provided for @staffNoTasks.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مهام حاليًا'**
  String get staffNoTasks;

  /// No description provided for @staffNoTasksBody.
  ///
  /// In ar, this message translates to:
  /// **'ستظهر هنا الطلبات والتبرعات المحالة إليك.'**
  String get staffNoTasksBody;

  /// No description provided for @staffHistoryEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد سجل بعد'**
  String get staffHistoryEmpty;

  /// No description provided for @reviewRequest.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة الطلب'**
  String get reviewRequest;

  /// No description provided for @reviewDonation.
  ///
  /// In ar, this message translates to:
  /// **'مراجعة التبرع'**
  String get reviewDonation;

  /// No description provided for @reviewDocuments.
  ///
  /// In ar, this message translates to:
  /// **'المستندات الطبية'**
  String get reviewDocuments;

  /// No description provided for @reviewNoDocuments.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مستندات مرفقة'**
  String get reviewNoDocuments;

  /// No description provided for @reviewDocumentLoadFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذر عرض المستند'**
  String get reviewDocumentLoadFailed;

  /// No description provided for @reviewInternalNotes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات مهنية داخلية'**
  String get reviewInternalNotes;

  /// No description provided for @reviewAddNote.
  ///
  /// In ar, this message translates to:
  /// **'إضافة ملاحظة'**
  String get reviewAddNote;

  /// No description provided for @reviewNoteHint.
  ///
  /// In ar, this message translates to:
  /// **'تظهر للمراجعين فقط، ولا تظهر للمستفيد'**
  String get reviewNoteHint;

  /// No description provided for @reviewRiskFlags.
  ///
  /// In ar, this message translates to:
  /// **'مؤشرات تحتاج انتباه'**
  String get reviewRiskFlags;

  /// No description provided for @riskDuplicatePrescription.
  ///
  /// In ar, this message translates to:
  /// **'نفس صورة الروشتة استُخدمت في طلب آخر'**
  String get riskDuplicatePrescription;

  /// No description provided for @riskManyRequests.
  ///
  /// In ar, this message translates to:
  /// **'عدد كبير من الطلبات من نفس الحساب مؤخرًا'**
  String get riskManyRequests;

  /// No description provided for @riskNoPrescription.
  ///
  /// In ar, this message translates to:
  /// **'دواء يحتاج روشتة بدون مرفقات'**
  String get riskNoPrescription;

  /// No description provided for @riskNone.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مؤشرات خطر تلقائية. القرار النهائي يعود للمراجع.'**
  String get riskNone;

  /// No description provided for @riskAutoNote.
  ///
  /// In ar, this message translates to:
  /// **'المؤشرات مساعدة فقط ولا تعني الرفض. لا يُعتمد أي طلب آليًا.'**
  String get riskAutoNote;

  /// No description provided for @actionStartReview.
  ///
  /// In ar, this message translates to:
  /// **'بدء المراجعة'**
  String get actionStartReview;

  /// No description provided for @actionApprove.
  ///
  /// In ar, this message translates to:
  /// **'اعتماد'**
  String get actionApprove;

  /// No description provided for @actionApproveMedical.
  ///
  /// In ar, this message translates to:
  /// **'اعتماد المراجعة الطبية'**
  String get actionApproveMedical;

  /// No description provided for @actionReject.
  ///
  /// In ar, this message translates to:
  /// **'رفض'**
  String get actionReject;

  /// No description provided for @actionRequestInfo.
  ///
  /// In ar, this message translates to:
  /// **'طلب معلومات إضافية'**
  String get actionRequestInfo;

  /// No description provided for @actionSendToDoctor.
  ///
  /// In ar, this message translates to:
  /// **'إحالة لمراجعة طبية'**
  String get actionSendToDoctor;

  /// No description provided for @actionSendToPharmacy.
  ///
  /// In ar, this message translates to:
  /// **'تحويل لمراجعة صيدلانية'**
  String get actionSendToPharmacy;

  /// No description provided for @actionFulfil.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الصرف'**
  String get actionFulfil;

  /// No description provided for @actionAccept.
  ///
  /// In ar, this message translates to:
  /// **'قبول التبرع'**
  String get actionAccept;

  /// No description provided for @actionMarkReceived.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الاستلام'**
  String get actionMarkReceived;

  /// No description provided for @actionMakeAvailable.
  ///
  /// In ar, this message translates to:
  /// **'إتاحة للمستفيدين'**
  String get actionMakeAvailable;

  /// No description provided for @actionUnlist.
  ///
  /// In ar, this message translates to:
  /// **'إزالة من القائمة'**
  String get actionUnlist;

  /// No description provided for @actionReasonHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب السبب بوضوح (5 أحرف على الأقل)'**
  String get actionReasonHint;

  /// No description provided for @actionInfoHint.
  ///
  /// In ar, this message translates to:
  /// **'ما المطلوب من المستفيد؟'**
  String get actionInfoHint;

  /// No description provided for @actionDone.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث الحالة'**
  String get actionDone;

  /// No description provided for @dispensingDisabled.
  ///
  /// In ar, this message translates to:
  /// **'الصرف الفعلي غير مفعّل بعد على المنصة حتى اعتماد المسار القانوني والطبي.'**
  String get dispensingDisabled;

  /// No description provided for @doctorScopeNote.
  ///
  /// In ar, this message translates to:
  /// **'المراجعة الطبية لا تتضمن تشخيصًا أو إصدار وصفات، ولا تعتمد صرف الدواء.'**
  String get doctorScopeNote;

  /// No description provided for @checksTitle.
  ///
  /// In ar, this message translates to:
  /// **'فحص الصيدلي'**
  String get checksTitle;

  /// No description provided for @checkExpiry.
  ///
  /// In ar, this message translates to:
  /// **'الصلاحية مطابقة ومتبقية لفترة كافية'**
  String get checkExpiry;

  /// No description provided for @checkPackaging.
  ///
  /// In ar, this message translates to:
  /// **'العبوة أصلية وسليمة'**
  String get checkPackaging;

  /// No description provided for @checkStorage.
  ///
  /// In ar, this message translates to:
  /// **'ظروف التخزين مناسبة'**
  String get checkStorage;

  /// No description provided for @checkNotRestricted.
  ///
  /// In ar, this message translates to:
  /// **'ليس من الأدوية المقيدة أو المخدرة'**
  String get checkNotRestricted;

  /// No description provided for @batchNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم التشغيلة'**
  String get batchNumber;

  /// No description provided for @checksRequired.
  ///
  /// In ar, this message translates to:
  /// **'يجب تأكيد جميع الفحوصات قبل القبول'**
  String get checksRequired;

  /// No description provided for @adminTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإدارة'**
  String get adminTitle;

  /// No description provided for @adminMobileNote.
  ///
  /// In ar, this message translates to:
  /// **'هذه نسخة مختصرة للمتابعة السريعة. لوحة الإدارة الكاملة على الويب.'**
  String get adminMobileNote;

  /// No description provided for @adminPendingAccounts.
  ///
  /// In ar, this message translates to:
  /// **'حسابات بانتظار الاعتماد'**
  String get adminPendingAccounts;

  /// No description provided for @adminPendingFacilities.
  ///
  /// In ar, this message translates to:
  /// **'جهات بانتظار الاعتماد'**
  String get adminPendingFacilities;

  /// No description provided for @adminNoPending.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد حسابات بانتظار الاعتماد'**
  String get adminNoPending;

  /// No description provided for @adminAwaitingDoctor.
  ///
  /// In ar, this message translates to:
  /// **'طلبات بانتظار إسناد طبيب'**
  String get adminAwaitingDoctor;

  /// No description provided for @adminAppeals.
  ///
  /// In ar, this message translates to:
  /// **'اعتراضات'**
  String get adminAppeals;

  /// No description provided for @adminActivate.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل'**
  String get adminActivate;

  /// No description provided for @adminRejectAccount.
  ///
  /// In ar, this message translates to:
  /// **'رفض'**
  String get adminRejectAccount;

  /// No description provided for @adminSuspend.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف'**
  String get adminSuspend;

  /// No description provided for @adminAssignDoctor.
  ///
  /// In ar, this message translates to:
  /// **'إسناد لطبيب'**
  String get adminAssignDoctor;

  /// No description provided for @adminChooseDoctor.
  ///
  /// In ar, this message translates to:
  /// **'اختر الطبيب'**
  String get adminChooseDoctor;

  /// No description provided for @adminFacility.
  ///
  /// In ar, this message translates to:
  /// **'الجهة التابع لها'**
  String get adminFacility;

  /// No description provided for @adminStatUsers.
  ///
  /// In ar, this message translates to:
  /// **'المستخدمون'**
  String get adminStatUsers;

  /// No description provided for @adminStatOpenRequests.
  ///
  /// In ar, this message translates to:
  /// **'طلبات مفتوحة'**
  String get adminStatOpenRequests;

  /// No description provided for @adminStatDonations.
  ///
  /// In ar, this message translates to:
  /// **'تبرعات'**
  String get adminStatDonations;

  /// No description provided for @notificationsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get notificationsTitle;

  /// No description provided for @notificationsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد إشعارات'**
  String get notificationsEmpty;

  /// No description provided for @notificationsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'سنخطرك هنا بأي تحديث على طلباتك وتبرعاتك.'**
  String get notificationsEmptyBody;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الكل كمقروء'**
  String get notificationsMarkAllRead;

  /// No description provided for @profileTitle.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get profileTitle;

  /// No description provided for @profileEdit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل البيانات'**
  String get profileEdit;

  /// No description provided for @profilePhone.
  ///
  /// In ar, this message translates to:
  /// **'الهاتف'**
  String get profilePhone;

  /// No description provided for @profilePhoneNotVerified.
  ///
  /// In ar, this message translates to:
  /// **'غير مؤكد'**
  String get profilePhoneNotVerified;

  /// No description provided for @profileVerifyPhone.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الهاتف'**
  String get profileVerifyPhone;

  /// No description provided for @profileSwitchRole.
  ///
  /// In ar, this message translates to:
  /// **'التبديل إلى {role}'**
  String profileSwitchRole(String role);

  /// No description provided for @profileProfessional.
  ///
  /// In ar, this message translates to:
  /// **'البيانات المهنية'**
  String get profileProfessional;

  /// No description provided for @profileDeleteAccount.
  ///
  /// In ar, this message translates to:
  /// **'طلب حذف الحساب والبيانات'**
  String get profileDeleteAccount;

  /// No description provided for @profileDeleteConfirm.
  ///
  /// In ar, this message translates to:
  /// **'سيتم إرسال طلب حذف حسابك وبياناتك للإدارة، وتنفيذه خلال 30 يومًا وفق سياسة الاحتفاظ بالبيانات. هل أنت متأكد؟'**
  String get profileDeleteConfirm;

  /// No description provided for @profileDeleteRequested.
  ///
  /// In ar, this message translates to:
  /// **'تم استلام طلب حذف الحساب'**
  String get profileDeleteRequested;

  /// No description provided for @profileSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ البيانات'**
  String get profileSaved;

  /// No description provided for @professionalTitle.
  ///
  /// In ar, this message translates to:
  /// **'البيانات المهنية'**
  String get professionalTitle;

  /// No description provided for @professionalSpecialty.
  ///
  /// In ar, this message translates to:
  /// **'التخصص'**
  String get professionalSpecialty;

  /// No description provided for @professionalLicense.
  ///
  /// In ar, this message translates to:
  /// **'رقم الترخيص / القيد المهني'**
  String get professionalLicense;

  /// No description provided for @professionalWorkplace.
  ///
  /// In ar, this message translates to:
  /// **'جهة العمل'**
  String get professionalWorkplace;

  /// No description provided for @professionalYears.
  ///
  /// In ar, this message translates to:
  /// **'سنوات الخبرة'**
  String get professionalYears;

  /// No description provided for @professionalBio.
  ///
  /// In ar, this message translates to:
  /// **'نبذة تعريفية'**
  String get professionalBio;

  /// No description provided for @professionalLinks.
  ///
  /// In ar, this message translates to:
  /// **'روابط مهنية'**
  String get professionalLinks;

  /// No description provided for @professionalLicenseFiles.
  ///
  /// In ar, this message translates to:
  /// **'مستندات الترخيص'**
  String get professionalLicenseFiles;

  /// No description provided for @professionalLicenseFilesHint.
  ///
  /// In ar, this message translates to:
  /// **'صورة أو PDF لكارنيه النقابة أو الترخيص. تُعرض للإدارة فقط.'**
  String get professionalLicenseFilesHint;

  /// No description provided for @professionalVerified.
  ///
  /// In ar, this message translates to:
  /// **'تم التحقق'**
  String get professionalVerified;

  /// No description provided for @professionalNotVerified.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار التحقق'**
  String get professionalNotVerified;

  /// No description provided for @professionalLockedNote.
  ///
  /// In ar, this message translates to:
  /// **'بيانات الترخيص لا يمكن تعديلها بعد التحقق. تواصل مع الإدارة لأي تصحيح.'**
  String get professionalLockedNote;

  /// No description provided for @facilityRegisterTitle.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الجهة'**
  String get facilityRegisterTitle;

  /// No description provided for @facilityName.
  ///
  /// In ar, this message translates to:
  /// **'اسم الصيدلية / الجهة'**
  String get facilityName;

  /// No description provided for @facilityAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get facilityAddress;

  /// No description provided for @facilityPhone.
  ///
  /// In ar, this message translates to:
  /// **'هاتف الجهة'**
  String get facilityPhone;

  /// No description provided for @facilityLicense.
  ///
  /// In ar, this message translates to:
  /// **'رقم ترخيص الجهة'**
  String get facilityLicense;

  /// No description provided for @facilityTypePharmacy.
  ///
  /// In ar, this message translates to:
  /// **'صيدلية'**
  String get facilityTypePharmacy;

  /// No description provided for @facilityTypeCharity.
  ///
  /// In ar, this message translates to:
  /// **'جمعية خيرية'**
  String get facilityTypeCharity;

  /// No description provided for @facilitySubmitted.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال بيانات الجهة للمراجعة'**
  String get facilitySubmitted;

  /// No description provided for @settingsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get settingsLanguage;

  /// No description provided for @settingsTheme.
  ///
  /// In ar, this message translates to:
  /// **'المظهر'**
  String get settingsTheme;

  /// No description provided for @themeSystem.
  ///
  /// In ar, this message translates to:
  /// **'حسب النظام'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In ar, this message translates to:
  /// **'فاتح'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ar, this message translates to:
  /// **'داكن'**
  String get themeDark;

  /// No description provided for @settingsNotifications.
  ///
  /// In ar, this message translates to:
  /// **'تفضيلات الإشعارات'**
  String get settingsNotifications;

  /// No description provided for @notifRequestUpdates.
  ///
  /// In ar, this message translates to:
  /// **'تحديثات الطلبات'**
  String get notifRequestUpdates;

  /// No description provided for @notifDonationUpdates.
  ///
  /// In ar, this message translates to:
  /// **'تحديثات التبرعات'**
  String get notifDonationUpdates;

  /// No description provided for @notifAvailability.
  ///
  /// In ar, this message translates to:
  /// **'توفر دواء طلبته'**
  String get notifAvailability;

  /// No description provided for @notifAdmin.
  ///
  /// In ar, this message translates to:
  /// **'إشعارات إدارية مهمة'**
  String get notifAdmin;

  /// No description provided for @supportTitle.
  ///
  /// In ar, this message translates to:
  /// **'الدعم والمساعدة'**
  String get supportTitle;

  /// No description provided for @supportFaq1Q.
  ///
  /// In ar, this message translates to:
  /// **'هل يمكنني تسليم الدواء مباشرة لشخص محتاج؟'**
  String get supportFaq1Q;

  /// No description provided for @supportFaq1A.
  ///
  /// In ar, this message translates to:
  /// **'لا. حفاظًا على سلامة المرضى، يتم التسليم والصرف فقط عبر صيدلية أو جهة مرخّصة بعد الفحص.'**
  String get supportFaq1A;

  /// No description provided for @supportFaq2Q.
  ///
  /// In ar, this message translates to:
  /// **'لماذا رُفض تبرعي؟'**
  String get supportFaq2Q;

  /// No description provided for @supportFaq2A.
  ///
  /// In ar, this message translates to:
  /// **'يُرفض الدواء إذا كانت صلاحيته قريبة أو العبوة غير سليمة أو ظروف تخزينه غير مناسبة. ستجد السبب في تفاصيل التبرع.'**
  String get supportFaq2A;

  /// No description provided for @supportFaq3Q.
  ///
  /// In ar, this message translates to:
  /// **'من يرى روشتتي؟'**
  String get supportFaq3Q;

  /// No description provided for @supportFaq3A.
  ///
  /// In ar, this message translates to:
  /// **'فقط المختصون المكلّفون بطلبك (الصيدلي و/أو الطبيب المراجع) والإدارة عند الحاجة.'**
  String get supportFaq3A;

  /// No description provided for @supportFaq4Q.
  ///
  /// In ar, this message translates to:
  /// **'هل الخدمة مجانية؟'**
  String get supportFaq4Q;

  /// No description provided for @supportFaq4A.
  ///
  /// In ar, this message translates to:
  /// **'نعم، حياة لغيرك مبادرة خيرية ولا يُسمح بأي مقابل مادي.'**
  String get supportFaq4A;

  /// No description provided for @supportReport.
  ///
  /// In ar, this message translates to:
  /// **'الإبلاغ عن مشكلة'**
  String get supportReport;

  /// No description provided for @reportTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإبلاغ عن مشكلة'**
  String get reportTitle;

  /// No description provided for @reportType.
  ///
  /// In ar, this message translates to:
  /// **'نوع البلاغ'**
  String get reportType;

  /// No description provided for @reportTypeMedicine.
  ///
  /// In ar, this message translates to:
  /// **'دواء مشكوك فيه'**
  String get reportTypeMedicine;

  /// No description provided for @reportTypeFacility.
  ///
  /// In ar, this message translates to:
  /// **'جهة'**
  String get reportTypeFacility;

  /// No description provided for @reportTypeRequest.
  ///
  /// In ar, this message translates to:
  /// **'طلب أو عملية'**
  String get reportTypeRequest;

  /// No description provided for @reportTypeApp.
  ///
  /// In ar, this message translates to:
  /// **'مشكلة في التطبيق'**
  String get reportTypeApp;

  /// No description provided for @reportReason.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get reportReason;

  /// No description provided for @reportDetails.
  ///
  /// In ar, this message translates to:
  /// **'التفاصيل'**
  String get reportDetails;

  /// No description provided for @reportSent.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال البلاغ. شكرًا لمساعدتك.'**
  String get reportSent;

  /// No description provided for @aboutTitle.
  ///
  /// In ar, this message translates to:
  /// **'عن حياة لغيرك'**
  String get aboutTitle;

  /// No description provided for @aboutBody.
  ///
  /// In ar, this message translates to:
  /// **'حياة لغيرك مبادرة مجتمعية لتقليل هدر الأدوية وإيصال الأدوية الفائضة السليمة إلى من يحتاجها، عبر صيدليات وجهات مرخّصة، وبمراجعة مختصين.'**
  String get aboutBody;

  /// No description provided for @aboutNotPharmacy.
  ///
  /// In ar, this message translates to:
  /// **'حياة لغيرك ليس صيدلية إلكترونية، ولا يبيع الأدوية، ولا يسمح بتداولها بين الأفراد.'**
  String get aboutNotPharmacy;

  /// No description provided for @aboutVersion.
  ///
  /// In ar, this message translates to:
  /// **'الإصدار {version}'**
  String aboutVersion(String version);

  /// No description provided for @legalTerms.
  ///
  /// In ar, this message translates to:
  /// **'الشروط والأحكام'**
  String get legalTerms;

  /// No description provided for @legalPrivacy.
  ///
  /// In ar, this message translates to:
  /// **'سياسة الخصوصية'**
  String get legalPrivacy;

  /// No description provided for @legalMedical.
  ///
  /// In ar, this message translates to:
  /// **'إخلاء المسؤولية الطبية'**
  String get legalMedical;

  /// No description provided for @legalDraftNote.
  ///
  /// In ar, this message translates to:
  /// **'مسودة أولية — يجب مراجعتها قانونيًا قبل الإطلاق.'**
  String get legalDraftNote;

  /// No description provided for @legalTermsBody.
  ///
  /// In ar, this message translates to:
  /// **'1. حياة لغيرك منصة خيرية تنظيمية ولا تبيع الأدوية.\n2. يُمنع عرض أو طلب أي مقابل مادي.\n3. يتم استلام الأدوية وفحصها وصرفها عبر جهات مرخّصة فقط.\n4. للمنصة والجهات المعتمدة رفض أي دواء أو طلب لا يطابق الضوابط.\n5. يُحظر تقديم بيانات أو مستندات غير صحيحة، وقد يؤدي ذلك لإيقاف الحساب.\n6. يحق للمستخدم الاعتراض مرة واحدة على قرار رفض الطلب.'**
  String get legalTermsBody;

  /// No description provided for @legalPrivacyBody.
  ///
  /// In ar, this message translates to:
  /// **'نجمع الحد الأدنى من البيانات اللازمة لتشغيل الخدمة: الاسم، رقم الهاتف المؤكد، المحافظة، بيانات الأدوية، والروشتات عند الحاجة.\n\nالروشتات والمستندات الطبية تُخزن بشكل خاص ولا يصل إليها إلا المختصون المكلّفون بطلبك والإدارة عند الحاجة. الطبيب المراجع لا يرى بيانات التواصل الخاصة بك.\n\nكل وصول أو إجراء حساس يُسجل في سجل تدقيق.\n\nيمكنك طلب حذف حسابك وبياناتك من صفحة «حسابي»، ويتم التنفيذ خلال 30 يومًا، مع الاحتفاظ بما يلزم قانونًا من سجلات.'**
  String get legalPrivacyBody;

  /// No description provided for @legalMedicalBody.
  ///
  /// In ar, this message translates to:
  /// **'المعلومات في التطبيق ليست نصيحة طبية. لا تستخدم أي دواء دون استشارة طبيب. المراجعة الطبية في حياة لغيرك تقتصر على التحقق من ملاءمة الطلب، ولا تشمل التشخيص أو إصدار وصفات.'**
  String get legalMedicalBody;

  /// No description provided for @adminAdd.
  ///
  /// In ar, this message translates to:
  /// **'إضافة'**
  String get adminAdd;

  /// No description provided for @adminAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get adminAll;

  /// No description provided for @adminAnswerAr.
  ///
  /// In ar, this message translates to:
  /// **'الإجابة (عربي)'**
  String get adminAnswerAr;

  /// No description provided for @adminAnswerEn.
  ///
  /// In ar, this message translates to:
  /// **'الإجابة (إنجليزي)'**
  String get adminAnswerEn;

  /// No description provided for @adminBanApprove.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الحظر'**
  String get adminBanApprove;

  /// No description provided for @adminBanReject.
  ///
  /// In ar, this message translates to:
  /// **'رفض الطلب'**
  String get adminBanReject;

  /// No description provided for @adminBanRequestedBy.
  ///
  /// In ar, this message translates to:
  /// **'طلب الحظر: {name}'**
  String adminBanRequestedBy(String name);

  /// No description provided for @adminBanRequests.
  ///
  /// In ar, this message translates to:
  /// **'طلبات الحظر'**
  String get adminBanRequests;

  /// No description provided for @adminBanUser.
  ///
  /// In ar, this message translates to:
  /// **'حظر'**
  String get adminBanUser;

  /// No description provided for @adminBannedEmails.
  ///
  /// In ar, this message translates to:
  /// **'البريد المحظور'**
  String get adminBannedEmails;

  /// No description provided for @adminBansHint.
  ///
  /// In ar, this message translates to:
  /// **'طلبات الأطباء والصيادلة، والبريد المحظور، وحظر مستخدم'**
  String get adminBansHint;

  /// No description provided for @adminBansTitle.
  ///
  /// In ar, this message translates to:
  /// **'الحظر'**
  String get adminBansTitle;

  /// No description provided for @adminBodyAr.
  ///
  /// In ar, this message translates to:
  /// **'المحتوى (عربي)'**
  String get adminBodyAr;

  /// No description provided for @adminBodyEn.
  ///
  /// In ar, this message translates to:
  /// **'المحتوى (إنجليزي)'**
  String get adminBodyEn;

  /// No description provided for @adminContactHint.
  ///
  /// In ar, this message translates to:
  /// **'الهاتف وواتساب والبريد والعنوان'**
  String get adminContactHint;

  /// No description provided for @adminCoordsHint.
  ///
  /// In ar, this message translates to:
  /// **'انسخ الإحداثيات من خرائط جوجل (اضغط مطولًا على المكان).'**
  String get adminCoordsHint;

  /// No description provided for @adminDelete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get adminDelete;

  /// No description provided for @adminEdit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get adminEdit;

  /// No description provided for @adminEditPage.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الصفحة'**
  String get adminEditPage;

  /// No description provided for @adminFeedbackHint.
  ///
  /// In ar, this message translates to:
  /// **'اقرأ الشكاوى والاقتراحات ورُد عليها'**
  String get adminFeedbackHint;

  /// No description provided for @adminHasCoords.
  ///
  /// In ar, this message translates to:
  /// **'على الخريطة'**
  String get adminHasCoords;

  /// No description provided for @adminHelpHint.
  ///
  /// In ar, this message translates to:
  /// **'إضافة وتعديل وترتيب وإخفاء'**
  String get adminHelpHint;

  /// No description provided for @adminHidden.
  ///
  /// In ar, this message translates to:
  /// **'مخفي'**
  String get adminHidden;

  /// No description provided for @adminLatitude.
  ///
  /// In ar, this message translates to:
  /// **'خط العرض'**
  String get adminLatitude;

  /// No description provided for @adminLocationsHint.
  ///
  /// In ar, this message translates to:
  /// **'إحداثيات ومواعيد عمل الصيدليات والجمعيات'**
  String get adminLocationsHint;

  /// No description provided for @adminLongitude.
  ///
  /// In ar, this message translates to:
  /// **'خط الطول'**
  String get adminLongitude;

  /// No description provided for @adminManageHint.
  ///
  /// In ar, this message translates to:
  /// **'المحتوى، الشكاوى، الحظر، المواقع، بيانات التواصل'**
  String get adminManageHint;

  /// No description provided for @adminManageTitle.
  ///
  /// In ar, this message translates to:
  /// **'إدارة التطبيق'**
  String get adminManageTitle;

  /// No description provided for @adminNoBanned.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد بريد محظور'**
  String get adminNoBanned;

  /// No description provided for @adminNoCoords.
  ///
  /// In ar, this message translates to:
  /// **'بدون إحداثيات'**
  String get adminNoCoords;

  /// No description provided for @adminOpenReference.
  ///
  /// In ar, this message translates to:
  /// **'فتح الطلب/التبرع'**
  String get adminOpenReference;

  /// No description provided for @adminPagesHint.
  ///
  /// In ar, this message translates to:
  /// **'من نحن، عن التطبيق، الخصوصية، الأمان، الشروط'**
  String get adminPagesHint;

  /// No description provided for @adminPagesTitle.
  ///
  /// In ar, this message translates to:
  /// **'صفحات المحتوى'**
  String get adminPagesTitle;

  /// No description provided for @adminPublished.
  ///
  /// In ar, this message translates to:
  /// **'منشور (ظاهر للمستخدمين)'**
  String get adminPublished;

  /// No description provided for @adminQuestionAr.
  ///
  /// In ar, this message translates to:
  /// **'السؤال (عربي)'**
  String get adminQuestionAr;

  /// No description provided for @adminQuestionEn.
  ///
  /// In ar, this message translates to:
  /// **'السؤال (إنجليزي)'**
  String get adminQuestionEn;

  /// No description provided for @adminReviewHint.
  ///
  /// In ar, this message translates to:
  /// **'الحسابات والمنشآت والطلبات المعلقة'**
  String get adminReviewHint;

  /// No description provided for @adminSearchUsers.
  ///
  /// In ar, this message translates to:
  /// **'ابحث بالاسم أو البريد'**
  String get adminSearchUsers;

  /// No description provided for @adminSortOrder.
  ///
  /// In ar, this message translates to:
  /// **'الترتيب'**
  String get adminSortOrder;

  /// No description provided for @adminStatBanRequests.
  ///
  /// In ar, this message translates to:
  /// **'طلبات حظر'**
  String get adminStatBanRequests;

  /// No description provided for @adminStatBanned.
  ///
  /// In ar, this message translates to:
  /// **'محظور'**
  String get adminStatBanned;

  /// No description provided for @adminStatFeedback.
  ///
  /// In ar, this message translates to:
  /// **'رسائل مفتوحة'**
  String get adminStatFeedback;

  /// No description provided for @adminStatusActive.
  ///
  /// In ar, this message translates to:
  /// **'مفعّل'**
  String get adminStatusActive;

  /// No description provided for @adminStatusPending.
  ///
  /// In ar, this message translates to:
  /// **'قيد المراجعة'**
  String get adminStatusPending;

  /// No description provided for @adminStatusRejected.
  ///
  /// In ar, this message translates to:
  /// **'مرفوض'**
  String get adminStatusRejected;

  /// No description provided for @adminStatusSuspended.
  ///
  /// In ar, this message translates to:
  /// **'موقوف'**
  String get adminStatusSuspended;

  /// No description provided for @adminTitleAr.
  ///
  /// In ar, this message translates to:
  /// **'العنوان (عربي)'**
  String get adminTitleAr;

  /// No description provided for @adminTitleEn.
  ///
  /// In ar, this message translates to:
  /// **'العنوان (إنجليزي)'**
  String get adminTitleEn;

  /// No description provided for @adminUnban.
  ///
  /// In ar, this message translates to:
  /// **'رفع الحظر'**
  String get adminUnban;

  /// No description provided for @adminUsers.
  ///
  /// In ar, this message translates to:
  /// **'المستخدمون'**
  String get adminUsers;

  /// No description provided for @authEmailBanned.
  ///
  /// In ar, this message translates to:
  /// **'هذا البريد الإلكتروني محظور من التسجيل في حياة لغيرك.'**
  String get authEmailBanned;

  /// No description provided for @banRequestHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب سبب طلب الحظر بوضوح (مثال: روشتة مزورة)'**
  String get banRequestHint;

  /// No description provided for @banRequestSend.
  ///
  /// In ar, this message translates to:
  /// **'إرسال للمدير'**
  String get banRequestSend;

  /// No description provided for @banRequestSent.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال طلب الحظر للمدير'**
  String get banRequestSent;

  /// No description provided for @banRequestTitle.
  ///
  /// In ar, this message translates to:
  /// **'طلب حظر المستخدم'**
  String get banRequestTitle;

  /// No description provided for @feedbackAdminReply.
  ///
  /// In ar, this message translates to:
  /// **'رد الإدارة'**
  String get feedbackAdminReply;

  /// No description provided for @feedbackComplaint.
  ///
  /// In ar, this message translates to:
  /// **'شكوى'**
  String get feedbackComplaint;

  /// No description provided for @feedbackLoginBody.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الدخول لإرسال شكوى أو اقتراح ومتابعة الرد عليه. ويمكنك التواصل معنا مباشرة من صفحة «تواصل معنا».'**
  String get feedbackLoginBody;

  /// No description provided for @feedbackLoginTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الدخول أولًا'**
  String get feedbackLoginTitle;

  /// No description provided for @feedbackMessage.
  ///
  /// In ar, this message translates to:
  /// **'الرسالة'**
  String get feedbackMessage;

  /// No description provided for @feedbackMessageHint.
  ///
  /// In ar, this message translates to:
  /// **'اكتب التفاصيل (10 أحرف على الأقل)'**
  String get feedbackMessageHint;

  /// No description provided for @feedbackMine.
  ///
  /// In ar, this message translates to:
  /// **'رسائلي'**
  String get feedbackMine;

  /// No description provided for @feedbackNone.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد رسائل'**
  String get feedbackNone;

  /// No description provided for @feedbackSent.
  ///
  /// In ar, this message translates to:
  /// **'تم الإرسال، سنرد عليك قريبًا'**
  String get feedbackSent;

  /// No description provided for @feedbackStatusClosed.
  ///
  /// In ar, this message translates to:
  /// **'تم الحل'**
  String get feedbackStatusClosed;

  /// No description provided for @feedbackStatusInProgress.
  ///
  /// In ar, this message translates to:
  /// **'قيد المتابعة'**
  String get feedbackStatusInProgress;

  /// No description provided for @feedbackStatusOpen.
  ///
  /// In ar, this message translates to:
  /// **'جديدة'**
  String get feedbackStatusOpen;

  /// No description provided for @feedbackSuggestion.
  ///
  /// In ar, this message translates to:
  /// **'اقتراح'**
  String get feedbackSuggestion;

  /// No description provided for @feedbackTitle.
  ///
  /// In ar, this message translates to:
  /// **'الشكاوى والاقتراحات'**
  String get feedbackTitle;

  /// No description provided for @infoAboutUs.
  ///
  /// In ar, this message translates to:
  /// **'من نحن'**
  String get infoAboutUs;

  /// No description provided for @infoAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get infoAddress;

  /// No description provided for @infoAllGovernorates.
  ///
  /// In ar, this message translates to:
  /// **'كل المحافظات'**
  String get infoAllGovernorates;

  /// No description provided for @infoCall.
  ///
  /// In ar, this message translates to:
  /// **'اتصال'**
  String get infoCall;

  /// No description provided for @infoCharity.
  ///
  /// In ar, this message translates to:
  /// **'جمعية'**
  String get infoCharity;

  /// No description provided for @infoContact.
  ///
  /// In ar, this message translates to:
  /// **'تواصل معنا'**
  String get infoContact;

  /// No description provided for @infoContactEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لم تُضف بيانات التواصل بعد. يمكنك إرسال رسالة من «الشكاوى والاقتراحات».'**
  String get infoContactEmpty;

  /// No description provided for @infoContactIntro.
  ///
  /// In ar, this message translates to:
  /// **'يسعدنا تواصلك معنا لأي سؤال أو مشكلة.'**
  String get infoContactIntro;

  /// No description provided for @infoFaq.
  ///
  /// In ar, this message translates to:
  /// **'الأسئلة الشائعة'**
  String get infoFaq;

  /// No description provided for @infoGuide.
  ///
  /// In ar, this message translates to:
  /// **'دليل التطبيق'**
  String get infoGuide;

  /// No description provided for @infoGuideIntro.
  ///
  /// In ar, this message translates to:
  /// **'خطوات بسيطة لاستخدام حياة لغيرك.'**
  String get infoGuideIntro;

  /// No description provided for @infoHubTitle.
  ///
  /// In ar, this message translates to:
  /// **'عن حياة لغيرك والمساعدة'**
  String get infoHubTitle;

  /// No description provided for @infoLocations.
  ///
  /// In ar, this message translates to:
  /// **'المواقع الجغرافية'**
  String get infoLocations;

  /// No description provided for @infoNoLocations.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مواقع'**
  String get infoNoLocations;

  /// No description provided for @infoNoLocationsBody.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد صيدليات أو جمعيات معتمدة في هذه المحافظة بعد.'**
  String get infoNoLocationsBody;

  /// No description provided for @infoNothingYet.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد محتوى بعد'**
  String get infoNothingYet;

  /// No description provided for @infoOpenMap.
  ///
  /// In ar, this message translates to:
  /// **'الخريطة'**
  String get infoOpenMap;

  /// No description provided for @infoPharmacy.
  ///
  /// In ar, this message translates to:
  /// **'صيدلية'**
  String get infoPharmacy;

  /// No description provided for @infoPrivacySecurity.
  ///
  /// In ar, this message translates to:
  /// **'الخصوصية والأمان'**
  String get infoPrivacySecurity;

  /// No description provided for @infoSecurity.
  ///
  /// In ar, this message translates to:
  /// **'الأمان'**
  String get infoSecurity;

  /// No description provided for @infoSecurityBody.
  ///
  /// In ar, this message translates to:
  /// **'بياناتك مشفّرة أثناء النقل، وكل مستخدم يرى بياناته فقط، والملفات الطبية محفوظة بشكل خاص.'**
  String get infoSecurityBody;

  /// No description provided for @infoStillNeedHelp.
  ///
  /// In ar, this message translates to:
  /// **'لم تجد إجابتك؟ تواصل معنا'**
  String get infoStillNeedHelp;

  /// No description provided for @infoUpdatedAt.
  ///
  /// In ar, this message translates to:
  /// **'آخر تحديث: {date}'**
  String infoUpdatedAt(String date);

  /// No description provided for @infoWebsite.
  ///
  /// In ar, this message translates to:
  /// **'الموقع الإلكتروني'**
  String get infoWebsite;

  /// No description provided for @infoWhatsapp.
  ///
  /// In ar, this message translates to:
  /// **'واتساب'**
  String get infoWhatsapp;

  /// No description provided for @infoWorkingHours.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد العمل'**
  String get infoWorkingHours;

  /// No description provided for @profileChoosePhoto.
  ///
  /// In ar, this message translates to:
  /// **'اختيار صورة'**
  String get profileChoosePhoto;

  /// No description provided for @profilePhotoSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ الصورة'**
  String get profilePhotoSaved;

  /// No description provided for @profileRemovePhoto.
  ///
  /// In ar, this message translates to:
  /// **'حذف الصورة'**
  String get profileRemovePhoto;

  /// No description provided for @profileTakePhoto.
  ///
  /// In ar, this message translates to:
  /// **'التقاط صورة'**
  String get profileTakePhoto;

  /// No description provided for @settingsNotificationSound.
  ///
  /// In ar, this message translates to:
  /// **'صوت الإشعارات'**
  String get settingsNotificationSound;

  /// No description provided for @settingsNotificationSoundHint.
  ///
  /// In ar, this message translates to:
  /// **'تشغيل صوت عند وصول إشعار جديد'**
  String get settingsNotificationSoundHint;

  /// No description provided for @infoCannotOpen.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر فتح الرابط على هذا الجهاز'**
  String get infoCannotOpen;

  /// No description provided for @engagementSection.
  ///
  /// In ar, this message translates to:
  /// **'التبرع والأثر'**
  String get engagementSection;

  /// No description provided for @commonEdit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get commonEdit;

  /// No description provided for @settingsTextSize.
  ///
  /// In ar, this message translates to:
  /// **'حجم الخط'**
  String get settingsTextSize;

  /// No description provided for @textSizeNormal.
  ///
  /// In ar, this message translates to:
  /// **'عادي'**
  String get textSizeNormal;

  /// No description provided for @textSizeLarge.
  ///
  /// In ar, this message translates to:
  /// **'كبير'**
  String get textSizeLarge;

  /// No description provided for @textSizeLargest.
  ///
  /// In ar, this message translates to:
  /// **'كبير جدًا'**
  String get textSizeLargest;

  /// No description provided for @textSizeHint.
  ///
  /// In ar, this message translates to:
  /// **'يكبّر الكتابة في كل التطبيق لسهولة القراءة.'**
  String get textSizeHint;

  /// No description provided for @maintenanceTitle.
  ///
  /// In ar, this message translates to:
  /// **'التطبيق تحت الصيانة'**
  String get maintenanceTitle;

  /// No description provided for @maintenanceBody.
  ///
  /// In ar, this message translates to:
  /// **'بنحسّن التطبيق دلوقتي وهنرجع قريب. شكرًا لصبرك.'**
  String get maintenanceBody;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In ar, this message translates to:
  /// **'لازم تحدّث التطبيق'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredBody.
  ///
  /// In ar, this message translates to:
  /// **'النسخة دي قديمة ومش مدعومة. حدّث التطبيق عشان تكمل.'**
  String get updateRequiredBody;

  /// No description provided for @updateNow.
  ///
  /// In ar, this message translates to:
  /// **'حدّث الآن'**
  String get updateNow;

  /// No description provided for @updateAvailable.
  ///
  /// In ar, this message translates to:
  /// **'فيه نسخة جديدة من التطبيق. اضغط للتحديث.'**
  String get updateAvailable;

  /// No description provided for @featurePausedTitle.
  ///
  /// In ar, this message translates to:
  /// **'متوقف مؤقتًا'**
  String get featurePausedTitle;

  /// No description provided for @featurePausedDonations.
  ///
  /// In ar, this message translates to:
  /// **'استقبال التبرعات متوقف مؤقتًا. جرّب تاني بعد شوية.'**
  String get featurePausedDonations;

  /// No description provided for @featurePausedRequests.
  ///
  /// In ar, this message translates to:
  /// **'استقبال طلبات الأدوية متوقف مؤقتًا. جرّب تاني بعد شوية.'**
  String get featurePausedRequests;

  /// No description provided for @featurePausedRegistration.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حسابات جديدة متوقف مؤقتًا.'**
  String get featurePausedRegistration;

  /// No description provided for @impactTitle.
  ///
  /// In ar, this message translates to:
  /// **'أثرك'**
  String get impactTitle;

  /// No description provided for @impactHeroPatients.
  ///
  /// In ar, this message translates to:
  /// **'تبرعاتك وصلت لـ {count} مريض 💚'**
  String impactHeroPatients(int count);

  /// No description provided for @impactHeroBoxes.
  ///
  /// In ar, this message translates to:
  /// **'اتقبل منك {count} علبة دوا 💚'**
  String impactHeroBoxes(int count);

  /// No description provided for @impactHeroEmpty.
  ///
  /// In ar, this message translates to:
  /// **'أول علبة تتبرع بيها ممكن تفرق مع حد'**
  String get impactHeroEmpty;

  /// No description provided for @impactHeroSub.
  ///
  /// In ar, this message translates to:
  /// **'كل علبة سليمة بتوصل لمريض محتاجها بدل ما تترمي.'**
  String get impactHeroSub;

  /// No description provided for @impactBoxes.
  ///
  /// In ar, this message translates to:
  /// **'علب اتقبلت'**
  String get impactBoxes;

  /// No description provided for @impactPatients.
  ///
  /// In ar, this message translates to:
  /// **'مرضى استفادوا'**
  String get impactPatients;

  /// No description provided for @impactValue.
  ///
  /// In ar, this message translates to:
  /// **'قيمة تقريبية وفّرتها'**
  String get impactValue;

  /// No description provided for @impactValueEgp.
  ///
  /// In ar, this message translates to:
  /// **'{amount} ج.م'**
  String impactValueEgp(String amount);

  /// No description provided for @impactValueNote.
  ///
  /// In ar, this message translates to:
  /// **'القيمة تقديرية: متوسط {amount} ج.م للعلبة.'**
  String impactValueNote(String amount);

  /// No description provided for @impactDonations.
  ///
  /// In ar, this message translates to:
  /// **'تبرعات سجّلتها'**
  String get impactDonations;

  /// No description provided for @impactBadges.
  ///
  /// In ar, this message translates to:
  /// **'شاراتك'**
  String get impactBadges;

  /// No description provided for @impactDonateAgain.
  ///
  /// In ar, this message translates to:
  /// **'اتبرع تاني'**
  String get impactDonateAgain;

  /// No description provided for @badgeFirstBox.
  ///
  /// In ar, this message translates to:
  /// **'أول خطوة'**
  String get badgeFirstBox;

  /// No description provided for @badgeFirstBoxBody.
  ///
  /// In ar, this message translates to:
  /// **'أول علبة اتقبلت منك.'**
  String get badgeFirstBoxBody;

  /// No description provided for @badgeFiveBoxes.
  ///
  /// In ar, this message translates to:
  /// **'متبرع منتظم'**
  String get badgeFiveBoxes;

  /// No description provided for @badgeTwentyBoxes.
  ///
  /// In ar, this message translates to:
  /// **'إيد الخير'**
  String get badgeTwentyBoxes;

  /// No description provided for @badgeFiftyBoxes.
  ///
  /// In ar, this message translates to:
  /// **'بطل التبرع'**
  String get badgeFiftyBoxes;

  /// No description provided for @badgeBoxesBody.
  ///
  /// In ar, this message translates to:
  /// **'{count} علبة اتقبلت منك.'**
  String badgeBoxesBody(int count);

  /// No description provided for @badgeFirstPatient.
  ///
  /// In ar, this message translates to:
  /// **'وصلت لمريض'**
  String get badgeFirstPatient;

  /// No description provided for @badgeFirstPatientBody.
  ///
  /// In ar, this message translates to:
  /// **'أول مريض استلم دوا اتبرعت بيه.'**
  String get badgeFirstPatientBody;

  /// No description provided for @badgeTenPatients.
  ///
  /// In ar, this message translates to:
  /// **'سند لعشرة'**
  String get badgeTenPatients;

  /// No description provided for @badgePatientsBody.
  ///
  /// In ar, this message translates to:
  /// **'{count} مرضى استلموا أدوية منك.'**
  String badgePatientsBody(int count);

  /// No description provided for @badgeCampaigner.
  ///
  /// In ar, this message translates to:
  /// **'مشارك في حملة'**
  String get badgeCampaigner;

  /// No description provided for @badgeCampaignerBody.
  ///
  /// In ar, this message translates to:
  /// **'تبرعت ضمن حملة تبرع.'**
  String get badgeCampaignerBody;

  /// No description provided for @badgeAmbassador.
  ///
  /// In ar, this message translates to:
  /// **'سفير حياة لغيرك'**
  String get badgeAmbassador;

  /// No description provided for @badgeAmbassadorBody.
  ///
  /// In ar, this message translates to:
  /// **'{count} أصحاب انضموا بدعوتك.'**
  String badgeAmbassadorBody(int count);

  /// No description provided for @inviteTitle.
  ///
  /// In ar, this message translates to:
  /// **'ادعُ أصحابك'**
  String get inviteTitle;

  /// No description provided for @inviteHeadline.
  ///
  /// In ar, this message translates to:
  /// **'الخير بيكبر لما نتشارك'**
  String get inviteHeadline;

  /// No description provided for @inviteBody.
  ///
  /// In ar, this message translates to:
  /// **'ابعت التطبيق لأصحابك وأهلك. كل حد ينضم ممكن يتبرع بعلبة توصل لمريض محتاج.'**
  String get inviteBody;

  /// No description provided for @inviteYourCode.
  ///
  /// In ar, this message translates to:
  /// **'كود الدعوة بتاعك'**
  String get inviteYourCode;

  /// No description provided for @inviteCopy.
  ///
  /// In ar, this message translates to:
  /// **'انسخ الرسالة'**
  String get inviteCopy;

  /// No description provided for @inviteCopied.
  ///
  /// In ar, this message translates to:
  /// **'اتنسخت'**
  String get inviteCopied;

  /// No description provided for @inviteShare.
  ///
  /// In ar, this message translates to:
  /// **'شارك التطبيق'**
  String get inviteShare;

  /// No description provided for @inviteDefaultMessage.
  ///
  /// In ar, this message translates to:
  /// **'عندك أدوية زيادة في البيت؟ اتبرع بيها على تطبيق {app} وتوصل لمريض محتاجها، أو اطلب دوا محتاجه.'**
  String inviteDefaultMessage(String app);

  /// No description provided for @inviteCodeLine.
  ///
  /// In ar, this message translates to:
  /// **'كود الدعوة: {code}'**
  String inviteCodeLine(String code);

  /// No description provided for @inviteCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} أصحاب انضموا بدعوتك. شكرًا!'**
  String inviteCount(int count);

  /// No description provided for @inviteHaveCode.
  ///
  /// In ar, this message translates to:
  /// **'معاك كود دعوة؟'**
  String get inviteHaveCode;

  /// No description provided for @inviteEnterCode.
  ///
  /// In ar, this message translates to:
  /// **'اكتب الكود (8 حروف)'**
  String get inviteEnterCode;

  /// No description provided for @inviteRedeem.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الكود'**
  String get inviteRedeem;

  /// No description provided for @inviteRedeemed.
  ///
  /// In ar, this message translates to:
  /// **'تم! صاحبك هيعرف إنك انضميت.'**
  String get inviteRedeemed;

  /// No description provided for @inviteCodeInvalid.
  ///
  /// In ar, this message translates to:
  /// **'الكود لازم يكون 8 حروف وأرقام.'**
  String get inviteCodeInvalid;

  /// No description provided for @waitlistTitle.
  ///
  /// In ar, this message translates to:
  /// **'قائمة انتظار دوا'**
  String get waitlistTitle;

  /// No description provided for @waitlistAdd.
  ///
  /// In ar, this message translates to:
  /// **'ضيف دوا'**
  String get waitlistAdd;

  /// No description provided for @waitlistEmpty.
  ///
  /// In ar, this message translates to:
  /// **'مش مستني أي دوا'**
  String get waitlistEmpty;

  /// No description provided for @waitlistEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'لو الدوا اللي محتاجه مش موجود، سجّله هنا ويجيلك إشعار أول ما حد يتبرع بيه.'**
  String get waitlistEmptyBody;

  /// No description provided for @waitlistExplain.
  ///
  /// In ar, this message translates to:
  /// **'أول ما الدوا يتوفر في صيدلية في محافظتك هيجيلك إشعار على طول.'**
  String get waitlistExplain;

  /// No description provided for @waitlistJoinTitle.
  ///
  /// In ar, this message translates to:
  /// **'بلّغني لما الدوا يتوفر'**
  String get waitlistJoinTitle;

  /// No description provided for @waitlistJoinBody.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اسم الدوا أو المادة الفعالة، واختار المحافظة.'**
  String get waitlistJoinBody;

  /// No description provided for @waitlistNotifyMe.
  ///
  /// In ar, this message translates to:
  /// **'بلّغني'**
  String get waitlistNotifyMe;

  /// No description provided for @waitlistNotifyMeFor.
  ///
  /// In ar, this message translates to:
  /// **'بلّغني لما «{name}» يتوفر'**
  String waitlistNotifyMeFor(String name);

  /// No description provided for @waitlistAddedTitle.
  ///
  /// In ar, this message translates to:
  /// **'تمام، هنبلّغك'**
  String get waitlistAddedTitle;

  /// No description provided for @waitlistAddedBody.
  ///
  /// In ar, this message translates to:
  /// **'أول ما حد يتبرع بالدوا ده ويتراجع في صيدلية، هيجيلك إشعار.'**
  String get waitlistAddedBody;

  /// No description provided for @waitlistRemove.
  ///
  /// In ar, this message translates to:
  /// **'شيل من القائمة'**
  String get waitlistRemove;

  /// No description provided for @waitlistRemoveConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تشيل الدوا ده من قائمة الانتظار؟'**
  String get waitlistRemoveConfirm;

  /// No description provided for @waitlistLastAlert.
  ///
  /// In ar, this message translates to:
  /// **'آخر تنبيه: {date}'**
  String waitlistLastAlert(String date);

  /// No description provided for @remindersTitle.
  ///
  /// In ar, this message translates to:
  /// **'تذكير بتاريخ الصلاحية'**
  String get remindersTitle;

  /// No description provided for @remindersAdd.
  ///
  /// In ar, this message translates to:
  /// **'ضيف دوا عندك'**
  String get remindersAdd;

  /// No description provided for @remindersEdit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل التذكير'**
  String get remindersEdit;

  /// No description provided for @remindersEmpty.
  ///
  /// In ar, this message translates to:
  /// **'مفيش أدوية متسجلة'**
  String get remindersEmpty;

  /// No description provided for @remindersEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الأدوية الزيادة اللي في بيتك، وهنفكّرك قبل صلاحيتها ما تقرب عشان تتبرع بيها في الوقت المناسب.'**
  String get remindersEmptyBody;

  /// No description provided for @remindersExplain.
  ///
  /// In ar, this message translates to:
  /// **'الصيدلية بتقبل الدوا لو فاضل على صلاحيته شهرين أو أكتر، فبنفكّرك قبلها.'**
  String get remindersExplain;

  /// No description provided for @remindersDonateNow.
  ///
  /// In ar, this message translates to:
  /// **'اتبرع دلوقتي'**
  String get remindersDonateNow;

  /// No description provided for @remindersDonateBtn.
  ///
  /// In ar, this message translates to:
  /// **'اتبرع بيه'**
  String get remindersDonateBtn;

  /// No description provided for @remindersMonthsLeft.
  ///
  /// In ar, this message translates to:
  /// **'فاضل {count} شهر'**
  String remindersMonthsLeft(int count);

  /// No description provided for @remindersExpired.
  ///
  /// In ar, this message translates to:
  /// **'انتهت صلاحيته'**
  String get remindersExpired;

  /// No description provided for @remindersTooLate.
  ///
  /// In ar, this message translates to:
  /// **'صلاحيته قربت'**
  String get remindersTooLate;

  /// No description provided for @remindersRemindBefore.
  ///
  /// In ar, this message translates to:
  /// **'فكّرني قبلها بـ'**
  String get remindersRemindBefore;

  /// No description provided for @remindersMonths.
  ///
  /// In ar, this message translates to:
  /// **'{count} شهور'**
  String remindersMonths(int count);

  /// No description provided for @remindersSheetHint.
  ///
  /// In ar, this message translates to:
  /// **'هيجيلك إشعار قبل انتهاء الصلاحية بالمدة اللي اخترتها.'**
  String get remindersSheetHint;

  /// No description provided for @remindersDelete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get remindersDelete;

  /// No description provided for @remindersDeleteConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تحذف التذكير ده؟'**
  String get remindersDeleteConfirm;

  /// No description provided for @donationGuideTitle.
  ///
  /// In ar, this message translates to:
  /// **'إزاي أعرف الدوا صالح للتبرع؟'**
  String get donationGuideTitle;

  /// No description provided for @donationGuideTeaser.
  ///
  /// In ar, this message translates to:
  /// **'بصّ على الصور قبل ما تتبرع عشان تبرعك ميترفضش.'**
  String get donationGuideTeaser;

  /// No description provided for @guideIntro.
  ///
  /// In ar, this message translates to:
  /// **'الصيدلي بيفحص كل علبة قبل ما يقبلها. لو الدوا مطابق للنقط دي، تبرعك غالبًا هيتقبل.'**
  String get guideIntro;

  /// No description provided for @guideAcceptTitle.
  ///
  /// In ar, this message translates to:
  /// **'بيتقبل ✓'**
  String get guideAcceptTitle;

  /// No description provided for @guideRefuseTitle.
  ///
  /// In ar, this message translates to:
  /// **'مبيتقبلش ✗'**
  String get guideRefuseTitle;

  /// No description provided for @guideSealedTitle.
  ///
  /// In ar, this message translates to:
  /// **'العلبة مقفولة وسليمة'**
  String get guideSealedTitle;

  /// No description provided for @guideSealedBody.
  ///
  /// In ar, this message translates to:
  /// **'العلبة أو الشريط مقفول زي ما اشتريته، ومفيش كسر أو بلل.'**
  String get guideSealedBody;

  /// No description provided for @guideExpiryTitle.
  ///
  /// In ar, this message translates to:
  /// **'فاضل شهرين أو أكتر'**
  String get guideExpiryTitle;

  /// No description provided for @guideExpiryBody.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الصلاحية مكتوب وواضح على العلبة، وفاضل عليه شهرين أو أكتر.'**
  String get guideExpiryBody;

  /// No description provided for @guideLeafletTitle.
  ///
  /// In ar, this message translates to:
  /// **'الاسم والنشرة واضحين'**
  String get guideLeafletTitle;

  /// No description provided for @guideLeafletBody.
  ///
  /// In ar, this message translates to:
  /// **'اسم الدوا والتركيز ورقم التشغيلة مقروءين، والنشرة جوه العلبة لو موجودة.'**
  String get guideLeafletBody;

  /// No description provided for @guideStorageTitle.
  ///
  /// In ar, this message translates to:
  /// **'متخزّن صح'**
  String get guideStorageTitle;

  /// No description provided for @guideStorageBody.
  ///
  /// In ar, this message translates to:
  /// **'كان في مكان ناشف وبعيد عن الشمس والحرارة.'**
  String get guideStorageBody;

  /// No description provided for @guideFridgeTitle.
  ///
  /// In ar, this message translates to:
  /// **'أدوية الثلاجة'**
  String get guideFridgeTitle;

  /// No description provided for @guideFridgeBody.
  ///
  /// In ar, this message translates to:
  /// **'الإنسولين والحقن والأدوية اللي لازم تتحفظ في التلاجة مش بتتقبل.'**
  String get guideFridgeBody;

  /// No description provided for @guideShortExpiryTitle.
  ///
  /// In ar, this message translates to:
  /// **'صلاحية قريبة'**
  String get guideShortExpiryTitle;

  /// No description provided for @guideShortExpiryBody.
  ///
  /// In ar, this message translates to:
  /// **'لو فاضل على الصلاحية أقل من شهرين، مش هيلحق يوصل لمريض.'**
  String get guideShortExpiryBody;

  /// No description provided for @guideOpenedTitle.
  ///
  /// In ar, this message translates to:
  /// **'علبة مفتوحة أو شراب مفتوح'**
  String get guideOpenedTitle;

  /// No description provided for @guideOpenedBody.
  ///
  /// In ar, this message translates to:
  /// **'أي زجاجة أو أنبوبة أو نقط اتفتحت قبل كده مبتتقبلش.'**
  String get guideOpenedBody;

  /// No description provided for @guideCutTitle.
  ///
  /// In ar, this message translates to:
  /// **'شرايط متقطعة'**
  String get guideCutTitle;

  /// No description provided for @guideCutBody.
  ///
  /// In ar, this message translates to:
  /// **'الشريط المقصوص اللي ملوش اسم أو صلاحية مكتوبة مبيتقبلش.'**
  String get guideCutBody;

  /// No description provided for @guideControlledTitle.
  ///
  /// In ar, this message translates to:
  /// **'أدوية مراقبة'**
  String get guideControlledTitle;

  /// No description provided for @guideControlledBody.
  ///
  /// In ar, this message translates to:
  /// **'أدوية الجدول والمخدرات والمهدئات المراقبة مبتتقبلش.'**
  String get guideControlledBody;

  /// No description provided for @guideFinalNote.
  ///
  /// In ar, this message translates to:
  /// **'القرار النهائي للصيدلي بعد الفحص، وده لحماية المريض.'**
  String get guideFinalNote;

  /// No description provided for @guideReadyToDonate.
  ///
  /// In ar, this message translates to:
  /// **'دوايا مطابق، هتبرع'**
  String get guideReadyToDonate;

  /// No description provided for @handoverReceiptTitle.
  ///
  /// In ar, this message translates to:
  /// **'إيصال الاستلام'**
  String get handoverReceiptTitle;

  /// No description provided for @handoverReceiptBody.
  ///
  /// In ar, this message translates to:
  /// **'وريّ الكود ده للصيدلي وقت الاستلام. أول ما يمسحه الطلب بيتقفل ويتوثّق إنك استلمت الدوا.'**
  String get handoverReceiptBody;

  /// No description provided for @handoverManualCode.
  ///
  /// In ar, this message translates to:
  /// **'كود الاستلام'**
  String get handoverManualCode;

  /// No description provided for @handoverKeepPrivate.
  ///
  /// In ar, this message translates to:
  /// **'متبعتش الكود لحد غير الصيدلي وقت ما تستلم بنفسك.'**
  String get handoverKeepPrivate;

  /// No description provided for @handoverDoneTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم الاستلام'**
  String get handoverDoneTitle;

  /// No description provided for @handoverDoneBody.
  ///
  /// In ar, this message translates to:
  /// **'اتسلّم الدوا واتأكد بمسح الإيصال في {date}.'**
  String handoverDoneBody(String date);

  /// No description provided for @handoverScanTitle.
  ///
  /// In ar, this message translates to:
  /// **'مسح إيصال التسليم'**
  String get handoverScanTitle;

  /// No description provided for @handoverScanSub.
  ///
  /// In ar, this message translates to:
  /// **'سلّم الدوا للمستفيد'**
  String get handoverScanSub;

  /// No description provided for @handoverScanHint.
  ///
  /// In ar, this message translates to:
  /// **'وجّه الكاميرا على كود QR اللي في موبايل المستفيد.'**
  String get handoverScanHint;

  /// No description provided for @handoverTypeHint.
  ///
  /// In ar, this message translates to:
  /// **'لو الكاميرا مش شغالة، اكتب كود الاستلام اللي ظاهر تحت الـ QR.'**
  String get handoverTypeHint;

  /// No description provided for @handoverTypeCode.
  ///
  /// In ar, this message translates to:
  /// **'اكتب الكود'**
  String get handoverTypeCode;

  /// No description provided for @handoverUseCamera.
  ///
  /// In ar, this message translates to:
  /// **'استخدم الكاميرا'**
  String get handoverUseCamera;

  /// No description provided for @handoverTorch.
  ///
  /// In ar, this message translates to:
  /// **'الكشاف'**
  String get handoverTorch;

  /// No description provided for @handoverConfirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد التسليم'**
  String get handoverConfirm;

  /// No description provided for @handoverCameraError.
  ///
  /// In ar, this message translates to:
  /// **'مش قادرين نفتح الكاميرا. اسمح بالوصول للكاميرا أو اكتب الكود يدويًا.'**
  String get handoverCameraError;

  /// No description provided for @handoverSuccessTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم التسليم ✓'**
  String get handoverSuccessTitle;

  /// No description provided for @handoverSuccessBody.
  ///
  /// In ar, this message translates to:
  /// **'اتسجّل تسليم {medicine} (الكمية {quantity}) واتقفل الطلب.'**
  String handoverSuccessBody(String medicine, int quantity);

  /// No description provided for @campaignsTitle.
  ///
  /// In ar, this message translates to:
  /// **'حملات التبرع'**
  String get campaignsTitle;

  /// No description provided for @campaignsTeaser.
  ///
  /// In ar, this message translates to:
  /// **'شارك في حملة ليها هدف، زي أدوية الضغط لشهر رمضان.'**
  String get campaignsTeaser;

  /// No description provided for @campaignsStaffSub.
  ///
  /// In ar, this message translates to:
  /// **'اعمل حملة لجمعيتك'**
  String get campaignsStaffSub;

  /// No description provided for @campaignsEmpty.
  ///
  /// In ar, this message translates to:
  /// **'مفيش حملات دلوقتي'**
  String get campaignsEmpty;

  /// No description provided for @campaignsEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'لما تبدأ حملة تبرع جديدة هتظهر هنا.'**
  String get campaignsEmptyBody;

  /// No description provided for @campaignNew.
  ///
  /// In ar, this message translates to:
  /// **'حملة جديدة'**
  String get campaignNew;

  /// No description provided for @campaignPending.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الموافقة'**
  String get campaignPending;

  /// No description provided for @campaignActive.
  ///
  /// In ar, this message translates to:
  /// **'شغالة'**
  String get campaignActive;

  /// No description provided for @campaignEnded.
  ///
  /// In ar, this message translates to:
  /// **'انتهت'**
  String get campaignEnded;

  /// No description provided for @campaignRejected.
  ///
  /// In ar, this message translates to:
  /// **'مرفوضة'**
  String get campaignRejected;

  /// No description provided for @campaignProgress.
  ///
  /// In ar, this message translates to:
  /// **'{done} من {target} علبة'**
  String campaignProgress(String done, String target);

  /// No description provided for @campaignPledged.
  ///
  /// In ar, this message translates to:
  /// **'{count} علبة في الطريق'**
  String campaignPledged(int count);

  /// No description provided for @campaignDonors.
  ///
  /// In ar, this message translates to:
  /// **'{count} متبرع'**
  String campaignDonors(int count);

  /// No description provided for @campaignDaysLeft.
  ///
  /// In ar, this message translates to:
  /// **'فاضل {days} يوم'**
  String campaignDaysLeft(int days);

  /// No description provided for @campaignDonate.
  ///
  /// In ar, this message translates to:
  /// **'اتبرع للحملة'**
  String get campaignDonate;

  /// No description provided for @campaignApprove.
  ///
  /// In ar, this message translates to:
  /// **'موافقة ونشر'**
  String get campaignApprove;

  /// No description provided for @campaignReject.
  ///
  /// In ar, this message translates to:
  /// **'رفض'**
  String get campaignReject;

  /// No description provided for @campaignRejectReason.
  ///
  /// In ar, this message translates to:
  /// **'سبب الرفض'**
  String get campaignRejectReason;

  /// No description provided for @campaignEnd.
  ///
  /// In ar, this message translates to:
  /// **'إنهاء الحملة'**
  String get campaignEnd;

  /// No description provided for @campaignTitleField.
  ///
  /// In ar, this message translates to:
  /// **'اسم الحملة'**
  String get campaignTitleField;

  /// No description provided for @campaignTitleHint.
  ///
  /// In ar, this message translates to:
  /// **'مثلًا: أدوية الضغط لشهر رمضان'**
  String get campaignTitleHint;

  /// No description provided for @campaignDescription.
  ///
  /// In ar, this message translates to:
  /// **'وصف الحملة'**
  String get campaignDescription;

  /// No description provided for @campaignKeywords.
  ///
  /// In ar, this message translates to:
  /// **'الأدوية المطلوبة'**
  String get campaignKeywords;

  /// No description provided for @campaignKeywordsHint.
  ///
  /// In ar, this message translates to:
  /// **'افصل بينها بفاصلة، مثلًا: كونكور، أملوديبين'**
  String get campaignKeywordsHint;

  /// No description provided for @campaignTarget.
  ///
  /// In ar, this message translates to:
  /// **'الهدف (عدد العلب)'**
  String get campaignTarget;

  /// No description provided for @campaignTargetInvalid.
  ///
  /// In ar, this message translates to:
  /// **'اكتب رقم من 1 لـ 100000'**
  String get campaignTargetInvalid;

  /// No description provided for @campaignStarts.
  ///
  /// In ar, this message translates to:
  /// **'من'**
  String get campaignStarts;

  /// No description provided for @campaignEnds.
  ///
  /// In ar, this message translates to:
  /// **'لحد'**
  String get campaignEnds;

  /// No description provided for @campaignReviewNote.
  ///
  /// In ar, this message translates to:
  /// **'الحملة هتظهر للناس بعد موافقة الإدارة.'**
  String get campaignReviewNote;

  /// No description provided for @campaignSubmittedTitle.
  ///
  /// In ar, this message translates to:
  /// **'اتبعتت للمراجعة'**
  String get campaignSubmittedTitle;

  /// No description provided for @campaignSubmittedBody.
  ///
  /// In ar, this message translates to:
  /// **'هنبلّغك أول ما الإدارة توافق على الحملة.'**
  String get campaignSubmittedBody;

  /// No description provided for @campaignJoinLabel.
  ///
  /// In ar, this message translates to:
  /// **'احسب تبرعك ضمن حملة'**
  String get campaignJoinLabel;

  /// No description provided for @campaignNone.
  ///
  /// In ar, this message translates to:
  /// **'من غير حملة'**
  String get campaignNone;

  /// No description provided for @expiringTitle.
  ///
  /// In ar, this message translates to:
  /// **'أدوية قرّبت صلاحيتها'**
  String get expiringTitle;

  /// No description provided for @expiringSub.
  ///
  /// In ar, this message translates to:
  /// **'وزّعها الأول'**
  String get expiringSub;

  /// No description provided for @expiringWithin.
  ///
  /// In ar, this message translates to:
  /// **'خلال {months} شهر'**
  String expiringWithin(int months);

  /// No description provided for @expiringEmpty.
  ///
  /// In ar, this message translates to:
  /// **'مفيش أدوية قرّبت تخلص'**
  String get expiringEmpty;

  /// No description provided for @expiringEmptyBody.
  ///
  /// In ar, this message translates to:
  /// **'كل الأدوية اللي في المخزن صلاحيتها لسه بعيدة.'**
  String get expiringEmptyBody;

  /// No description provided for @expiringExplain.
  ///
  /// In ar, this message translates to:
  /// **'{items} صنف ({boxes} علبة) في المخزن ومتسلمتش، وزّعهم بسرعة.'**
  String expiringExplain(int items, int boxes);

  /// No description provided for @expiringOpenRequests.
  ///
  /// In ar, this message translates to:
  /// **'{count} طلب مفتوح ممكن يستفيد منه'**
  String expiringOpenRequests(int count);

  /// No description provided for @expiringThisMonth.
  ///
  /// In ar, this message translates to:
  /// **'الشهر ده'**
  String get expiringThisMonth;

  /// No description provided for @mapNearMe.
  ///
  /// In ar, this message translates to:
  /// **'الأقرب ليّ'**
  String get mapNearMe;

  /// No description provided for @mapNearestTitle.
  ///
  /// In ar, this message translates to:
  /// **'أقرب صيدلية'**
  String get mapNearestTitle;

  /// No description provided for @mapShowList.
  ///
  /// In ar, this message translates to:
  /// **'عرض كقائمة'**
  String get mapShowList;

  /// No description provided for @mapShowMap.
  ///
  /// In ar, this message translates to:
  /// **'عرض على الخريطة'**
  String get mapShowMap;

  /// No description provided for @mapDirections.
  ///
  /// In ar, this message translates to:
  /// **'الاتجاهات'**
  String get mapDirections;

  /// No description provided for @mapHoursUnknown.
  ///
  /// In ar, this message translates to:
  /// **'مواعيد العمل غير محددة'**
  String get mapHoursUnknown;

  /// No description provided for @mapMeters.
  ///
  /// In ar, this message translates to:
  /// **'{m} م'**
  String mapMeters(int m);

  /// No description provided for @mapKm.
  ///
  /// In ar, this message translates to:
  /// **'{km} كم'**
  String mapKm(String km);

  /// No description provided for @mapLocationOff.
  ///
  /// In ar, this message translates to:
  /// **'شغّل خدمة الموقع (GPS) الأول.'**
  String get mapLocationOff;

  /// No description provided for @mapLocationDenied.
  ///
  /// In ar, this message translates to:
  /// **'محتاجين إذن الموقع عشان نرتب الأماكن حسب الأقرب.'**
  String get mapLocationDenied;

  /// No description provided for @mapLocationError.
  ///
  /// In ar, this message translates to:
  /// **'مقدرناش نحدد موقعك. جرّب تاني.'**
  String get mapLocationError;

  /// No description provided for @mapSomeWithoutPin.
  ///
  /// In ar, this message translates to:
  /// **'{count} مكان من غير موقع على الخريطة — هتلاقيهم في القائمة.'**
  String mapSomeWithoutPin(int count);

  /// No description provided for @phoneLoginButton.
  ///
  /// In ar, this message translates to:
  /// **'الدخول برقم الموبايل'**
  String get phoneLoginButton;

  /// No description provided for @phoneLoginTitle.
  ///
  /// In ar, this message translates to:
  /// **'الدخول برقم الموبايل'**
  String get phoneLoginTitle;

  /// No description provided for @phoneLoginSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'هنبعتلك كود في رسالة SMS. من غير باسورد.'**
  String get phoneLoginSubtitle;

  /// No description provided for @phoneLoginChangeNumber.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الرقم'**
  String get phoneLoginChangeNumber;

  /// No description provided for @phoneLoginNote.
  ///
  /// In ar, this message translates to:
  /// **'لو الرقم جديد هنعمل لك حساب جديد بيه. لو عندك حساب بالبريد ووثّقت الرقم ده عليه، هتدخل على نفس الحساب.'**
  String get phoneLoginNote;

  /// No description provided for @phoneLoginUseEmail.
  ///
  /// In ar, this message translates to:
  /// **'الدخول بالبريد وكلمة المرور'**
  String get phoneLoginUseEmail;

  /// No description provided for @stockTitle.
  ///
  /// In ar, this message translates to:
  /// **'المخزون والمطابقة'**
  String get stockTitle;

  /// No description provided for @stockNote.
  ///
  /// In ar, this message translates to:
  /// **'اقتراحات فقط. أي اختلاف في الاسم أو التركيز أو الشكل الدوائي يحتاج قرارك كصيدلي وسببًا مكتوبًا، ويتسجّل في سجل العمليات.'**
  String get stockNote;

  /// No description provided for @stockViewOnly.
  ///
  /// In ar, this message translates to:
  /// **'للعرض فقط: حجز المخزون يقوم به صيدلي المنشأة.'**
  String get stockViewOnly;

  /// No description provided for @stockReserved.
  ///
  /// In ar, this message translates to:
  /// **'محجوز لهذا الطلب'**
  String get stockReserved;

  /// No description provided for @stockReservedQty.
  ///
  /// In ar, this message translates to:
  /// **'{count} علبة محجوزة'**
  String stockReservedQty(int count);

  /// No description provided for @stockExact.
  ///
  /// In ar, this message translates to:
  /// **'مطابق'**
  String get stockExact;

  /// No description provided for @stockSubstitute.
  ///
  /// In ar, this message translates to:
  /// **'بديل'**
  String get stockSubstitute;

  /// No description provided for @stockFree.
  ///
  /// In ar, this message translates to:
  /// **'المتاح: {count}'**
  String stockFree(int count);

  /// No description provided for @stockExpiry.
  ///
  /// In ar, this message translates to:
  /// **'الصلاحية {date}'**
  String stockExpiry(String date);

  /// No description provided for @stockReserve.
  ///
  /// In ar, this message translates to:
  /// **'حجز'**
  String get stockReserve;

  /// No description provided for @stockReserveQty.
  ///
  /// In ar, this message translates to:
  /// **'الكمية المراد حجزها'**
  String get stockReserveQty;

  /// No description provided for @stockSubstituteReason.
  ///
  /// In ar, this message translates to:
  /// **'سبب اعتماد البديل (يُسجَّل)'**
  String get stockSubstituteReason;

  /// No description provided for @stockSubstituteHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: نفس المادة الفعالة والتركيز، وتمت مراجعة الروشتة'**
  String get stockSubstituteHint;

  /// No description provided for @stockRelease.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الحجز'**
  String get stockRelease;

  /// No description provided for @stockReleaseReason.
  ///
  /// In ar, this message translates to:
  /// **'سبب إلغاء الحجز'**
  String get stockReleaseReason;

  /// No description provided for @stockNone.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد دواء مطابق متاح في مخزون المنشأة الآن'**
  String get stockNone;

  /// No description provided for @stockReservedDone.
  ///
  /// In ar, this message translates to:
  /// **'تم حجز الكمية للطلب'**
  String get stockReservedDone;

  /// No description provided for @stockReleasedDone.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء الحجز ورجعت الكمية للمخزون'**
  String get stockReleasedDone;

  /// No description provided for @homeActionNeedsInfo.
  ///
  /// In ar, this message translates to:
  /// **'طلبك محتاج معلومات إضافية'**
  String get homeActionNeedsInfo;

  /// No description provided for @homeActionNeedsInfoBody.
  ///
  /// In ar, this message translates to:
  /// **'{medicine}: رُد على الصيدلية علشان نكمّل'**
  String homeActionNeedsInfoBody(String medicine);

  /// No description provided for @homeActionReady.
  ///
  /// In ar, this message translates to:
  /// **'دواك جاهز للاستلام'**
  String get homeActionReady;

  /// No description provided for @homeActionReadyBody.
  ///
  /// In ar, this message translates to:
  /// **'{medicine}: اعرض إيصال الاستلام (QR) في الصيدلية'**
  String homeActionReadyBody(String medicine);

  /// No description provided for @homeActionDropoff.
  ///
  /// In ar, this message translates to:
  /// **'تبرعك اتقبل، سلّمه للصيدلية'**
  String get homeActionDropoff;

  /// No description provided for @homeActionDropoffBody.
  ///
  /// In ar, this message translates to:
  /// **'{medicine}: سلّمه في الصيدلية اللي اخترتها'**
  String homeActionDropoffBody(String medicine);

  /// No description provided for @infoTransparency.
  ///
  /// In ar, this message translates to:
  /// **'الشفافية: كيف نعمل'**
  String get infoTransparency;

  /// No description provided for @infoTransparencyFallback.
  ///
  /// In ar, this message translates to:
  /// **'كل تبرع يراجعه صيدلي مرخّص ويفحص العبوة بنفسه قبل أن يظهر للمستفيدين. المطابقة اقتراحات فقط، وأي بديل يحتاج قرار الصيدلي. التسليم داخل الصيدلية فقط بإيصال QR يُستخدم مرة واحدة، وبياناتك الطبية محفوظة في تخزين خاص.'**
  String get infoTransparencyFallback;

  /// No description provided for @infoDonationPolicy.
  ///
  /// In ar, this message translates to:
  /// **'سياسة التبرع بالأدوية'**
  String get infoDonationPolicy;

  /// No description provided for @infoDonationPolicyFallback.
  ///
  /// In ar, this message translates to:
  /// **'نقبل الأدوية السليمة التي لا تقل صلاحيتها عن شهرين، في عبوة سليمة ومحفوظة جيدًا، وغير المقيدة. التسليم لصيدلية معتمدة فقط، والتبرع مجاني بالكامل.'**
  String get infoDonationPolicyFallback;

  /// No description provided for @invScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Facility stock'**
  String get invScreenTitle;

  /// No description provided for @invScreenSub.
  ///
  /// In en, this message translates to:
  /// **'Free, reserved and expiring'**
  String get invScreenSub;

  /// No description provided for @invViewAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get invViewAvailable;

  /// No description provided for @invViewIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming'**
  String get invViewIncoming;

  /// No description provided for @invViewExpiring.
  ///
  /// In en, this message translates to:
  /// **'Expiring'**
  String get invViewExpiring;

  /// No description provided for @invViewAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get invViewAll;

  /// No description provided for @invFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get invFree;

  /// No description provided for @invReserved.
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
  String get invReserved;

  /// No description provided for @invExpiringSoon.
  ///
  /// In en, this message translates to:
  /// **'Expiring soon'**
  String get invExpiringSoon;

  /// No description provided for @invEmpty.
  ///
  /// In en, this message translates to:
  /// **'No stock here'**
  String get invEmpty;

  /// No description provided for @invEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Medicines accepted at your facility appear here once received.'**
  String get invEmptyBody;

  /// No description provided for @invHandedOver.
  ///
  /// In en, this message translates to:
  /// **'Handed over'**
  String get invHandedOver;

  /// No description provided for @invExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get invExpired;

  /// No description provided for @staffReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Facility report'**
  String get staffReportTitle;

  /// No description provided for @staffReportSub.
  ///
  /// In en, this message translates to:
  /// **'Your facility’s activity over time'**
  String get staffReportSub;

  /// No description provided for @staffReportDays.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get staffReportDays;

  /// No description provided for @staffReportDonations.
  ///
  /// In en, this message translates to:
  /// **'Donations received'**
  String get staffReportDonations;

  /// No description provided for @staffReportRequests.
  ///
  /// In en, this message translates to:
  /// **'New requests'**
  String get staffReportRequests;

  /// No description provided for @staffReportOpenNow.
  ///
  /// In en, this message translates to:
  /// **'Open requests now'**
  String get staffReportOpenNow;

  /// No description provided for @staffReportHandovers.
  ///
  /// In en, this message translates to:
  /// **'Handovers'**
  String get staffReportHandovers;

  /// No description provided for @staffReportBoxes.
  ///
  /// In en, this message translates to:
  /// **'Boxes handed over'**
  String get staffReportBoxes;

  /// No description provided for @staffReportAvgHours.
  ///
  /// In en, this message translates to:
  /// **'Average hours to handover'**
  String get staffReportAvgHours;

  /// No description provided for @staffReportSubstitutes.
  ///
  /// In en, this message translates to:
  /// **'Substitutes approved'**
  String get staffReportSubstitutes;

  /// No description provided for @staffReportReleased.
  ///
  /// In en, this message translates to:
  /// **'Reservations released'**
  String get staffReportReleased;

  /// No description provided for @infoTeam.
  ///
  /// In en, this message translates to:
  /// **'Our team'**
  String get infoTeam;

  /// No description provided for @infoTeamFallback.
  ///
  /// In en, this message translates to:
  /// **'Information about the Hayat Lighairak team is coming soon.'**
  String get infoTeamFallback;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
