-- ============================================================
-- Security Hardening: Database-Level Guardrails
-- 1. Restrict Auth signups to official AIU domains only
-- 2. Prevent Privilege Escalation on public.profiles (is_admin, is_suspended)
-- 3. Prevent Self-Approval on public.shops (status)
-- 4. Prevent Payment/Status Tampering on public.orders (buyers can't set 'paid')
-- ============================================================


-- ============================================================
-- 1. Enforce AIU Email Domains on auth.users
-- ============================================================
CREATE OR REPLACE FUNCTION public.enforce_aiu_email_domain()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  -- Check if the email ends with @aiu.edu.my or @student.aiu.edu.my
  IF NOT (
    NEW.email ILIKE '%@aiu.edu.my' OR
    NEW.email ILIKE '%@student.aiu.edu.my'
  ) THEN
    RAISE EXCEPTION 'Registration rejected: only AIU university email addresses (@aiu.edu.my, @student.aiu.edu.my) are allowed.';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_enforce_aiu_email_domain ON auth.users;
CREATE TRIGGER trg_enforce_aiu_email_domain
  BEFORE INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_aiu_email_domain();


-- ============================================================
-- 2. Prevent Privilege Escalation on public.profiles
--    Regular users can update their name, avatar, whatsapp, etc.,
--    but CANNOT promote themselves to is_admin or unsuspend themselves.
-- ============================================================
CREATE OR REPLACE FUNCTION public.protect_profile_admin_fields()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_is_admin boolean;
BEGIN
  -- Check if current authenticated user is an admin
  SELECT is_admin INTO v_caller_is_admin
  FROM public.profiles
  WHERE id = auth.uid();

  v_caller_is_admin := coalesce(v_caller_is_admin, false);

  -- If the caller is not an admin, they cannot touch is_admin or is_suspended
  IF NOT v_caller_is_admin THEN
    IF NEW.is_admin IS DISTINCT FROM OLD.is_admin THEN
      NEW.is_admin := OLD.is_admin;
    END IF;

    IF NEW.is_suspended IS DISTINCT FROM OLD.is_suspended THEN
      NEW.is_suspended := OLD.is_suspended;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_protect_profile_admin_fields ON public.profiles;
CREATE TRIGGER trg_protect_profile_admin_fields
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.protect_profile_admin_fields();


-- ============================================================
-- 3. Prevent Self-Approval on public.shops
--    Sellers cannot change their shop status (e.g. from pending/rejected to approved).
--    Only admins can approve, reject, or suspend a shop.
-- ============================================================
CREATE OR REPLACE FUNCTION public.protect_shop_critical_fields()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_is_admin boolean;
BEGIN
  SELECT is_admin INTO v_caller_is_admin
  FROM public.profiles
  WHERE id = auth.uid();

  v_caller_is_admin := coalesce(v_caller_is_admin, false);

  -- If non-admin is updating, lock critical administrative fields
  IF NOT v_caller_is_admin THEN
    NEW.commission_per_order := OLD.commission_per_order;
    NEW.status               := OLD.status;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS protect_commission_field_trigger ON public.shops;
DROP TRIGGER IF EXISTS trg_protect_shop_critical_fields ON public.shops;
CREATE TRIGGER trg_protect_shop_critical_fields
  BEFORE UPDATE ON public.shops
  FOR EACH ROW
  EXECUTE FUNCTION public.protect_shop_critical_fields();


-- ============================================================
-- 4. Prevent Payment & Order Status Tampering on public.orders
--    A buyer should only be able to upload payment proof or confirm payment intent.
--    A buyer CANNOT set payment_status = 'paid' or status = 'completed'.
--    Only the shop owner or admin can confirm received payment or complete orders.
-- ============================================================
CREATE OR REPLACE FUNCTION public.protect_order_tampering()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_is_admin boolean;
  v_caller_is_seller boolean;
BEGIN
  -- If caller is admin, allow update
  SELECT is_admin INTO v_caller_is_admin
  FROM public.profiles
  WHERE id = auth.uid();

  IF coalesce(v_caller_is_admin, false) THEN
    RETURN NEW;
  END IF;

  -- Check if caller is the seller/shop owner
  SELECT EXISTS (
    SELECT 1 FROM public.shops
    WHERE id = OLD.shop_id AND owner_id = auth.uid()
  ) INTO v_caller_is_seller;

  -- If caller is the buyer (not seller, not admin):
  IF auth.uid() = OLD.buyer_id AND NOT coalesce(v_caller_is_seller, false) THEN
    -- Buyer cannot change prices or totals
    NEW.total_price  := OLD.total_price;
    NEW.delivery_fee := OLD.delivery_fee;

    -- Buyer cannot mark their own order as 'paid'
    IF NEW.payment_status = 'paid' AND OLD.payment_status IS DISTINCT FROM 'paid' THEN
      NEW.payment_status := OLD.payment_status;
    END IF;

    -- Buyer cannot mark an order completed, delivered, or rejected
    IF NEW.status IN ('completed', 'delivered', 'rejected') AND OLD.status IS DISTINCT FROM NEW.status THEN
      NEW.status := OLD.status;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_protect_order_tampering ON public.orders;
CREATE TRIGGER trg_protect_order_tampering
  BEFORE UPDATE ON public.orders
  FOR EACH ROW
  EXECUTE FUNCTION public.protect_order_tampering();


-- Revoke public execution on newly created helper functions
REVOKE ALL ON FUNCTION public.enforce_aiu_email_domain() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.protect_profile_admin_fields() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.protect_shop_critical_fields() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.protect_order_tampering() FROM PUBLIC, anon, authenticated;
