# حياة لغيرك | Life for Others — تطبيق الموبايل (Flutter)

تطبيق Android/iOS لمنصة التبرع بفائض الأدوية عبر صيدليات وجهات مرخصة. يستخدم مشروع Firebase الحالي نفسه (لا خلفية جديدة).
الوثائق المرتبطة: [`../docs/ANALYSIS.md`](../docs/ANALYSIS.md) · [`../docs/SECURITY_AUDIT.md`](../docs/SECURITY_AUDIT.md) · [`../docs/DATA_MODEL.md`](../docs/DATA_MODEL.md)

## المتطلبات

- Flutter 3.50+ (Dart 3.14+)، Android SDK 36، JDK 17+ للبناء (JDK 21 لمحاكي Firebase).
- Firebase CLI (`npm i -g firebase-tools`) للمحاكي والنشر.

## ⚠️ مسار المشروع الحالي يحتوي حروفًا عربية

أدوات Java وأداة تصغير الخطوط في Flutter تفشل مع المسارات غير اللاتينية (`مشاريع كامله`): يفشل `flutter build` في خطوة `IconTreeShaker` ويفشل محاكي Firebase. لا تكفي junction ولا `subst` لأنهما يُحلّان إلى المسار الحقيقي.
**الحل الدائم:** انقل المستودع إلى مسار لاتيني، مثل `E:\projects\fayed`. `flutter test` و`flutter analyze` يعملان من المسار الحالي.

## الإعداد

```bash
cd mobile
flutter pub get
```

إعدادات Firebase تُمرَّر وقت البناء بـ `--dart-define-from-file`، ولا يوجد أي سر داخل الكود:

| الملف | الاستخدام | في git؟ |
|---|---|---|
| `env/example.json` | قالب | نعم |
| `env/emulator.json` | محاكي محلي بمشروع `demo-fayed` (قيم وهمية غير حساسة) | نعم |
| `env/dev.json`، `env/prod.json` | انسخ القالب واملأه من Firebase Console › Project settings › Your apps | **لا** (مُتجاهل) |

إذا شُغّل التطبيق بدون إعدادات يعرض شاشة "الإعدادات ناقصة" بدل أن ينهار.

## التشغيل

### على المحاكي المحلي (موصى به للتطوير)

