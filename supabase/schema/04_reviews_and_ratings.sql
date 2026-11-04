-- ============================================================
-- 04. REVIEWS & RATINGS SCHEMA
-- Handles reviews, rating recalculations, and review abuse prevention.
-- ============================================================

CREATE TABLE IF NOT EXISTS public.reviews (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  author_id    UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  shop_id      UUID NOT NULL REFERENCES public.shops(id) ON DELETE CASCADE,
  product_id   UUID REFERENCES public.products(id) ON DELETE SET NULL,
  service_id   UUID REFERENCES public.services(id) ON DELETE SET NULL,
  order_id     UUID REFERENCES public.orders(id) ON DELETE SET NULL,
  rating       INT NOT NULL CHECK (rating >= 1 AND rating <= 5),
  content      TEXT,
  created_at   TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Reviews are publicly readable"
  ON public.reviews FOR SELECT USING (true);

CREATE POLICY "Authenticated users can insert reviews"
  ON public.reviews FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = author_id);

CREATE POLICY "Users can delete own reviews"
  ON public.reviews FOR DELETE
  TO authenticated
  USING (auth.uid() = author_id);


-- ------------------------------------------------------------
-- ANTI-ABUSE TRIGGERS
-- ------------------------------------------------------------

-- 1. Prevent duplicate reviews per listing/order
CREATE OR REPLACE FUNCTION public.prevent_duplicate_listing_review()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF NEW.product_id IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.reviews
    WHERE author_id = NEW.author_id
      AND product_id = NEW.product_id
      AND id IS DISTINCT FROM NEW.id
  ) THEN
    RAISE EXCEPTION 'You have already reviewed this product.';
  END IF;

  IF NEW.service_id IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.reviews
    WHERE author_id = NEW.author_id
      AND service_id = NEW.service_id
      AND id IS DISTINCT FROM NEW.id
  ) THEN
    RAISE EXCEPTION 'You have already reviewed this service.';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_prevent_duplicate_listing_review ON public.reviews;
CREATE TRIGGER trg_prevent_duplicate_listing_review
  BEFORE INSERT ON public.reviews
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_duplicate_listing_review();


-- 2. Prevent more than 2 reviews per shop
CREATE OR REPLACE FUNCTION public.prevent_more_than_two_shop_reviews()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM public.reviews
  WHERE author_id = NEW.author_id
    AND shop_id = NEW.shop_id
    AND id IS DISTINCT FROM NEW.id;

  IF v_count >= 2 THEN
    RAISE EXCEPTION 'You cannot leave more than 2 reviews for the same shop.';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_prevent_more_than_two_shop_reviews ON public.reviews;
CREATE TRIGGER trg_prevent_more_than_two_shop_reviews
  BEFORE INSERT ON public.reviews
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_more_than_two_shop_reviews();


-- ------------------------------------------------------------
-- RATING UPDATE TRIGGERS
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.update_shop_rating_from_reviews(target_shop_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_avg numeric(3,2);
  v_count int;
BEGIN
  SELECT coalesce(round(avg(rating)::numeric, 2), 0), count(*)
  INTO v_avg, v_count
  FROM public.reviews
  WHERE shop_id = target_shop_id;

  UPDATE public.shops
  SET rating = v_avg, review_count = v_count
  WHERE id = target_shop_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.update_product_rating_from_reviews(target_product_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_avg numeric(3,2);
  v_count int;
BEGIN
  IF target_product_id IS NULL THEN RETURN; END IF;

  SELECT coalesce(round(avg(rating)::numeric, 2), 0), count(*)
  INTO v_avg, v_count
  FROM public.reviews
  WHERE product_id = target_product_id;

  UPDATE public.products
  SET rating = v_avg, review_count = v_count
  WHERE id = target_product_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.update_service_rating_from_reviews(target_service_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_avg numeric(3,2);
  v_count int;
BEGIN
  IF target_service_id IS NULL THEN RETURN; END IF;

  SELECT coalesce(round(avg(rating)::numeric, 2), 0), count(*)
  INTO v_avg, v_count
  FROM public.reviews
  WHERE service_id = target_service_id;

  UPDATE public.services
  SET rating = v_avg, review_count = v_count
  WHERE id = target_service_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.refresh_shop_rating_after_review()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    PERFORM public.update_shop_rating_from_reviews(OLD.shop_id);
    PERFORM public.update_product_rating_from_reviews(OLD.product_id);
    PERFORM public.update_service_rating_from_reviews(OLD.service_id);
    RETURN OLD;
  ELSE
    PERFORM public.update_shop_rating_from_reviews(NEW.shop_id);
    PERFORM public.update_product_rating_from_reviews(NEW.product_id);
    PERFORM public.update_service_rating_from_reviews(NEW.service_id);
    RETURN NEW;
  END IF;
END;
$$;

DROP TRIGGER IF EXISTS trg_refresh_shop_rating_after_review ON public.reviews;
CREATE TRIGGER trg_refresh_shop_rating_after_review
  AFTER INSERT OR UPDATE OR DELETE ON public.reviews
  FOR EACH ROW
  EXECUTE FUNCTION public.refresh_shop_rating_after_review();


-- ------------------------------------------------------------
-- TRIGGER: Notify Seller on New Review
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.notify_new_review()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_seller_id uuid;
  v_listing_name text;
  v_listing_type text;
BEGIN
  SELECT owner_id INTO v_seller_id FROM public.shops WHERE id = NEW.shop_id;

  IF NEW.product_id IS NOT NULL THEN
    v_listing_type := 'product';
    SELECT name INTO v_listing_name FROM public.products WHERE id = NEW.product_id;
  ELSIF NEW.service_id IS NOT NULL THEN
    v_listing_type := 'service';
    SELECT name INTO v_listing_name FROM public.services WHERE id = NEW.service_id;
  ELSE
    v_listing_type := 'listing';
    v_listing_name := 'your listing';
  END IF;

  IF v_seller_id IS NOT NULL THEN
    INSERT INTO public.notifications(user_id, icon, title, body, type, link_to, is_unread)
    VALUES (
      v_seller_id, '⭐', 'New ' || v_listing_type || ' review',
      'A buyer left a ' || NEW.rating || '-star review for ' || coalesce(v_listing_name, 'your listing') || '.',
      'review', '/seller/dashboard', true
    );
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_new_review ON public.reviews;
CREATE TRIGGER trg_notify_new_review
  AFTER INSERT ON public.reviews
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_new_review();
