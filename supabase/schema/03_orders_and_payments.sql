-- ============================================================
-- 03. ORDERS & PAYMENTS SCHEMA
-- Handles orders, order items, P2P QR payments, promotions, and platform settings.
-- ============================================================

-- ------------------------------------------------------------
-- PLATFORM SETTINGS (Singleton config)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.platform_settings (
  id             BOOLEAN PRIMARY KEY DEFAULT true CHECK (id = true),
  payment_qr_url TEXT,
  bank_name      TEXT,
  account_name   TEXT,
  account_number TEXT
);

ALTER TABLE public.platform_settings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Platform settings are publicly readable"
  ON public.platform_settings FOR SELECT USING (true);

CREATE POLICY "Only admins can update platform settings"
  ON public.platform_settings FOR UPDATE
  TO authenticated
  USING (EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = true));

CREATE POLICY "Only admins can insert platform settings"
  ON public.platform_settings FOR INSERT
  TO authenticated
  WITH CHECK (EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = true));


-- ------------------------------------------------------------
-- ORDERS TABLE
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.orders (
  id                          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_code                  TEXT,
  buyer_id                    UUID NOT NULL REFERENCES public.profiles(id),
  shop_id                     UUID REFERENCES public.shops(id),
  quick_listing_id            UUID REFERENCES public.quick_listings(id) ON DELETE SET NULL,
  type                        TEXT NOT NULL CHECK (type IN ('product', 'service', 'quick_sale')),
  status                      TEXT NOT NULL DEFAULT 'pending',
  payment_status              TEXT DEFAULT 'unpaid' CHECK (payment_status IN ('unpaid', 'paid', 'failed')),
  payment_method              TEXT DEFAULT 'qr_bank_transfer',
  payment_proof_url           TEXT,
  payment_confirmed_by        TEXT CHECK (payment_confirmed_by IN ('buyer', 'seller')),
  payment_confirmed_at        TIMESTAMPTZ,
  payment_timing              TEXT DEFAULT 'now' CHECK (payment_timing IN ('now', 'on_pickup')),
  payment_verified_by_seller  BOOLEAN DEFAULT false,
  total_price                 NUMERIC(10,2) NOT NULL,
  delivery_fee                NUMERIC(10,2) DEFAULT 0,
  booking_date                DATE,
  booking_time                TEXT,
  created_at                  TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Buyers see own orders"
  ON public.orders FOR SELECT
  TO authenticated
  USING (buyer_id = auth.uid());

CREATE POLICY "Shop owners see orders for their shop"
  ON public.orders FOR SELECT
  TO authenticated
  USING (EXISTS (SELECT 1 FROM public.shops s WHERE s.id = orders.shop_id AND s.owner_id = auth.uid()));

CREATE POLICY "Buyers can insert own orders"
  ON public.orders FOR INSERT
  TO authenticated
  WITH CHECK (buyer_id = auth.uid());

CREATE POLICY "Buyers can update own orders"
  ON public.orders FOR UPDATE
  TO authenticated
  USING (buyer_id = auth.uid())
  WITH CHECK (buyer_id = auth.uid());

CREATE POLICY "Shop owners can update own orders"
  ON public.orders FOR UPDATE
  TO authenticated
  USING (EXISTS (SELECT 1 FROM public.shops s WHERE s.id = orders.shop_id AND s.owner_id = auth.uid()))
  WITH CHECK (EXISTS (SELECT 1 FROM public.shops s WHERE s.id = orders.shop_id AND s.owner_id = auth.uid()));


-- ------------------------------------------------------------
-- ORDER ITEMS TABLE
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.order_items (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id   UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  product_id UUID REFERENCES public.products(id),
  service_id UUID REFERENCES public.services(id),
  name       TEXT NOT NULL,
  quantity   INT NOT NULL DEFAULT 1,
  price      NUMERIC(10,2) NOT NULL
);

ALTER TABLE public.order_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Order items readable by order buyer or shop owner"
  ON public.order_items FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.orders o
      LEFT JOIN public.shops s ON s.id = o.shop_id
      WHERE o.id = order_items.order_id
        AND (o.buyer_id = auth.uid() OR s.owner_id = auth.uid())
    )
  );

