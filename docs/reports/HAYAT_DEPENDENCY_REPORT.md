# حياة لغيرك — تقرير الاعتماديات

**لم أضف أي حزمة إلى التطبيق أو اللوحة.** الإضافة الوحيدة حزمة `pg` كاعتمادية تطوير لاختبار التزامن داخل `supabase/tests`.

## تطبيق الموبايل (`mobile/pubspec.yaml`)
connectivity_plus 7.3، crypto 3.0، cupertino_ui 1.1، firebase_core 5.2، firebase_messaging 17.1، flutter_local_notifications 23.0، flutter_map 8.4، flutter_riverpod 3.5، geolocator 14.0، go_router 18.1، image_picker 1.2، intl 0.20، latlong2 0.10، lucide_icons_flutter 4.0، material_ui 1.1، mobile_scanner 7.5، qr_flutter 4.1، share_plus 13.3، shared_preferences 2.5، supabase_flutter 2.18، url_launcher 6.3، uuid 4.6.
تطوير: flutter_test، flutter_lints 6.0.

- `flutter pub outdated`: تحديثات صغرى فقط. **لم أحدّث** شيئًا حتى لا أغيّر سلوكًا بدون اختبار على جهاز.
- لا توجد حزمة مكررة الوظيفة.

## لوحة المدير (`admin/web/package.json`)
react 19.3، react-dom 19.3، react-router-dom 7.18، framer-motion 15.0، recharts 3.11، lucide-react 1.88، @fontsource/tajawal 5.3.
تطوير: vite 8.4، @vitejs/plugin-react 6.3، typescript 7.0، @types/react*.

- `npm audit --omit=dev`: **0 ثغرات**.
- خط Tajawal في اللوحة، وIBM Plex Sans Arabic في التطبيق. اختلاف مقصود سابقًا، ويمكن توحيده لاحقًا.

## اختبارات قاعدة البيانات (`supabase/tests/package.json`، جديد)
تطوير فقط: `@electric-sql/pglite` ^0.6.4 (كانت مثبتة يدويًا بدون package.json)، و`pg` ^8.23.1 (لاختبار التزامن على PostgreSQL حقيقي). `npm audit`: **0 ثغرات**.

## Edge Function `send-push`
Deno + `npm:@supabase/supabase-js@2`. توقيع رمز FCM عبر Web Crypto بدون مكتبة إضافية.

## PHP
بدون Composer ولا مكتبات خارجية (PHP 8.1+ مع cURL).
