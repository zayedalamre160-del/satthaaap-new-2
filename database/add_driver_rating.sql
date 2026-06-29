-- Add rating columns to profiles
ALTER TABLE profiles 
ADD COLUMN IF NOT EXISTS average_rating NUMERIC(3, 1) DEFAULT 5.0,
ADD COLUMN IF NOT EXISTS rating_count INTEGER DEFAULT 0;

-- Function to update driver rating automatically
CREATE OR REPLACE FUNCTION update_driver_rating_on_change()
RETURNS TRIGGER AS $$
DECLARE
    _driver_id UUID;
    _stats RECORD;
BEGIN
    _driver_id := NEW.driver_id;

    -- Only proceed if rating is involved (insert with rating or update of rating)
    IF (TG_OP = 'UPDATE' AND OLD.customer_rating IS NOT DISTINCT FROM NEW.customer_rating) THEN
        RETURN NEW;
    END IF;

    IF _driver_id IS NULL THEN
        RETURN NEW;
    END IF;

    -- Calculate new stats
    SELECT 
        COUNT(*) as cnt,
        ROUND(AVG(customer_rating)::numeric, 1) as avg_rating
    INTO _stats
    FROM trips
    WHERE driver_id = _driver_id 
    AND customer_rating IS NOT NULL;

    -- Update profile
    UPDATE profiles
    SET 
        rating_count = COALESCE(_stats.cnt, 0),
        average_rating = COALESCE(_stats.avg_rating, 5.0)
    WHERE id = _driver_id;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create Trigger
DROP TRIGGER IF EXISTS trg_update_driver_rating ON trips;
CREATE TRIGGER trg_update_driver_rating
AFTER INSERT OR UPDATE OF customer_rating ON trips
FOR EACH ROW
EXECUTE FUNCTION update_driver_rating_on_change();