CREATE POLICY "Order items insertable by authenticated buyers"
  ON public.order_items FOR INSERT
  TO authenticated
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.orders o
      WHERE o.id = order_items.order_id
        AND o.buyer_id = auth.uid()
    )
  );


-- ------------------------------------------------------------
-- SECURITY TRIGGER: Prevent Order & Payment Tampering
-- ------------------------------------------------------------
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
  SELECT is_admin INTO v_caller_is_admin
  FROM public.profiles
  WHERE id = auth.uid();

  IF coalesce(v_caller_is_admin, false) THEN
    RETURN NEW;
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.shops
    WHERE id = OLD.shop_id AND owner_id = auth.uid()
  ) INTO v_caller_is_seller;

  -- If caller is buyer (not seller, not admin):
  IF auth.uid() = OLD.buyer_id AND NOT coalesce(v_caller_is_seller, false) THEN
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


-- ------------------------------------------------------------
-- TRIGGERS: Order Lifecycle Notifications
-- ------------------------------------------------------------

-- 1. Notify Seller on New Order
CREATE OR REPLACE FUNCTION public.notify_seller_new_order()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_seller_id uuid;
  v_buyer_name text;
  v_order_desc text;
BEGIN
  SELECT owner_id INTO v_seller_id FROM public.shops WHERE id = NEW.shop_id;
  SELECT coalesce(name, email, 'A buyer') INTO v_buyer_name FROM public.profiles WHERE id = NEW.buyer_id;

  IF v_seller_id IS NULL OR NEW.payment_method = 'qr_bank_transfer' THEN
    RETURN NEW;
  END IF;

  IF NEW.payment_method = 'cash_on_pickup' THEN
    v_order_desc := 'placed a Cash on Pickup order';
  ELSIF NEW.type = 'service' THEN
    v_order_desc := 'requested a Service Booking';
  ELSE
    v_order_desc := 'placed a new order';
  END IF;

  INSERT INTO public.notifications(user_id, icon, title, body, type, link_to, is_unread)
  VALUES (
    v_seller_id, '📦', 'New Order Received!',
    v_buyer_name || ' ' || v_order_desc || ' (' || coalesce(NEW.order_code, 'New') || ').',
    'order', '/seller/dashboard', true
  );

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_seller_new_order ON public.orders;
CREATE TRIGGER trg_notify_seller_new_order
  AFTER INSERT ON public.orders
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_seller_new_order();


-- 2. Notify Buyer on Order Status Change
CREATE OR REPLACE FUNCTION public.notify_order_status_change()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_status_label text;
BEGIN
  IF OLD.status IS NOT DISTINCT FROM NEW.status OR NEW.buyer_id IS NULL THEN
    RETURN NEW;
  END IF;

  IF auth.uid() = NEW.buyer_id THEN
    RETURN NEW;
  END IF;

  v_status_label := replace(initcap(NEW.status::text), '_', ' ');

  INSERT INTO public.notifications(user_id, icon, title, body, type, link_to, is_unread)
  VALUES (
    NEW.buyer_id,
    CASE WHEN NEW.status IN ('completed','delivered') THEN '✅' WHEN NEW.status IN ('cancelled','rejected') THEN '❌' ELSE '🚚' END,
    'Order status updated',
    'Your order ' || coalesce(NEW.order_code, '') || ' is now ' || v_status_label || '.',
    'order', '/orders', true
  );

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_order_status_change ON public.orders;
CREATE TRIGGER trg_notify_order_status_change
  AFTER UPDATE OF status ON public.orders
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_order_status_change();


