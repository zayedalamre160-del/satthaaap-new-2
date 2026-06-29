-- ============================================================
-- Discovery Towing - Phase 1 Security Hardening
-- Date: 2026-06-29
-- Purpose:
--   1) Lock down client-side access to sensitive profile fields
--   2) Add admin-aware RLS policies
--   3) Create notifications table
--   4) Secure wallet / driver status RPCs
--   5) Add public driver directory RPC for customer app
--
-- Run this AFTER the existing setup scripts.
-- ============================================================

BEGIN;

-- ------------------------------------------------------------
-- 0. Support admin role in profiles
-- ------------------------------------------------------------
ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_role_check;
ALTER TABLE public.profiles
ADD CONSTRAINT profiles_role_check
CHECK (role IN ('customer', 'driver', 'admin'));

-- ------------------------------------------------------------
-- 1. Missing columns used by app screens
-- ------------------------------------------------------------
ALTER TABLE public.support_tickets
  ADD COLUMN IF NOT EXISTS admin_response TEXT DEFAULT '';

ALTER TABLE public.support_tickets
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT timezone('utc'::text, now()) NOT NULL;

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS average_rating NUMERIC(3,1) DEFAULT 5.0,
  ADD COLUMN IF NOT EXISTS rating_count INTEGER DEFAULT 0,
  ADD COLUMN IF NOT EXISTS is_banned BOOLEAN DEFAULT FALSE;

-- ------------------------------------------------------------
-- 2. Notifications table
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.notifications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  type TEXT NOT NULL DEFAULT 'system',
  title TEXT NOT NULL,
  body TEXT DEFAULT '',
  data JSONB NOT NULL DEFAULT '{}'::jsonb,
  is_read BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT timezone('utc'::text, now())
);

CREATE INDEX IF NOT EXISTS idx_notifications_user_created_at
  ON public.notifications(user_id, created_at DESC);

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- ------------------------------------------------------------
-- 3. Helper functions
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND role = 'admin'
  );
$$;

GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated;

CREATE OR REPLACE FUNCTION public.touch_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = timezone('utc'::text, now());
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_support_tickets_touch_updated_at ON public.support_tickets;
CREATE TRIGGER trg_support_tickets_touch_updated_at
BEFORE UPDATE ON public.support_tickets
FOR EACH ROW
EXECUTE FUNCTION public.touch_updated_at();

-- ------------------------------------------------------------
-- 4. Lock down profile access
-- ------------------------------------------------------------
DROP POLICY IF EXISTS "Public profiles are viewable by everyone" ON public.profiles;
DROP POLICY IF EXISTS "Users can insert their own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can delete own profile" ON public.profiles;
DROP POLICY IF EXISTS "Admins can view all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Admins can update all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Admins can delete profiles" ON public.profiles;

CREATE POLICY "Users can insert their own profile"
ON public.profiles
FOR INSERT
WITH CHECK (auth.uid() = id OR public.is_admin());

CREATE POLICY "Users can view own profile"
ON public.profiles
FOR SELECT
USING (auth.uid() = id);

CREATE POLICY "Admins can view all profiles"
ON public.profiles
FOR SELECT
USING (public.is_admin());

CREATE POLICY "Users can update own profile"
ON public.profiles
FOR UPDATE
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

CREATE POLICY "Admins can update all profiles"
ON public.profiles
FOR UPDATE
USING (public.is_admin())
WITH CHECK (public.is_admin());

CREATE POLICY "Users can delete own profile"
ON public.profiles
FOR DELETE
USING (auth.uid() = id);

CREATE POLICY "Admins can delete profiles"
ON public.profiles
FOR DELETE
USING (public.is_admin());

REVOKE ALL ON TABLE public.profiles FROM anon, authenticated;
GRANT SELECT (
  id,
  role,
  full_name,
  phone,
  avatar_url,
  is_online,
  lat,
  lng,
  vehicle_type,
  vehicle_plate,
  wallet_balance,
  average_rating,
  rating_count,
  fcm_token,
  is_banned,
  created_at,
  updated_at
) ON public.profiles TO authenticated;
GRANT INSERT (
  id,
  role,
  full_name,
  phone,
  avatar_url,
  is_online,
  lat,
  lng,
  vehicle_type,
  vehicle_plate,
  fcm_token,
  created_at,
  updated_at
) ON public.profiles TO authenticated;
GRANT UPDATE (
  full_name,
  phone,
  avatar_url,
  is_online,
  lat,
  lng,
  vehicle_type,
  vehicle_plate,
  fcm_token,
  updated_at
) ON public.profiles TO authenticated;
GRANT DELETE ON public.profiles TO authenticated;

