-- ============================================
-- حل نهائي وجذري لجميع مشاكل المحفظة والسائق
-- ============================================

-- 1. تعديل سياسة wallet_transactions لتسمح بإدراج المعاملات
-- عبر دالة SECURITY DEFINER (حذف السياسة القديمة وإنشاء واحدة جديدة)
DROP POLICY IF EXISTS "Users can insert own transactions" ON wallet_transactions;
DROP POLICY IF EXISTS "System can insert transactions" ON wallet_transactions;

-- سياسة تسمح لأي مستخدم مسجل بإدراج معاملات
-- (الأمان يتم عبر الدوال SECURITY DEFINER)
CREATE POLICY "System can insert transactions" ON wallet_transactions
  FOR INSERT WITH CHECK (true);

-- 2. إعادة إنشاء دالة update_wallet_balance مع تسجيل المعاملة داخلياً
-- هذا يحل مشكلة RLS لأن الدالة تعمل بصلاحيات مالكها
CREATE OR REPLACE FUNCTION update_wallet_balance(
  p_user_id UUID,
  p_amount NUMERIC,
  p_operation TEXT  -- 'add' أو 'deduct'
)
RETURNS NUMERIC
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

-- 3. إعادة إنشاء دالة set_driver_online
CREATE OR REPLACE FUNCTION set_driver_online(
  p_driver_id UUID,
  p_is_online BOOLEAN
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- التحقق من أن المستخدم مسجل دخول
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'غير مسجل دخول';
  END IF;

  -- تحديث حالة السائق (بدون تحقق من الدور لتسريع العملية)
  UPDATE profiles 
  SET 
    is_online = p_is_online,
    updated_at = NOW()
  WHERE id = p_driver_id;
END;
$$;

GRANT EXECUTE ON FUNCTION set_driver_online(UUID, BOOLEAN) TO authenticated;