-- 3. Notify Seller when Buyer Uploads Payment Proof
CREATE OR REPLACE FUNCTION public.notify_payment_proof()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_seller_id uuid;
BEGIN
  IF NEW.payment_proof_url IS NULL OR OLD.payment_proof_url IS NOT DISTINCT FROM NEW.payment_proof_url THEN
    RETURN NEW;
  END IF;

  SELECT owner_id INTO v_seller_id FROM public.shops WHERE id = NEW.shop_id;

  IF v_seller_id IS NOT NULL THEN
    INSERT INTO public.notifications(user_id, icon, title, body, type, link_to, is_unread)
    VALUES (
      v_seller_id, '🧾', 'Payment proof submitted',
      'A buyer submitted payment proof for order ' || coalesce(NEW.order_code, '') || '. Please verify the payment.',
      'order', '/seller/dashboard', true
    );
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_payment_proof ON public.orders;
CREATE TRIGGER trg_notify_payment_proof
  AFTER UPDATE OF payment_proof_url ON public.orders
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_payment_proof();


-- 4. Notify Seller on Service Booking Item
CREATE OR REPLACE FUNCTION public.notify_service_booking()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_seller_id uuid;
  v_buyer_name text;
  v_service_name text;
  v_booking_date date;
  v_booking_time text;
BEGIN
  IF NEW.service_id IS NULL THEN
    RETURN NEW;
  END IF;

  SELECT o.booking_date, o.booking_time::text INTO v_booking_date, v_booking_time FROM public.orders o WHERE o.id = NEW.order_id;
  SELECT s.owner_id INTO v_seller_id FROM public.shops s JOIN public.orders o ON o.shop_id = s.id WHERE o.id = NEW.order_id;
  SELECT coalesce(p.name, 'A buyer') INTO v_buyer_name FROM public.profiles p JOIN public.orders o ON o.buyer_id = p.id WHERE o.id = NEW.order_id;
  SELECT coalesce(s.name, NEW.name, 'Service') INTO v_service_name FROM public.order_items oi LEFT JOIN public.services s ON s.id = oi.service_id WHERE oi.id = NEW.id;

  IF v_seller_id IS NOT NULL THEN
    INSERT INTO public.notifications(user_id, icon, title, body, type, link_to, is_unread)
    VALUES (
      v_seller_id, '📅', 'New service booking',
      v_buyer_name || ' requested ' || v_service_name || ' for ' || coalesce(to_char(v_booking_date, 'DD Mon YYYY'), 'a date') || ' at ' || coalesce(v_booking_time, 'a time') || '.',
      'booking', '/seller/dashboard', true
    );
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_service_booking_item ON public.order_items;
CREATE TRIGGER trg_notify_service_booking_item
  AFTER INSERT ON public.order_items
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_service_booking();


-- ------------------------------------------------------------
-- COMMISSION SETTLEMENTS TABLE
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.commission_settlements (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shop_id          UUID REFERENCES public.shops(id) ON DELETE CASCADE,
  period_month     DATE NOT NULL,
  order_count      INT NOT NULL,
  amount_owed      NUMERIC(10,2) NOT NULL,
  receipt_url      TEXT,
  status           TEXT DEFAULT 'pending' CHECK (status IN ('pending','approved','rejected')),
  rejection_reason TEXT,
  submitted_at     TIMESTAMPTZ,
  reviewed_at      TIMESTAMPTZ,
  reviewed_by      UUID REFERENCES public.profiles(id),
  created_at       TIMESTAMPTZ DEFAULT now(),
  UNIQUE (shop_id, period_month)
);

ALTER TABLE public.commission_settlements ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Sellers can insert own settlements"
  ON public.commission_settlements FOR INSERT
  TO authenticated
  WITH CHECK (EXISTS (SELECT 1 FROM public.shops WHERE id = shop_id AND owner_id = auth.uid()));

CREATE POLICY "Sellers can view own settlements, admins view all"
  ON public.commission_settlements FOR SELECT
  TO authenticated
  USING (
    EXISTS (SELECT 1 FROM public.shops WHERE id = shop_id AND owner_id = auth.uid())
    OR EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = true)
  );

CREATE POLICY "Admins can update settlements"
  ON public.commission_settlements FOR UPDATE
  TO authenticated
  USING (EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = true));