-- ------------------------------------------------------------
-- 5. Notifications policies
-- ------------------------------------------------------------
DROP POLICY IF EXISTS "Users can view own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can update own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Admins can view all notifications" ON public.notifications;
DROP POLICY IF EXISTS "Admins can insert notifications" ON public.notifications;
DROP POLICY IF EXISTS "Admins can update notifications" ON public.notifications;
DROP POLICY IF EXISTS "Admins can delete notifications" ON public.notifications;

CREATE POLICY "Users can view own notifications"
ON public.notifications
FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Users can update own notifications"
ON public.notifications
FOR UPDATE
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Admins can view all notifications"
ON public.notifications
FOR SELECT
USING (public.is_admin());

CREATE POLICY "Admins can insert notifications"
ON public.notifications
FOR INSERT
WITH CHECK (public.is_admin());

CREATE POLICY "Admins can update notifications"
ON public.notifications
FOR UPDATE
USING (public.is_admin())
WITH CHECK (public.is_admin());

CREATE POLICY "Admins can delete notifications"
ON public.notifications
FOR DELETE
USING (public.is_admin());

-- ------------------------------------------------------------
-- 6. Support ticket policies (admin visibility + updates)
-- ------------------------------------------------------------
DROP POLICY IF EXISTS "Admins can view all tickets" ON public.support_tickets;
DROP POLICY IF EXISTS "Admins can update all tickets" ON public.support_tickets;

CREATE POLICY "Admins can view all tickets"
ON public.support_tickets
FOR SELECT
USING (public.is_admin());

CREATE POLICY "Admins can update all tickets"
ON public.support_tickets
FOR UPDATE
USING (public.is_admin())
WITH CHECK (public.is_admin());

-- ------------------------------------------------------------
-- 7. Withdrawal policies (admin visibility + updates)
-- ------------------------------------------------------------
DROP POLICY IF EXISTS "Admins can view all withdrawal requests" ON public.withdrawal_requests;
DROP POLICY IF EXISTS "Admins can update all withdrawal requests" ON public.withdrawal_requests;

CREATE POLICY "Admins can view all withdrawal requests"
ON public.withdrawal_requests
FOR SELECT
USING (public.is_admin());

CREATE POLICY "Admins can update all withdrawal requests"
ON public.withdrawal_requests
FOR UPDATE
USING (public.is_admin())
WITH CHECK (public.is_admin());

-- ------------------------------------------------------------
-- 8. Wallet transactions policies (own or admin only)
-- ------------------------------------------------------------
DROP POLICY IF EXISTS "Users can view own transactions" ON public.wallet_transactions;
DROP POLICY IF EXISTS "Users can insert own transactions" ON public.wallet_transactions;
DROP POLICY IF EXISTS "System can insert transactions" ON public.wallet_transactions;
DROP POLICY IF EXISTS "Admins can view all transactions" ON public.wallet_transactions;

CREATE POLICY "Users can view own transactions"
ON public.wallet_transactions
FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Admins can view all transactions"
ON public.wallet_transactions
FOR SELECT
USING (public.is_admin());

CREATE POLICY "Users can insert own transactions"
ON public.wallet_transactions
FOR INSERT
WITH CHECK (auth.uid() = user_id OR public.is_admin());

-- ------------------------------------------------------------
-- 9. Trips policies (admin visibility + updates)
-- ------------------------------------------------------------
DROP POLICY IF EXISTS "Admins can view all trips" ON public.trips;
DROP POLICY IF EXISTS "Admins can update all trips" ON public.trips;

CREATE POLICY "Admins can view all trips"
ON public.trips
FOR SELECT
USING (public.is_admin());

CREATE POLICY "Admins can update all trips"
ON public.trips
FOR UPDATE
USING (public.is_admin())
WITH CHECK (public.is_admin());

REVOKE ALL ON TABLE public.trips FROM anon, authenticated;
GRANT SELECT ON public.trips TO authenticated;
GRANT INSERT (
  customer_id,
  driver_id,
  pickup_lat,
  pickup_lng,
  dropoff_lat,
  dropoff_lng,
  car_type,
  price,
  status,
  driver_response_deadline,
  payment_deadline,
  customer_vehicle_plate,
  customer_vehicle_model,
  created_at,
  updated_at
) ON public.trips TO authenticated;
GRANT UPDATE (
  status,
  payment_deadline,
  driver_current_lat,
  driver_current_lng,
  driver_heading,
  customer_rating,
  customer_comment,
  updated_at
) ON public.trips TO authenticated;

