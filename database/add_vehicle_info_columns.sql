-- إضافة حقول معلومات مركبة العميل لجدول الرحلات
-- هذه حقول اختيارية تساعد السائق في التعرف على مركبة العميل

ALTER TABLE trips ADD COLUMN IF NOT EXISTS customer_vehicle_plate TEXT;
ALTER TABLE trips ADD COLUMN IF NOT EXISTS customer_vehicle_model TEXT;
