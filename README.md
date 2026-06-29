# 🚛 ديسكافري - Discovery Towing

تطبيق خدمات السطحات والإنقاذ على الطريق في الإمارات العربية المتحدة.

## 📋 المميزات

- **العميل**: طلب سطحة، تتبع حي، دفع عبر المحفظة، تاريخ الرحلات
- **السائق**: استقبال الطلبات، ملاحة GPS، إدارة الأرباح، تقييمات
- **الأدمن**: لوحة تحكم، إدارة المستخدمين، التقارير المالية، تذاكر الدعم
- **عام**: إشعارات Push، تتبع حي GPS، دعم العربية/الإنجليزية

## 🏗️ بنية المشروع

```
lib/
├── config/          # Router (GoRouter)
├── core/
│   ├── constants/   # App strings, service types
│   ├── enums/       # TripStatus, UserRole
│   ├── models/      # Trip, Profile models
│   ├── providers/   # App settings provider
│   ├── services/    # FCM, Location, Pricing, Route, etc.
│   ├── theme/       # App theme (light/dark)
│   ├── utils/       # Extensions, map utils, navigation
│   └── widgets/     # Common widgets, FAQ, legal pages
├── features/
│   ├── admin/       # Admin dashboard & management
│   ├── auth/        # Login, signup, profile edit
│   ├── customer/    # Customer screens & shell
│   ├── driver/      # Driver screens, widgets & shell
│   ├── notifications/ # Notification history
│   ├── support/     # Support tickets
│   ├── trip/        # Trip controller & repository
│   └── wallet/      # Wallet controller & repository
└── l10n/            # Localization (ar/en)
```

## 🚀 الإعداد والتشغيل

### المتطلبات
- Flutter SDK 3.10+
- حساب [Supabase](https://supabase.com)
- مفتاح [Google Maps API](https://console.cloud.google.com)
- مشروع [Firebase](https://console.firebase.google.com) (للإشعارات و Crashlytics)

### 1. إعداد المتغيرات

```bash
# نسخ ملف المتغيرات
cp .env.example .env
# ثم تعبئة القيم الحقيقية
```

### 2. إعداد Android

أضف مفتاح Google Maps في `android/local.properties`:
```properties
GOOGLE_MAPS_API_KEY=YOUR_KEY_HERE
```

### 3. إعداد قاعدة البيانات

شغّل ملفات SQL بالترتيب من مجلد `database/`:
```
database/setup_database.sql          → الجداول الأساسية
database/06_live_tracking_update.sql → التتبع الحي
database/07_add_lat_lng_to_profiles.sql
database/08_add_fcm_token_to_profiles.sql
database/08_create_support_tickets.sql
database/add_driver_rating.sql
database/add_payment_deadline.sql
database/add_vehicle_info_columns.sql
database/add_withdrawal_requests.sql
```

### 4. التشغيل

```bash
flutter run \
  --dart-define=SUPABASE_URL='https://xxx.supabase.co' \
  --dart-define=SUPABASE_ANON_KEY='your_key' \
  --dart-define=GOOGLE_MAPS_API_KEY='your_key' \
  --dart-define=FCM_SERVICE_ACCOUNT_JSON='{"type":"service_account",...}'
```

### 5. بناء APK

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL='...' \
  --dart-define=SUPABASE_ANON_KEY='...' \
  --dart-define=GOOGLE_MAPS_API_KEY='...' \
  --dart-define=FCM_SERVICE_ACCOUNT_JSON='...'
```

## 🔧 التقنيات المستخدمة

| التقنية | الاستخدام |
|---|---|
| Flutter & Dart | واجهة المستخدم |
| Supabase | Backend & Auth & Realtime |
| Firebase | Push Notifications & Crashlytics & Analytics |
| Google Maps | الخرائط والملاحة |
| Riverpod | إدارة الحالة |
| GoRouter | التوجيه |

## 📜 الترخيص

هذا المشروع خاص. جميع الحقوق محفوظة.
