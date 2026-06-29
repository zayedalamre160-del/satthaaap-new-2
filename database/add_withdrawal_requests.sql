-- ============================================
-- جدول طلبات سحب الرصيد
-- يُستخدم لتقديم طلب تحويل رصيد المحفظة إلى الحساب البنكي
-- ============================================

CREATE TABLE IF NOT EXISTS withdrawal_requests (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  user_id UUID REFERENCES profiles(id) NOT NULL,
  amount NUMERIC NOT NULL CHECK (amount > 0),
  iban TEXT NOT NULL,
  bank_name TEXT DEFAULT '',
  account_holder_name TEXT DEFAULT '',
  status TEXT CHECK (status IN ('pending', 'approved', 'rejected', 'completed')) DEFAULT 'pending',
  admin_note TEXT DEFAULT '',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- تفعيل RLS
ALTER TABLE withdrawal_requests ENABLE ROW LEVEL SECURITY;

-- سياسات RLS
DROP POLICY IF EXISTS "Users can view own withdrawal requests" ON withdrawal_requests;
DROP POLICY IF EXISTS "Users can create withdrawal requests" ON withdrawal_requests;

CREATE POLICY "Users can view own withdrawal requests" ON withdrawal_requests
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can create withdrawal requests" ON withdrawal_requests
  FOR INSERT WITH CHECK (auth.uid() = user_id);

-- دالة لإنشاء طلب سحب وخصم المبلغ من المحفظة
CREATE OR REPLACE FUNCTION create_withdrawal_request(
  p_user_id UUID,
  p_amount NUMERIC,
  p_iban TEXT,
  p_bank_name TEXT DEFAULT '',
  p_account_holder_name TEXT DEFAULT ''
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_current_balance NUMERIC;
  v_request_id UUID;
BEGIN
  -- التحقق من أن المستخدم مسجل دخول
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'غير مسجل دخول';
  END IF;

  -- التحقق من أن المستخدم يسحب لنفسه
  IF auth.uid() != p_user_id THEN
    RAISE EXCEPTION 'لا يمكنك السحب من حساب آخر';
  END IF;

  -- جلب الرصيد الحالي
  SELECT COALESCE(wallet_balance, 0) INTO v_current_balance
  FROM profiles
  WHERE id = p_user_id;

  -- التحقق من كفاية الرصيد
  IF v_current_balance < p_amount THEN
    RAISE EXCEPTION 'رصيد غير كافٍ. الرصيد الحالي: %', v_current_balance;
  END IF;

  -- خصم المبلغ من المحفظة
  UPDATE profiles
  SET 
    wallet_balance = wallet_balance - p_amount,
    updated_at = NOW()
  WHERE id = p_user_id;

  -- إنشاء طلب السحب
  INSERT INTO withdrawal_requests (user_id, amount, iban, bank_name, account_holder_name)
  VALUES (p_user_id, p_amount, p_iban, p_bank_name, p_account_holder_name)
  RETURNING id INTO v_request_id;

  RETURN v_request_id;
END;
$$;

GRANT EXECUTE ON FUNCTION create_withdrawal_request(UUID, NUMERIC, TEXT, TEXT, TEXT) TO authenticated;
