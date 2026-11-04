-- ============================================================
-- 02. SHOPS & MARKETPLACE SCHEMA
-- Handles seller shops, products, services, quick listings, and categories.
-- ============================================================

-- ------------------------------------------------------------
-- CATEGORIES TABLE
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.categories (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name       TEXT NOT NULL UNIQUE,
  icon       TEXT,
  sort_order INT DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Categories are publicly readable"
  ON public.categories FOR SELECT USING (true);

CREATE POLICY "Only admins manage categories"
  ON public.categories FOR INSERT
  WITH CHECK (EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = true));

CREATE POLICY "Only admins update categories"
  ON public.categories FOR UPDATE
  USING (EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = true));

CREATE POLICY "Only admins delete categories"
  ON public.categories FOR DELETE
  USING (EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = true));


-- ------------------------------------------------------------
-- SHOPS TABLE
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.shops (
  id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id             UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name                 TEXT NOT NULL,
  slug                 TEXT UNIQUE NOT NULL,
  description          TEXT,
  shop_type            TEXT DEFAULT 'both' CHECK (shop_type IN ('product', 'service', 'both')),
  status               TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  rating               NUMERIC(3,2) DEFAULT 0,
  review_count         INT DEFAULT 0,
  logo_url             TEXT,
  banner_url           TEXT,
  payment_qr_url       TEXT,
  commission_per_order NUMERIC DEFAULT 0,
  deleted_at           TIMESTAMPTZ,
  created_at           TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE public.shops ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public can view approved active shops"
  ON public.shops FOR SELECT
  USING (status = 'approved' AND deleted_at IS NULL);

CREATE POLICY "Owners can view own shops"
  ON public.shops FOR SELECT
  TO authenticated
  USING (owner_id = auth.uid());

CREATE POLICY "Admins can view all shops"
  ON public.shops FOR SELECT
  TO authenticated
  USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.is_admin = true));

CREATE POLICY "Authenticated users can create shop applications"
  ON public.shops FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = owner_id AND status = 'pending');

CREATE POLICY "Owners can update own shops"
  ON public.shops FOR UPDATE
  TO authenticated
  USING (owner_id = auth.uid())
  WITH CHECK (owner_id = auth.uid());

CREATE POLICY "Admins can update all shops"
  ON public.shops FOR UPDATE
  TO authenticated
  USING (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.is_admin = true))
  WITH CHECK (EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = auth.uid() AND p.is_admin = true));


-- ------------------------------------------------------------
-- HELPER: is_shop_owner()
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.is_shop_owner(shop_id_text text)
RETURNS boolean
LANGUAGE sql
SECURITY INVOKER
SET search_path = ''
STABLE
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.shops
    WHERE id = shop_id_text::uuid
      AND owner_id = auth.uid()
  );
$$;


-- ------------------------------------------------------------
-- SECURITY TRIGGER: Protect Shop Critical Fields
-- Sellers cannot approve their own shop or alter platform commissions.
-- ------------------------------------------------------------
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

  IF NOT coalesce(v_caller_is_admin, false) THEN
    NEW.commission_per_order := OLD.commission_per_order;
    NEW.status               := OLD.status;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_protect_shop_critical_fields ON public.shops;
CREATE TRIGGER trg_protect_shop_critical_fields
  BEFORE UPDATE ON public.shops
  FOR EACH ROW
  EXECUTE FUNCTION public.protect_shop_critical_fields();


-- ------------------------------------------------------------
-- TRIGGER: Automated Admin Notification on New Shop Application
-- ------------------------------------------------------------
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


