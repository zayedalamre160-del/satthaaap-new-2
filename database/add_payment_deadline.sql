-- إضافة عمود payment_deadline لجدول trips
-- يُستخدم لتزامن عداد الدفع بين العميل والسائق

ALTER TABLE trips
ADD COLUMN IF NOT EXISTS payment_deadline TIMESTAMPTZ;

-- تعليق: هذا العمود يُحدَّث عندما يقبل السائق الطلب
-- القيمة = الوقت الحالي + 10 دقائق
-- العميل والسائق كلاهما يحسبون الوقت المتبقي من هذه القيمة