-- ------------------------------------------------------------
-- 10. Secure wallet balance RPC
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.update_wallet_balance(
  p_user_id UUID,
  p_amount NUMERIC,
  p_operation TEXT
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
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'غير مسجل دخول';
  END IF;

  IF auth.uid() <> p_user_id AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'غير مصرح بهذه العملية';
  END IF;

  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE EXCEPTION 'المبلغ يجب أن يكون أكبر من صفر';
  END IF;

  SELECT COALESCE(wallet_balance, 0)
    INTO v_current_balance
  FROM public.profiles
  WHERE id = p_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'المستخدم غير موجود';
  END IF;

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

  UPDATE public.profiles
  SET wallet_balance = v_new_balance,
      updated_at = timezone('utc'::text, now())
  WHERE id = p_user_id;

  RETURN v_new_balance;
END;
$$;

GRANT EXECUTE ON FUNCTION public.update_wallet_balance(UUID, NUMERIC, TEXT) TO authenticated;

-- ------------------------------------------------------------
-- 11. Secure driver online RPC
--     Allows:
--       - driver updating self
--       - admin updating any driver
--       - customer resetting assigned driver by trip context
-- ------------------------------------------------------------
DROP FUNCTION IF EXISTS public.set_driver_online(UUID, BOOLEAN);

CREATE OR REPLACE FUNCTION public.set_driver_online(
  p_driver_id UUID,
  p_is_online BOOLEAN,
  p_trip_id UUID DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_allowed BOOLEAN := FALSE;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'غير مسجل دخول';
  END IF;

  v_allowed := auth.uid() = p_driver_id OR public.is_admin();

  IF NOT v_allowed AND p_trip_id IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1
      FROM public.trips
      WHERE id = p_trip_id
        AND customer_id = auth.uid()
        AND driver_id = p_driver_id
    ) INTO v_allowed;
  END IF;

  IF NOT v_allowed THEN
    RAISE EXCEPTION 'غير مصرح بهذه العملية';
  END IF;

  UPDATE public.profiles
  SET is_online = p_is_online,
      updated_at = timezone('utc'::text, now())
  WHERE id = p_driver_id
    AND role = 'driver';
END;
$$;

GRANT EXECUTE ON FUNCTION public.set_driver_online(UUID, BOOLEAN, UUID) TO authenticated;

-- ------------------------------------------------------------
-- 12. Public driver directory RPC (safe fields only)
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.list_public_online_drivers(p_car_type TEXT DEFAULT NULL)
RETURNS TABLE (
  id UUID,
  full_name TEXT,
  avatar_url TEXT,
  lat DOUBLE PRECISION,
  lng DOUBLE PRECISION,
  vehicle_type TEXT,
  average_rating NUMERIC,
  rating_count INTEGER,
  is_online BOOLEAN
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    p.id,
    p.full_name,
    p.avatar_url,
    p.lat,
    p.lng,
    p.vehicle_type,
    COALESCE(p.average_rating, 5.0) AS average_rating,
    COALESCE(p.rating_count, 0) AS rating_count,
    p.is_online
  FROM public.profiles p
  WHERE p.role = 'driver'
    AND p.is_online = TRUE
    AND p.lat IS NOT NULL
    AND p.lng IS NOT NULL
    AND (
      p_car_type IS NULL
      OR p_car_type = ''
      OR EXISTS (
        SELECT 1
        FROM unnest(string_to_array(COALESCE(p.vehicle_type, ''), ',')) AS vt(type_name)
        WHERE btrim(vt.type_name) = btrim(p_car_type)
      )
    )
  ORDER BY p.updated_at DESC NULLS LAST;
$$;

GRANT EXECUTE ON FUNCTION public.list_public_online_drivers(TEXT) TO authenticated;

-- ------------------------------------------------------------
-- 13. Current user profile RPC
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_my_profile()
RETURNS public.profiles
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT p.*
  FROM public.profiles p
  WHERE p.id = auth.uid()
  LIMIT 1;
$$;

GRANT EXECUTE ON FUNCTION public.get_my_profile() TO authenticated;

CREATE OR REPLACE FUNCTION public.admin_ban_user(
  p_user_id UUID,
  p_is_banned BOOLEAN DEFAULT TRUE
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'غير مصرح بهذه العملية';
  END IF;

  UPDATE public.profiles
  SET is_banned = p_is_banned,
      updated_at = timezone('utc'::text, now())
  WHERE id = p_user_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_ban_user(UUID, BOOLEAN) TO authenticated;

-- ------------------------------------------------------------
-- 14. Realtime coverage
-- ------------------------------------------------------------
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime'
      AND schemaname = 'public'
      AND tablename = 'notifications'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;
  END IF;
END $$;

COMMIT;
