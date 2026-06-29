-- Add columns to trips table for live tracking
ALTER TABLE trips
ADD COLUMN IF NOT EXISTS driver_current_lat DOUBLE PRECISION,
ADD COLUMN IF NOT EXISTS driver_current_lng DOUBLE PRECISION,
ADD COLUMN IF NOT EXISTS driver_heading DOUBLE PRECISION;

-- Comment to describe columns
COMMENT ON COLUMN trips.driver_current_lat IS 'Current latitude of the driver during the trip (Live Tracking)';
COMMENT ON COLUMN trips.driver_current_lng IS 'Current longitude of the driver during the trip (Live Tracking)';
COMMENT ON COLUMN trips.driver_heading IS 'Current heading (direction) of the driver in degrees';

-- Create a function to update driver location bypassing RLS if needed, or simply allow drivers to update their own trips
-- First, let's update the existing RLS policy for trips to ensure drivers can update these new fields
-- Since we already have an update policy for drivers, it should cover these new columns if it's broad enough.
-- However, just to be safe and ensure fast updates, we can create a dedicated RPC for location updates.

CREATE OR REPLACE FUNCTION update_driver_location(
    p_trip_id UUID,
    p_driver_id UUID,
    p_lat DOUBLE PRECISION,
    p_lng DOUBLE PRECISION,
    p_heading DOUBLE PRECISION
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    -- Verify the trip belongs to this driver and is active
    UPDATE trips
    SET 
        driver_current_lat = p_lat,
        driver_current_lng = p_lng,
        driver_heading = p_heading,
        updated_at = NOW()
    WHERE 
        id = p_trip_id 
        AND driver_id = p_driver_id
        AND status IN ('accepted', 'paid', 'enRoutePickup', 'arrivedPickup', 'lifted', 'liftedConfirmed', 'enRouteDropoff', 'arrivedDropoff', 'vehicleDropped');
END;
$$;