-- ------------------------------------------------------------
-- PRODUCTS TABLE
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.products (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shop_id        UUID NOT NULL REFERENCES public.shops(id) ON DELETE CASCADE,
  name           TEXT NOT NULL,
  description    TEXT,
  price          NUMERIC(10,2) NOT NULL CHECK (price >= 0),
  category       TEXT,
  images         TEXT[] DEFAULT '{}',
  rating         NUMERIC(3,2) DEFAULT 0,
  review_count   INT DEFAULT 0,
  promoted_until TIMESTAMPTZ,
  deleted_at     TIMESTAMPTZ,
  created_at     TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Products are publicly readable"
  ON public.products FOR SELECT
  USING (deleted_at IS NULL);

CREATE POLICY "Owners can insert own products"
  ON public.products FOR INSERT
  TO authenticated
  WITH CHECK (public.is_shop_owner(shop_id::text));

CREATE POLICY "Owners can update own products"
  ON public.products FOR UPDATE
  TO authenticated
  USING (public.is_shop_owner(shop_id::text))
  WITH CHECK (public.is_shop_owner(shop_id::text));

CREATE POLICY "Owners can delete own products"
  ON public.products FOR DELETE
  TO authenticated
  USING (public.is_shop_owner(shop_id::text));


-- ------------------------------------------------------------
-- SERVICES TABLE
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.services (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shop_id        UUID NOT NULL REFERENCES public.shops(id) ON DELETE CASCADE,
  name           TEXT NOT NULL,
  description    TEXT,
  price          NUMERIC(10,2) NOT NULL CHECK (price >= 0),
  category       TEXT,
  images         TEXT[] DEFAULT '{}',
  rating         NUMERIC(3,2) DEFAULT 0,
  review_count   INT DEFAULT 0,
  promoted_until TIMESTAMPTZ,
  deleted_at     TIMESTAMPTZ,
  created_at     TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE public.services ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Services are publicly readable"
  ON public.services FOR SELECT
  USING (deleted_at IS NULL);

CREATE POLICY "Owners can insert own services"
  ON public.services FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.shops
      WHERE id = shop_id AND owner_id = auth.uid()
    )
  );

CREATE POLICY "Owners can update own services"
  ON public.services FOR UPDATE
  TO authenticated
  USING (public.is_shop_owner(shop_id::text))
  WITH CHECK (public.is_shop_owner(shop_id::text));

CREATE POLICY "Admin can update any service image"
  ON public.services FOR UPDATE
  TO authenticated
  USING (EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = true))
  WITH CHECK (EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = true));

CREATE POLICY "Owners can delete own services"
  ON public.services FOR DELETE
  TO authenticated
  USING (public.is_shop_owner(shop_id::text));


-- ------------------------------------------------------------
-- QUICK LISTINGS TABLE (Casual student-to-student sales)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.quick_listings (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  seller_id       UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title           TEXT NOT NULL,
  description     TEXT,
  price           NUMERIC(10,2) NOT NULL CHECK (price >= 0),
  condition       TEXT NOT NULL DEFAULT 'good' CHECK (condition IN ('new','like_new','good','fair')),
  category        TEXT NOT NULL,
  images          TEXT[] NOT NULL DEFAULT '{}',
  pickup_location TEXT NOT NULL,
  status          TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active','sold','expired','removed')),
  expires_at      TIMESTAMPTZ NOT NULL DEFAULT now() + INTERVAL '30 days',
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.quick_listings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public can view active quick listings"
  ON public.quick_listings FOR SELECT
  USING (status = 'active' AND expires_at > now());

CREATE POLICY "Admins can view all quick listings"
  ON public.quick_listings FOR SELECT
  TO authenticated
  USING (EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = true));

CREATE POLICY "Auth users can create quick listings"
  ON public.quick_listings FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = seller_id);

CREATE POLICY "Sellers can update own quick listings"
  ON public.quick_listings FOR UPDATE
  TO authenticated
  USING (auth.uid() = seller_id);

CREATE POLICY "Sellers can delete own quick listings"
  ON public.quick_listings FOR DELETE
  TO authenticated
  USING (auth.uid() = seller_id);


-- ------------------------------------------------------------
-- LISTING VIEWS TABLE
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.listing_views (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  listing_type TEXT CHECK (listing_type IN ('product', 'service')),
  listing_id   UUID NOT NULL,
  shop_id      UUID REFERENCES public.shops(id) ON DELETE CASCADE,
  viewer_id    UUID REFERENCES public.profiles(id),
  created_at   TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE public.listing_views ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Anyone can log a view"
  ON public.listing_views FOR INSERT
  WITH CHECK (
    viewer_id IS NULL OR viewer_id = auth.uid()
  );

CREATE POLICY "Shop owners see own listing views"
  ON public.listing_views FOR SELECT
  TO authenticated
  USING (EXISTS (SELECT 1 FROM public.shops WHERE id = shop_id AND owner_id = auth.uid()));


-- ------------------------------------------------------------
-- FUNCTION: get_category_counts()
-- ------------------------------------------------------------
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
