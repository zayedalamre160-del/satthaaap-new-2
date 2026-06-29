# 🚛 ديسكافري - Discovery Towing

تطبيق خدمات السطحات والإنقاذ على الطريق، مبني بـ Flutter + Supabase + Firebase.

## الحالة الحالية

تمت إعادة ضبط الأساس الأمني للمشروع في هذه المرحلة بحيث:
- لا توجد مفاتيح Service Role داخل تطبيق Flutter.
- إرسال Push Notifications أصبح مخصصًا للتنفيذ عبر **Supabase Edge Functions**.
- تم إضافة سكربت أمني جديد لقاعدة البيانات داخل:
  - `database/2026_06_29_phase1_security_hardening.sql`
- تم تجهيز Edge Functions داخل:
  - `supabase/functions/dispatch-trip-notification`
  - `supabase/functions/delete-account`

## هيكل المشروع

```text
lib/
├── config/
├── core/
├── features/
├── l10n/
└── main.dart

database/
supabase/functions/
.github/workflows/
```

## المتطلبات

- Flutter stable
- Android Studio / Xcode
- مشروع Supabase
- مشروع Firebase
- Google Maps API Key

## أسرار التطبيق المطلوبة للعميل Flutter

يجب تمرير هذه القيم عبر `--dart-define`:

```bash
flutter run \
  --dart-define=SUPABASE_URL='https://your-project.supabase.co' \
  --dart-define=SUPABASE_ANON_KEY='your_anon_key' \
  --dart-define=GOOGLE_MAPS_API_KEY='your_google_maps_key' \
  --dart-define=SUPPORT_WHATSAPP_NUMBER='971501234567' \
  --dart-define=ENABLE_DEMO_LOGINS=false
```

> ملاحظة: **لا** تضع `SUPABASE_SERVICE_ROLE_KEY` أو `FCM_SERVICE_ACCOUNT_JSON` داخل تطبيق Flutter.

## أسرار الخادم فقط

هذه القيم مطلوبة فقط داخل Supabase Edge Functions secrets:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SERVICE_ROLE_KEY`
- `FCM_SERVICE_ACCOUNT_JSON`

## ترتيب التنفيذ الصحيح

### 1) شغّل سكربتات القاعدة الأساسية القديمة
نفّذ الملفات الأساسية المطلوبة من مجلد `database/` حسب ترتيب المشروع الأصلي.

### 2) شغّل سكربت التقوية الأمنية الجديد
نفّذ:

```sql
-- database/2026_06_29_phase1_security_hardening.sql
```

### 3) انشر Edge Functions
انشر الدوال التالية على Supabase:
- `dispatch-trip-notification`
- `delete-account`

ويوجد سكربت مساعد للتنفيذ في:

```text
scripts/deploy_phase1_supabase.sh
```

### 4) Android
انسخ القيمة إلى `android/local.properties` باستخدام الملف المساعد:

```text
android/local.properties.example
```

ثم أضف داخله:

```properties
GOOGLE_MAPS_API_KEY=YOUR_KEY_HERE
```

ولتوقيع نسخة Release أنشئ أيضًا:

```text
android/key.properties
```

بالاعتماد على:

```text
android/key.properties.example
```

> إذا لم يكن ملف التوقيع موجودًا، فالمشروع سيستعمل توقيع debug مؤقتًا فقط لاختبارات البناء المحلية.

### 5) iOS
تم تجهيز المشروع لقراءة مفتاح الخرائط من ملف secrets محلي.

انسخ:

```text
ios/Flutter/Secrets.xcconfig.example
```

إلى:

```text
ios/Flutter/Secrets.xcconfig
```

ثم ضع داخله:

```properties
GOOGLE_MAPS_API_KEY=YOUR_KEY_HERE
```

ويلزمك أيضًا تجهيز:
- `ios/Runner/GoogleService-Info.plist`
- تفعيل Capabilities المطلوبة للإشعارات والموقع عند الحاجة

## بناء التطبيق

### تشغيل محلي

```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL='https://your-project.supabase.co' \
  --dart-define=SUPABASE_ANON_KEY='your_anon_key' \
  --dart-define=GOOGLE_MAPS_API_KEY='your_google_maps_key' \
  --dart-define=SUPPORT_WHATSAPP_NUMBER='971501234567' \
  --dart-define=ENABLE_DEMO_LOGINS=false
```

### Android release

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL='https://your-project.supabase.co' \
  --dart-define=SUPABASE_ANON_KEY='your_anon_key' \
  --dart-define=GOOGLE_MAPS_API_KEY='your_google_maps_key' \
  --dart-define=SUPPORT_WHATSAPP_NUMBER='971501234567' \
  --dart-define=ENABLE_DEMO_LOGINS=false
```

## CI

تمت إضافة GitHub Actions workflow داخل:

```text
.github/workflows/flutter_ci.yml
```

ويقوم بـ:
- `flutter pub get`
- `dart format --set-exit-if-changed`
- `flutter analyze`
- `flutter test`

## ملاحظات مهمة

- ملفات Firebase الخاصة بـ iOS ما زالت تحتاج إضافتها من مشروع Firebase الحقيقي.
- مفتاح Google Maps الحقيقي ما زال مطلوبًا لتشغيل الخرائط والمسارات.
- رقم واتساب للدعم يمرر عبر `SUPPORT_WHATSAPP_NUMBER` حتى لا يبقى أي رابط placeholder داخل التطبيق.
- تسجيلات الدخول التجريبية أصبحت مغلقة افتراضيًا، ولا تعمل إلا عند تمرير `ENABLE_DEMO_LOGINS=true` مع تزويد `DEMO_CUSTOMER_EMAIL` و`DEMO_DRIVER_EMAIL` و`DEMO_LOGIN_PASSWORD` صراحة.
- إذا كنت قد استخدمت Service Role Key سابقًا داخل التطبيق، قم بتدوير المفتاح بعد اكتمال النقل للخادم.
- داخل Supabase Edge Functions استخدم secret باسم `SERVICE_ROLE_KEY` بدل `SUPABASE_SERVICE_ROLE_KEY` لأن الأسماء التي تبدأ بـ `SUPABASE_` محجوزة من المنصة.

## الترخيص

هذا المشروع خاص. جميع الحقوق محفوظة.
