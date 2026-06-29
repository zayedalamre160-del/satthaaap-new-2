-- ============================================
-- إصلاح مشكلة حالة السائق بعد إلغاء الرحلة
-- وإصلاح عرض رصيد المحفظة
-- 
-- المشكلة الجذرية: سياسة RLS تمنع العميل من تحديث
-- حالة السائق (is_online) لأن auth.uid() != driver_id
--
-- الحل: استخدام Database Function مع SECURITY DEFINER
-- ============================================

-- 1. إنشاء دالة لتحديث حالة السائق - تعمل بصلاحيات مرتفعة
-- يمكن استدعاؤها من أي مستخدم مسجل دخول (عميل أو سائق)
CREATE OR REPLACE FUNCTION set_driver_online(
  p_driver_id UUID,
  p_is_online BOOLEAN
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER  -- هذا هو المفتاح: تعمل بصلاحيات مالك الدالة (superuser)
SET search_path = public
AS $$
BEGIN
  -- التحقق من أن المستخدم مسجل دخول
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'غير مسجل دخول';
  END IF;

  -- التحقق من أن الهدف هو فعلاً سائق
  IF NOT EXISTS (
    SELECT 1 FROM profiles 
    WHERE id = p_driver_id AND role = 'driver'
  ) THEN
    RAISE EXCEPTION 'المستخدم المحدد ليس سائقاً';
  END IF;

  -- تحديث حالة السائق
  UPDATE profiles 
  SET 
    is_online = p_is_online,
    updated_at = NOW()
  WHERE id = p_driver_id;
  
  RAISE NOTICE 'تم تحديث حالة السائق % إلى %', p_driver_id, p_is_online;
END;
$$;

-- منح صلاحية استدعاء الدالة للمستخدمين المسجلين
GRANT EXECUTE ON FUNCTION set_driver_online(UUID, BOOLEAN) TO authenticated;

-- 2. التأكد من أن عمود wallet_balance موجود في جدول profiles
-- (إذا لم يكن موجوداً)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns 
    WHERE table_name = 'profiles' 
    AND column_name = 'wallet_balance'
  ) THEN
    ALTER TABLE profiles ADD COLUMN wallet_balance NUMERIC DEFAULT 0;
    RAISE NOTICE 'تمت إضافة عمود wallet_balance';
  ELSE
    RAISE NOTICE 'عمود wallet_balance موجود بالفعل';
  END IF;
END;
$$;

-- 3. التأكد من أن جدول wallet_transactions موجود
CREATE TABLE IF NOT EXISTS wallet_transactions (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  user_id UUID REFERENCES profiles(id) NOT NULL,
  amount NUMERIC NOT NULL,
  type TEXT CHECK (type IN ('credit', 'debit')) NOT NULL,
  description TEXT DEFAULT '',
  trip_id UUID REFERENCES trips(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- تفعيل RLS للمعاملات
ALTER TABLE wallet_transactions ENABLE ROW LEVEL SECURITY;

-- سياسات RLS للمعاملات
DROP POLICY IF EXISTS "Users can view own transactions" ON wallet_transactions;
DROP POLICY IF EXISTS "Users can insert own transactions" ON wallet_transactions;

CREATE POLICY "Users can view own transactions" ON wallet_transactions
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own transactions" ON wallet_transactions
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- 4. دالة لتحديث رصيد المحفظة (تتخطى RLS)
-- تُستخدم عند استرداد المبلغ بعد إلغاء الرحلة (العميل يطلب الاسترداد لنفسه)
CREATE OR REPLACE FUNCTION update_wallet_balance(
  p_user_id UUID,
  p_amount NUMERIC,
  p_operation TEXT  -- 'add' أو 'deduct'
)
RETURNS NUMERIC  -- يعيد الرصيد الجديد
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_current_balance NUMERIC;
  v_new_balance NUMERIC;
BEGIN
  -- التحقق من أن المستخدم مسجل دخول
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'غير مسجل دخول';
  END IF;

  -- جلب الرصيد الحالي
  SELECT COALESCE(wallet_balance, 0) INTO v_current_balance
  FROM profiles
  WHERE id = p_user_id;

  -- حساب الرصيد الجديد
  IF p_operation = 'add' THEN
    v_new_balance := v_current_balance + p_amount;
  ELSIF p_operation = 'deduct' THEN
    IF v_current_balance < p_amount THEN
      RAISE EXCEPTION 'رصيد غير كافٍ';
    END IF;
    v_new_balance := v_current_balance - p_amount;
  ELSE
    RAISE EXCEPTION 'عملية غير صالحة: %', p_operation;
  END IF;

  -- تحديث الرصيد
  UPDATE profiles
  SET 
    wallet_balance = v_new_balance,
    updated_at = NOW()
  WHERE id = p_user_id;

  RETURN v_new_balance;
END;
$$;

GRANT EXECUTE ON FUNCTION update_wallet_balance(UUID, NUMERIC, TEXT) TO authenticated;

-- 5. تفعيل Realtime على الجداول
ALTER PUBLICATION supabase_realtime ADD TABLE profiles;
ALTER PUBLICATION supabase_realtime ADD TABLE trips;
ALTER PUBLICATION supabase_realtime ADD TABLE wallet_transactions;
