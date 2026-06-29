-- حل مشكلة PostgrestException: record "new" has no field "driver_name"
-- المشكلة تحدث لأن هناك Trigger في قاعدة البيانات (غالباً خاص بالإشعارات)
-- يحاول قراءة حقل اسمه driver_name من جدول الطلبات (trips)، وهذا الحقل غير موجود.

-- يرجى مراجعة الـ Triggers الموجودة لديك في لوحة تحكم Supabase على جدول trips كالتالي:

-- 1. اذهب إلى Database -> Triggers في Supabase
-- 2. ابحث عن الدالة (Function) التي يتم تشغيلها عند تحديث جدول trips (مثلاً notify_customer أو ما شابه).
-- 3. في داخل كود الدالة، ستجد سطراً يشبه هذا:
--    v_driver_name := NEW.driver_name;
-- 
-- 4. قم باستبدال الاعتماد على NEW.driver_name بالكود التالي لجلب اسم السائق من جدول profiles:

/*
DECLARE
    v_driver_name text;
BEGIN
    -- جلب اسم السائق بشكل صحيح
    SELECT COALESCE(full_name, 'سائق') INTO v_driver_name
    FROM profiles WHERE id = NEW.driver_id;
    
    -- يمكنك الآن استخدام v_driver_name بأمان في الإشعارات
*/

-- ملاحظة: إذا كنت تستخدم واجهة بناء الإشعارات في Supabase ولم تقم بكتابة الدالة يدوياً، 
-- فتأكد من إزالة المتغير driver_name من نصوص الإشعار لأن الجدول لا يحتويه، 
-- واستخدم بدلاً منه استعلاماً لجلب الاسم أو اكتفِ بإشعار عام (مثلاً: "السائق في الطريق إليك").
