-- هذا السكريبت سيقوم بالبحث عن أي نظام إشعارات (Trigger) يسبب مشكلة المشغل "driver_name"
-- وسيقوم بحذفه تلقائيًا لتتمكن من قبول الطلبات فوراً.

DO $$ 
DECLARE
    trigger_record RECORD;
    found_bad_trigger BOOLEAN := FALSE;
BEGIN
    FOR trigger_record IN 
        SELECT 
            t.tgname AS trigger_name,
            p.proname AS function_name,
            n.nspname AS schema_name
        FROM pg_trigger t
        JOIN pg_proc p ON t.tgfoid = p.oid
        JOIN pg_class c ON t.tgrelid = c.oid
        JOIN pg_namespace n ON p.pronamespace = n.oid
        WHERE c.relname = 'trips' AND p.prosrc ILIKE '%driver_name%'
    LOOP
        found_bad_trigger := TRUE;
        -- حذف التريجر من جدول الرحلات
        EXECUTE 'DROP TRIGGER IF EXISTS ' || quote_ident(trigger_record.trigger_name) || ' ON public.trips CASCADE';
        -- حذف الدالة المسببة للخطأ
        EXECUTE 'DROP FUNCTION IF EXISTS ' || quote_ident(trigger_record.schema_name) || '.' || quote_ident(trigger_record.function_name) || '() CASCADE';
        
        RAISE NOTICE '✅ تم إصلاح المشكلة! تم حذف التريجر: % والدالة: %', trigger_record.trigger_name, trigger_record.function_name;
    END LOOP;

    IF NOT found_bad_trigger THEN
        RAISE NOTICE '⚠️ لم يتم العثور على أي تريجر يحتوي على driver_name في جدول الرحلات. ربما تم حذفه مسبقاً.';
    END IF;
END $$;
