-- ============================================================
-- 01. AUTH & PROFILES SCHEMA
-- Handles user profiles, role protection, and email domain restrictions.
-- ============================================================

-- ------------------------------------------------------------
-- PROFILES TABLE
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.profiles (
  id            UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  name          TEXT,
  email         TEXT,
  department    TEXT,
  year          TEXT,
  whatsapp      TEXT,
  avatar_url    TEXT,
  has_shop      BOOLEAN DEFAULT false,
  is_admin      BOOLEAN DEFAULT false,
  is_suspended  BOOLEAN DEFAULT false,
  payment_qr_url TEXT,
  bank_name      TEXT,
  account_name   TEXT,
  account_number TEXT,
  created_at    TIMESTAMPTZ DEFAULT now(),
  updated_at    TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Profiles: Public read (needed to view seller names, avatars, shop info)
DROP POLICY IF EXISTS "Public can view profiles" ON public.profiles;
CREATE POLICY "Public can view profiles"
  ON public.profiles FOR SELECT
  USING (true);

-- Profiles: Users update their own profile info
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
CREATE POLICY "Users can update own profile"  
  ON public.profiles FOR UPDATE
  TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Profiles: Admins can update/suspend any profile
DROP POLICY IF EXISTS "Admins can suspend users" ON public.profiles;
CREATE POLICY "Admins can suspend users"
  ON public.profiles FOR UPDATE
  TO authenticated
  USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.is_admin = true));


-- ------------------------------------------------------------
-- HELPER: is_admin()
-- Evaluates whether the currently signed-in user is an administrator.
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE plpgsql
SECURITY INVOKER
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


-- ------------------------------------------------------------
-- SECURITY TRIGGER: Enforce AIU Email Domain on auth.users
-- Hard-rejects non-AIU email addresses at the database engine level.
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.enforce_aiu_email_domain()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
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


-- ------------------------------------------------------------
-- SECURITY TRIGGER: Protect Admin Fields on public.profiles
-- Prevents regular students from promoting themselves to admin or unsuspending themselves.
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.protect_profile_admin_fields()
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
