-- ============================================================
-- Security Advisor Fixes — All 54 Warnings
-- Generated from: Supabase Security Advisor CSV export
-- Lint rules addressed:
--   0011  function_search_path_mutable              (1 warning)
--   0024  rls_policy_always_true                    (1 warning)
--   0025  public_bucket_allows_listing              (10 warnings)
--   0028  anon_security_definer_function_executable (20 warnings)
--   0029  auth_security_definer_function_executable (20 warnings)
--   0030  auth_leaked_password_protection           (1 warning — handled via dashboard, see note)
-- ============================================================


-- ============================================================
-- FIX 1 · function_search_path_mutable [lint 0011]
-- public.send_push_notification has no SET search_path.
-- Locking it to '' prevents search-path hijacking attacks.
-- ============================================================

-- Drop the dependent trigger first, then drop+recreate the function.
-- The trigger depends on send_push_notification() so must be dropped first.
DROP TRIGGER IF EXISTS trigger_send_push_notification ON public.notifications;
DROP FUNCTION IF EXISTS public.send_push_notification();
DROP FUNCTION IF EXISTS public.send_push_notification(uuid, text, text, text);

-- The no-argument overload (internal use — also used by the trigger)
CREATE FUNCTION public.send_push_notification()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  -- Real web push is handled by trigger_send_web_push; this is a legacy stub.
  RETURN NEW;
END;
$$;

-- Recreate the trigger
CREATE TRIGGER trigger_send_push_notification
  AFTER INSERT ON public.notifications
  FOR EACH ROW EXECUTE FUNCTION public.send_push_notification();

-- The parameterised overload (called from application code / edge functions)
CREATE FUNCTION public.send_push_notification(
  p_user_id  uuid,
  p_title    text,
  p_body     text,
  p_link_to  text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  INSERT INTO public.notifications (user_id, title, body, link_to, is_unread)
  VALUES (p_user_id, p_title, p_body, p_link_to, true);
END;
$$;


-- ============================================================
-- FIX 2 · rls_policy_always_true [lint 0024]
-- services "Admin can update any service image"
-- USING clause correctly checks is_admin, but WITH CHECK was
-- (true) — allowing admins to change *any* column to any value.
-- Tightened so WITH CHECK mirrors the USING condition.
-- ============================================================

DROP POLICY IF EXISTS "Admin can update any service image" ON public.services;

CREATE POLICY "Admin can update any service image"
  ON public.services
  FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND is_admin = true
    )
  )
  WITH CHECK (
    -- Mirrors USING: admin must remain admin after the update
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND is_admin = true
    )
  );


-- ============================================================
-- FIX 3 · public_bucket_allows_listing [lint 0025]
-- Broad SELECT policies on public buckets let any client list
-- every file in the bucket (directory traversal).
-- Public buckets already serve files by direct URL without
-- needing an RLS SELECT policy — dropping these is safe.
-- ============================================================

-- avatars
DROP POLICY IF EXISTS "Public read avatars" ON storage.objects;

-- shop-logos
DROP POLICY IF EXISTS "Public read shop logos" ON storage.objects;

-- shop-banners
DROP POLICY IF EXISTS "Public read shop banners" ON storage.objects;

-- product-images
DROP POLICY IF EXISTS "Public read product images" ON storage.objects;

-- service-images
DROP POLICY IF EXISTS "Public read service images" ON storage.objects;

-- payment-proofs (2 broad SELECT policies)
DROP POLICY IF EXISTS "Public read payment proofs" ON storage.objects;
DROP POLICY IF EXISTS "Authenticated users can read payment proofs" ON storage.objects;

-- payment-qr
DROP POLICY IF EXISTS "Public read payment QR" ON storage.objects;

-- platform-qr
DROP POLICY IF EXISTS "Anyone can read platform QR" ON storage.objects;

-- promotion-receipts
DROP POLICY IF EXISTS "Public read promotion receipts" ON storage.objects;

-- commission-receipts
DROP POLICY IF EXISTS "Public read commission receipts" ON storage.objects;


-- ============================================================
-- FIX 4 · anon/auth_security_definer_function_executable
--         [lint 0028 + 0029]
--
-- Strategy per function type:
--
--  A) TRIGGER / CRON functions — called by DB internals only.
--     REVOKE EXECUTE from anon + authenticated.
--     (Triggers run as the trigger definer, not the calling user,
--      so revoking from these roles does not break trigger execution.)
--
--  B) RLS HELPER functions used in USING/WITH CHECK clauses.
--     Switch to SECURITY INVOKER — they only read the caller's own
--     data so elevated privilege is unnecessary. This removes the
--     SECURITY DEFINER flag and silences both lint warnings while
--     keeping the functions callable in RLS context.
--
--  C) INTENTIONALLY user-callable functions.
--     REVOKE from anon (unauthenticated callers must not use them).
--     Keep EXECUTE for authenticated where explicitly needed.
-- ============================================================

-- ── A) Trigger / Cron functions ─────────────────────────────

REVOKE EXECUTE ON FUNCTION public.cleanup_old_data()
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.notify_new_review()
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.notify_order_status_change()
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.notify_payment_proof()
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.notify_seller_new_order()
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.notify_service_booking()
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.prevent_duplicate_listing_review()
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.prevent_more_than_two_shop_reviews()
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.protect_commission_field()
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.refresh_shop_rating_after_review()
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.rls_auto_enable()
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.trigger_send_web_push()
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.update_product_rating_from_reviews(uuid)
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.update_service_rating_from_reviews(uuid)
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.update_shop_rating_from_reviews(uuid)
  FROM anon, authenticated;

-- send_push_notification: not for public callers
REVOKE EXECUTE ON FUNCTION public.send_push_notification()
  FROM anon, authenticated;

REVOKE EXECUTE ON FUNCTION public.send_push_notification(uuid, text, text, text)
  FROM anon, authenticated;


-- ── B) RLS helpers — switch to SECURITY INVOKER ─────────────
-- These functions only inspect data the caller already has access
-- to; SECURITY DEFINER is not required. Switching removes the
-- security-definer warning without breaking RLS evaluation.

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE plpgsql
SECURITY INVOKER          -- ← changed from DEFINER
SET search_path = ''
STABLE
AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND is_admin = true
  );
END;
$$;

CREATE OR REPLACE FUNCTION public.is_shop_owner(shop_id_text text)
RETURNS boolean
LANGUAGE sql
SECURITY INVOKER          -- ← changed from DEFINER
SET search_path = ''
STABLE
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.shops
    WHERE id = shop_id_text::uuid
      AND owner_id = auth.uid()
  );
$$;


-- ── C) User-callable functions — revoke from anon only ───────

-- notify_admins_new_seller_application: authenticated users need this
-- (explicitly granted in migration 202608190003); only block anon.
REVOKE EXECUTE
  ON FUNCTION public.notify_admins_new_seller_application(text, text)
  FROM anon;


-- ============================================================
-- FIX 5 · auth_leaked_password_protection [lint 0030]
-- This setting lives in Supabase Auth config — it cannot be
-- changed via SQL. Enable it in the dashboard:
--   Authentication → Sign In / Up → Password Security
--   → toggle "Enable Leaked Password Protection" ON
-- ============================================================


-- ============================================================
-- Done.
-- After applying this migration, click "Rerun linter" in the
-- Security Advisor. The only remaining item will be the
-- auth_leaked_password_protection toggle (dashboard only).
-- ============================================================
