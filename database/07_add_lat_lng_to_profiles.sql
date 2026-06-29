-- تحديث جدول profiles لإضافة خط الطول والعرض لمعرفة مكان السائق وهو متصل
-- يرجى نسخ هذا الرمز ولصقه في Supabase SQL Editor وتشغيله (RUN)

ALTER TABLE profiles ADD COLUMN IF NOT EXISTS lat DOUBLE PRECISION;
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS lng DOUBLE PRECISION;

-- تحديث السائقين الحاليين بصفر مبدئي حتى لا يكون null (اختياري)
UPDATE profiles SET lat = 0, lng = 0 WHERE role = 'driver' AND lat IS NULL;
