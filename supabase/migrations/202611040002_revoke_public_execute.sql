-- ============================================================
-- Security Advisor: Fix remaining function permissions & search_path
-- 1. get_category_counts: set locked search_path = ''
-- 2. Revoke EXECUTE from PUBLIC, anon, and authenticated on all
--    SECURITY DEFINER internal/trigger functions.
--    In PostgreSQL, revoking from 'anon' alone leaves permissions
--    inherited via 'PUBLIC'. We must revoke from 'PUBLIC' explicitly.
-- 3. Add an automated trigger on shops for seller applications
--    so admin notifications are handled safely at the DB level.
-- ============================================================


-- ============================================================
-- 1. FIX: get_category_counts search_path mutable
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_category_counts()
RETURNS TABLE (category text, count bigint)
LANGUAGE sql
SECURITY INVOKER
SET search_path = ''
AS $$
  SELECT category, count(*)
  FROM (
    SELECT category FROM public.quick_listings WHERE status = 'active' AND expires_at > now()
  ) all_items
  GROUP BY category;
$$;

REVOKE EXECUTE ON FUNCTION public.get_category_counts() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_category_counts() TO anon, authenticated;


-- ============================================================
-- 2. Database Trigger for New Seller Applications
--    Replaces client-side RPC call with a secure DB trigger.
-- ============================================================
CREATE OR REPLACE FUNCTION public.notify_admins_new_seller_application_trigger()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_applicant_name text;
BEGIN
  IF NEW.status = 'pending' THEN
    SELECT coalesce(name, 'A student') INTO v_applicant_name
    FROM public.profiles
    WHERE id = NEW.owner_id;

    INSERT INTO public.notifications (user_id, icon, title, body, type, link_to, is_unread)
    SELECT id, '🏪', 'New seller application',
           coalesce(v_applicant_name, 'A student') || ' submitted “' || coalesce(NEW.name, 'New shop') || '” for review.',
           'shop', '/admin', true
    FROM public.profiles
    WHERE is_admin = true;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_admins_new_seller_application ON public.shops;
CREATE TRIGGER trg_notify_admins_new_seller_application
  AFTER INSERT ON public.shops
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_admins_new_seller_application_trigger();


-- ============================================================
-- 3. REVOKE EXECUTE from PUBLIC, anon, authenticated on all
--    SECURITY DEFINER trigger and background functions.
--    (Triggers in Postgres do not require caller EXECUTE rights).
-- ============================================================

-- Cleanup job
REVOKE ALL ON FUNCTION public.cleanup_old_data() FROM PUBLIC, anon, authenticated;

-- Notifications & Triggers
REVOKE ALL ON FUNCTION public.notify_new_review() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_order_status_change() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_payment_proof() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_seller_new_order() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_service_booking() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.prevent_duplicate_listing_review() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.prevent_more_than_two_shop_reviews() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.protect_commission_field() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.refresh_shop_rating_after_review() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.rls_auto_enable() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.trigger_send_web_push() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.notify_admins_new_seller_application_trigger() FROM PUBLIC, anon, authenticated;

-- Push notification functions
REVOKE ALL ON FUNCTION public.send_push_notification() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.send_push_notification(uuid, text, text, text) FROM PUBLIC, anon, authenticated;

-- Legacy RPC function for seller notifications
REVOKE ALL ON FUNCTION public.notify_admins_new_seller_application(text, text) FROM PUBLIC, anon, authenticated;

-- Rating calculators (called by review triggers)
REVOKE ALL ON FUNCTION public.update_product_rating_from_reviews(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.update_service_rating_from_reviews(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.update_shop_rating_from_reviews(uuid) FROM PUBLIC, anon, authenticated;
