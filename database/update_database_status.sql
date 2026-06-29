-- ============================================
-- هلا سطحة - تحديث حالات الرحلة v2.2
-- IMPORTANT: Run this in Supabase SQL Editor
-- ============================================

-- إضافة حالة lifted_confirmed الجديدة
-- هذه الحالة تعني أن العميل أكد رفع السيارة
-- بعد هذه الحالة لا يمكن إلغاء الرحلة

-- الطريقة: تعديل constraint للحالات

-- 1. حذف الـ constraint القديم
ALTER TABLE trips DROP CONSTRAINT IF EXISTS trips_status_check;

-- 2. إضافة الـ constraint الجديد مع حالة lifted_confirmed
ALTER TABLE trips ADD CONSTRAINT trips_status_check CHECK (status IN (
  'pending',
  'rejected',
  'cancelled_by_customer',
  'cancelled_by_driver',
  'accepted',
  'payment_timeout',
  'paid',
  'en_route_pickup',
  'arrived_pickup',
  'lifted',
  'lifted_confirmed',
  'en_route_dropoff',
  'arrived_dropoff',
  'vehicle_dropped',
  'completed'
));

-- ملاحظة: إذا كان هناك خطأ في حذف الـ constraint،
-- ربما اسمه مختلف. استخدم هذا الأمر لمعرفة الاسم:
-- SELECT constraint_name FROM information_schema.table_constraints 
-- WHERE table_name = 'trips' AND constraint_type = 'CHECK';