```bash
# من جذر المستودع (مسار لاتيني):
firebase emulators:start --only auth,firestore,storage --project demo-fayed
# في نافذة أخرى:
cd mobile
flutter run --dart-define-from-file=env/emulator.json
```
`EMULATOR_HOST` هو `10.0.2.2` لمحاكي Android؛ استخدم IP جهازك لهاتف حقيقي، أو `localhost` للويب و iOS Simulator.
رمز OTP في محاكي Auth يظهر في واجهة المحاكي (http://localhost:4000).

### على مشروع Firebase حقيقي

```bash
flutter run --dart-define-from-file=env/dev.json
```
لتسجيل الدخول بالهاتف (OTP) على Android:
1. أضف تطبيق Android بالمعرّف `app.fayed.fayed` في Firebase Console.
2. أضف بصمات SHA-1 وSHA-256 (debug: `cd android && ./gradlew signingReport`، والإصدار: من مفتاح الرفع ومن Play App Signing).
3. فعّل Phone و Email/Password في Authentication، وفعّل Play Integrity لـ App Check.

## الاختبارات

```bash
flutter analyze          # بدون مشاكل
flutter test             # 27 اختبارًا: التحقق، سير العمل، الخطر، عقد البيانات مع firestore.rules، الواجهة (RTL، الوضع الداكن، أهداف اللمس، التباين)
cd ../security-tests && npm install && npm test   # 48 اختبارًا للقواعد على المحاكي (يحتاج JDK 21 ومسار لاتيني)
```

## البنية

```
lib/
  core/      design (tokens, theme, icons) · config/env · errors
  domain/    enums · workflow (مطابق للقواعد) · validators · risk
  data/      models · repositories (Firestore/Storage/Auth)
  state/     providers (Riverpod)
  ui/        labels · widgets (أزرار، حقول، بطاقات، حالات، وسائط، خطوات)
  features/  splash · onboarding · auth · home · catalog · donations · requests · staff · admin · notifications · account
  l10n/      app_ar.arb (أساسي) · app_en.arb · delegates.dart
```

## نظام التصميم: انحراف موثّق

الألوان مطابقة للمواصفات، **مع استثناء واحد للنصوص فقط**: بعض ألوان المواصفات لا تحقق تباين WCAG AA (4.5:1) عند استخدامها كنص على الخلفيات الفاتحة:

| الرمز | المواصفات | التباين على `#F4FAF6` | لون النص المستخدم (تباينه) |
|---|---|---|---|
| Text Secondary | `#718078` | 3.92:1 | `#5F6E66` (5.08:1) |
| Warning | `#E99A35` | 2.17:1 | `#8F5300` (5.83:1) |
| Success | `#16845B` | 4.43:1 | `#12704E` (5.75:1) |
| Error | `#D94B4B` | 3.92:1 | `#AD2F2F` (6.16:1) |

ألوان المواصفات الأصلية تبقى للخلفيات والأيقونات والحدود. الوضع الداكن مطابق للمواصفات. يوجد اختبار `textContrastGuideline` في `test/widgets_test.dart`.
الشعار في `lib/ui/widgets/brand.dart` **مؤقت**؛ نحتاج شعارًا رسميًا لأيقونة التطبيق.

## النشر على Google Play

1. **الشعار والأيقونة:** ضع الشعار الرسمي (1024×1024) وولّد الأيقونات (مثلًا بحزمة `flutter_launcher_icons`) بما فيها adaptive icon.
2. **الاسم:** اسم المشغّل من `android/app/src/main/res/values*/strings.xml` (`Life for Others` / `حياة لغيرك`)، واسم المتجر: **حياة لغيرك | Life for Others**.
3. **مفتاح الرفع** (لا يُرفع إلى git أبدًا): **تم إنشاؤه** في `C:\Users\SHABANA\fayed-keys\fayed-upload.jks`
   (alias `fayed`، RSA 4096، صالح 10000 يوم)، و`android/key.properties` بيشاور عليه (متجاهل في git، وفيه نسخة `key.properties.backup` جنب المفتاح).
   **اعمل نسخة احتياطية من مجلد `fayed-keys` كله** (فلاشة + مكان سحابي خاص): لو ضاع المفتاح مش هتقدر ترفع تحديثات لنفس التطبيق
   إلا بطلب Upload key reset من Play App Signing.
   SHA-256: `8B:81:F6:C6:AB:33:5C:E0:65:EC:7D:F2:5D:22:79:D4:0B:91:87:5E:F7:F5:29:7B:D8:95:9A:8E:7D:E5:84:E0`
   لو احتجت مفتاح جديد على جهاز تاني:
   ```bash
   keytool -genkeypair -v -keystore C:/Users/<you>/fayed-keys/fayed-upload.jks -storetype PKCS12 -keyalg RSA -keysize 4096 -validity 10000 -alias fayed
   ```
   بدون `key.properties` يُوقَّع الإصدار بمفتاح debug، وده للتجربة بس لأن Play بيرفضه.
4. **الإصدار:** `version: X.Y.Z+N` في `pubspec.yaml` (ارفع `N` مع كل رفع)، وحدّث `appVersion` في `lib/features/account/account_screens.dart`.
5. **البناء:** ⚠️ مسار المشروع العربي (`مشاريع كامله`) بيبوّظ Gradle/Java وخطوة تصغير الخطوط. ابنِ من نسخة في مسار إنجليزي
   (أو انقل المشروع كله لمسار زي `E:\dev\fayed`؛ junction و`subst` مش بيحلّوا المشكلة):
   ```powershell
   robocopy "E:\مشاريع كامله\fayed\mobile" E:\dev\fayed-mobile /MIR /XD build .dart_tool
   cd E:\dev\fayed-mobile
   flutter pub get
   ```
   ```bash
   flutter build appbundle --release --dart-define-from-file=env/prod.json
   # الناتج: build/app/outputs/bundle/release/app-release.aab
   ```
   ملاحظات من البناء الفعلي: نجح البناء (حوالي 57.5MB) من نسخة على مسار ASCII. فحص lint-vital في الإصدار معطّل (`lint { checkReleaseBuilds = false }`) لأن lint في AGP ينهار أثناء تحليل تعليقات javadoc داخل إضافة `image_picker_android`، والمشكلة ليست في كودنا. شغّل `flutter analyze` و`./gradlew lint` يدويًا قبل كل إصدار. إذا ظهر الخطأ `Could not close incremental caches`، فأضف `kotlin.incremental=false` إلى `android/gradle.properties` على جهازك.
6. **Play Console:**
   - فعّل Play App Signing.
   - **سياسة الخصوصية:** رابط عام مطلوب. الصفحة داخل التطبيق موجودة، لكن انشر النص على موقع وراجعه قانونيًا.
   - **Data safety:** يجمع التطبيق الاسم والبريد والهاتف والمحافظة، ومعلومات صحية (روشتات، أسماء أدوية) وصورًا. البيانات مشفرة أثناء النقل، ولا تُشارك مع أطراف ثالثة، ولا إعلانات. Analytics غير مفعّل في التطبيق.
   - **حذف الحساب:** متاح داخل التطبيق (الإعدادات › حذف الحساب يسجل الطلب). Play يشترط أيضًا رابط ويب لطلب الحذف، والمعالجة الفعلية تحتاج Cloud Function أو معالجة يدوية خلال مدة معلنة.
   - **فئة التطبيق:** Medical / Health — قد تُطلب وثائق ترخيص الجهة.
   - ابدأ بمسار **Internal testing**، ثم Closed testing.
7. **الصلاحيات:** `INTERNET` فقط. اختيار الصور يتم عبر Photo Picker وكاميرا النظام دون صلاحيات إضافية. النسخ الاحتياطي معطّل لحماية البيانات الطبية.
