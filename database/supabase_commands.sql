-- ============================================
-- هلا سطحة - أوامر Supabase
-- انسخ والصق في SQL Editor عند الحاجة
-- ============================================

-- ============================================
-- 1. تفعيل Realtime للجداول
-- ============================================
ALTER PUBLICATION supabase_realtime ADD TABLE profiles;
ALTER PUBLICATION supabase_realtime ADD TABLE trips;

-- ============================================
-- 2. إضافة حقول التقييم والصور (مهم!)
-- ============================================
ALTER TABLE trips ADD COLUMN IF NOT EXISTS customer_rating INTEGER CHECK (customer_rating >= 1 AND customer_rating <= 5);
ALTER TABLE trips ADD COLUMN IF NOT EXISTS customer_comment TEXT;
ALTER TABLE trips ADD COLUMN IF NOT EXISTS car_photos JSONB DEFAULT '[]'::jsonb;

-- ============================================
-- 3. إنشاء Storage Bucket للصور (مهم جداً!)
-- اذهب لـ Supabase Dashboard > Storage > Create Bucket
-- الاسم: trip-photos
-- نوع: Public
-- أو شغّل هذا الأمر:
-- ============================================
INSERT INTO storage.buckets (id, name, public)
VALUES ('trip-photos', 'trip-photos', true)
ON CONFLICT (id) DO NOTHING;

-- ============================================
-- 4. إضافة سياسات الـ Storage للصور
-- ============================================
-- السماح للجميع برفع الصور
DROP POLICY IF EXISTS "Allow public uploads" ON storage.objects;
CREATE POLICY "Allow public uploads" ON storage.objects 
FOR INSERT WITH CHECK (bucket_id = 'trip-photos');

-- السماح للجميع بقراءة الصور
DROP POLICY IF EXISTS "Allow public reads" ON storage.objects;
CREATE POLICY "Allow public reads" ON storage.objects 
FOR SELECT USING (bucket_id = 'trip-photos');

-- السماح للجميع بتحديث الصور
DROP POLICY IF EXISTS "Allow public updates" ON storage.objects;
CREATE POLICY "Allow public updates" ON storage.objects 
FOR UPDATE USING (bucket_id = 'trip-photos');

-- ============================================
-- 5. التحقق من تفعيل Realtime
-- ============================================
-- SELECT * FROM pg_publication_tables WHERE pubname = 'supabase_realtime';

-- ============================================
-- 6. عرض جميع السائقين المتصلين
-- ============================================
-- SELECT id, full_name, is_online FROM profiles WHERE role = 'driver' AND is_online = true;

-- ============================================
-- 7. عرض جميع الرحلات النشطة
-- ============================================
-- SELECT id, customer_id, driver_id, status, created_at FROM trips WHERE status NOT IN ('completed', 'cancelled_by_customer', 'rejected', 'payment_timeout');

-- ============================================
-- 8. إعادة تعيين جميع السائقين لوضع غير متصل (للاختبار)
-- ============================================
-- UPDATE profiles SET is_online = false WHERE role = 'driver';

-- ============================================
-- 9. حذف جميع الرحلات (للاختبار فقط - خطير!)
-- ============================================
-- DELETE FROM trips;

-- ============================================
-- ملاحظة: الأوامر المسبوقة بـ -- هي تعليقات
-- أزل -- من بداية السطر لتنفيذ الأمر
-- ============================================


-- ============================================
-- 5. إعادة تعيين جميع السائقين لوضع غير متصل (للاختبار)
-- ============================================
-- UPDATE profiles SET is_online = false WHERE role = 'driver';

-- ============================================
-- 6. حذف جميع الرحلات (للاختبار فقط - خطير!)
-- ============================================
-- DELETE FROM trips;

-- ============================================
-- ملاحظة: الأوامر المسبوقة بـ -- هي تعليقات
-- أزل -- من بداية السطر لتنفيذ الأمر
-- ============================================
