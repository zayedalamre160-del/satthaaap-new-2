-- ============================================
-- هلا سطحة - Database Schema v2.1
-- IMPORTANT: Run this in Supabase SQL Editor
-- ============================================

-- Enable PostGIS for location features
CREATE EXTENSION IF NOT EXISTS "postgis";

-- ============================================
-- 1. PROFILES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS profiles (
  id UUID REFERENCES auth.users NOT NULL PRIMARY KEY,
  role TEXT CHECK (role IN ('customer', 'driver')) NOT NULL DEFAULT 'customer',
  full_name TEXT,
  phone TEXT,
  avatar_url TEXT,
  
  -- Driver-specific fields
  is_online BOOLEAN DEFAULT FALSE,
  current_location GEOGRAPHY(POINT),
  vehicle_type TEXT,
  vehicle_plate TEXT,
  
  -- Wallet
  wallet_balance NUMERIC DEFAULT 0,
  
  -- Timestamps
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- Enable RLS
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if they exist
DROP POLICY IF EXISTS "Public profiles are viewable by everyone" ON profiles;
DROP POLICY IF EXISTS "Users can insert their own profile" ON profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON profiles;

-- Policies (New: Allow service role to insert)
CREATE POLICY "Public profiles are viewable by everyone" ON profiles
  FOR SELECT USING (true);

CREATE POLICY "Users can insert their own profile" ON profiles
  FOR INSERT WITH CHECK (true); -- Allow all inserts (trigger handles this)

CREATE POLICY "Users can update own profile" ON profiles
  FOR UPDATE USING (auth.uid() = id);

-- ============================================
-- AUTO-CREATE PROFILE TRIGGER
-- This creates a profile automatically when a user signs up
-- ============================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, role, full_name)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'role', 'customer'),
    COALESCE(NEW.raw_user_meta_data->>'full_name', '')
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Drop trigger if exists and recreate
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================
-- 2. TRIPS TABLE (Core Entity)
-- ============================================
CREATE TABLE IF NOT EXISTS trips (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  
  -- Participants
  customer_id UUID REFERENCES profiles(id) NOT NULL,
  driver_id UUID REFERENCES profiles(id),
  
  -- Locations
  pickup_lat DOUBLE PRECISION NOT NULL,
  pickup_lng DOUBLE PRECISION NOT NULL,
  pickup_address TEXT,
  dropoff_lat DOUBLE PRECISION NOT NULL,
  dropoff_lng DOUBLE PRECISION NOT NULL,
  dropoff_address TEXT,
  
  -- Vehicle Info
  car_type TEXT,
  
  -- Trip Status
  status TEXT CHECK (status IN (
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
  )) DEFAULT 'pending',
  
  -- Payment
  price NUMERIC,
  payment_status TEXT CHECK (payment_status IN ('unpaid', 'paid', 'refunded')) DEFAULT 'unpaid',
  
  -- Timers
  driver_response_deadline TIMESTAMP WITH TIME ZONE,
  payment_deadline TIMESTAMP WITH TIME ZONE,
  
  -- Rating
  customer_rating INTEGER CHECK (customer_rating >= 1 AND customer_rating <= 5),
  customer_comment TEXT,
  
  -- Car Photos (JSON array of URLs)
  car_photos JSONB DEFAULT '[]'::jsonb,
  
  -- Timestamps
  created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- Enable RLS
ALTER TABLE trips ENABLE ROW LEVEL SECURITY;

-- Policies
DROP POLICY IF EXISTS "Customers can view own trips" ON trips;
DROP POLICY IF EXISTS "Drivers can view assigned or pending trips" ON trips;
DROP POLICY IF EXISTS "Customers can create trips" ON trips;
DROP POLICY IF EXISTS "Drivers can update assigned trips" ON trips;
DROP POLICY IF EXISTS "Customers can update their trips" ON trips;

CREATE POLICY "Customers can view own trips" ON trips
  FOR SELECT USING (auth.uid() = customer_id);

CREATE POLICY "Drivers can view assigned or pending trips" ON trips
  FOR SELECT USING (
    auth.uid() = driver_id OR 
    (status = 'pending' AND driver_id = auth.uid())
  );

CREATE POLICY "Customers can create trips" ON trips
  FOR INSERT WITH CHECK (auth.uid() = customer_id);

CREATE POLICY "Drivers can update assigned trips" ON trips
  FOR UPDATE USING (auth.uid() = driver_id);

CREATE POLICY "Customers can update their trips" ON trips
  FOR UPDATE USING (auth.uid() = customer_id);

-- ============================================
-- 3. ENABLE REALTIME (Run in Dashboard)
-- ============================================
-- ALTER PUBLICATION supabase_realtime ADD TABLE profiles;
-- ALTER PUBLICATION supabase_realtime ADD TABLE trips;
