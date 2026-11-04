-- ============================================================
-- 06. STORAGE BUCKETS & OBJECT POLICIES
-- Configures storage buckets, upload restrictions, and file access policies.
-- ============================================================

-- ------------------------------------------------------------
-- CREATE BUCKETS
-- ------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public)
VALUES
  ('avatars',             'avatars',             true),
  ('shop-logos',          'shop-logos',          true),
  ('shop-banners',        'shop-banners',        true),
  ('product-images',      'product-images',      true),
  ('service-images',      'service-images',      true),
  ('payment-proofs',      'payment-proofs',      true),
  ('payment-qr',          'payment-qr',          true),
  ('platform-qr',         'platform-qr',         true),
  ('promotion-receipts',  'promotion-receipts',  true),
  ('commission-receipts', 'commission-receipts', true)
ON CONFLICT (id) DO UPDATE SET public = true;


-- ------------------------------------------------------------
-- AVATARS (path: {user_id}/avatar-{ts}.{ext})
-- ------------------------------------------------------------
DROP POLICY IF EXISTS "Users upload own avatar" ON storage.objects;
CREATE POLICY "Users upload own avatar"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'avatars'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );

DROP POLICY IF EXISTS "Users update own avatar" ON storage.objects;
CREATE POLICY "Users update own avatar"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'avatars'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );


-- ------------------------------------------------------------
-- SHOP LOGOS & BANNERS (path: {shop_id}/...)
-- ------------------------------------------------------------
DROP POLICY IF EXISTS "Owners upload shop logo" ON storage.objects;
CREATE POLICY "Owners upload shop logo"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'shop-logos'
    AND EXISTS (SELECT 1 FROM public.shops WHERE id::text = (storage.foldername(name))[1] AND owner_id = auth.uid())
  );

DROP POLICY IF EXISTS "Owners update shop logo" ON storage.objects;
CREATE POLICY "Owners update shop logo"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'shop-logos'
    AND EXISTS (SELECT 1 FROM public.shops WHERE id::text = (storage.foldername(name))[1] AND owner_id = auth.uid())
  );

DROP POLICY IF EXISTS "Owners upload shop banner" ON storage.objects;
CREATE POLICY "Owners upload shop banner"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'shop-banners'
    AND EXISTS (SELECT 1 FROM public.shops WHERE id::text = (storage.foldername(name))[1] AND owner_id = auth.uid())
  );

DROP POLICY IF EXISTS "Owners update shop banner" ON storage.objects;
CREATE POLICY "Owners update shop banner"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'shop-banners'
    AND EXISTS (SELECT 1 FROM public.shops WHERE id::text = (storage.foldername(name))[1] AND owner_id = auth.uid())
  );


-- ------------------------------------------------------------
-- PRODUCT & SERVICE IMAGES (path: {shop_id}/...)
-- ------------------------------------------------------------
DROP POLICY IF EXISTS "Owners upload product image" ON storage.objects;
CREATE POLICY "Owners upload product image"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'product-images'
    AND EXISTS (SELECT 1 FROM public.shops WHERE id::text = (storage.foldername(name))[1] AND owner_id = auth.uid())
  );

DROP POLICY IF EXISTS "Owners update product image" ON storage.objects;
CREATE POLICY "Owners update product image"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'product-images'
    AND EXISTS (SELECT 1 FROM public.shops WHERE id::text = (storage.foldername(name))[1] AND owner_id = auth.uid())
  );

DROP POLICY IF EXISTS "Owners upload service image" ON storage.objects;
CREATE POLICY "Owners upload service image"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'service-images'
    AND EXISTS (SELECT 1 FROM public.shops WHERE id::text = (storage.foldername(name))[1] AND owner_id = auth.uid())
  );

DROP POLICY IF EXISTS "Owners update service image" ON storage.objects;
CREATE POLICY "Owners update service image"
  ON storage.objects FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'service-images'
    AND EXISTS (SELECT 1 FROM public.shops WHERE id::text = (storage.foldername(name))[1] AND owner_id = auth.uid())
  );


-- ------------------------------------------------------------
-- PAYMENT PROOFS (path: {buyer_id}/...)
-- ------------------------------------------------------------
DROP POLICY IF EXISTS "Buyers upload payment proofs" ON storage.objects;
CREATE POLICY "Buyers upload payment proofs"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'payment-proofs'
    AND auth.uid()::text = (storage.foldername(name))[1]
  );


-- ------------------------------------------------------------
-- PAYMENT QR & PLATFORM QR
-- ------------------------------------------------------------
DROP POLICY IF EXISTS "Owners upload payment QR" ON storage.objects;
CREATE POLICY "Owners upload payment QR"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'payment-qr'
    AND EXISTS (SELECT 1 FROM public.shops WHERE id::text = (storage.foldername(name))[1] AND owner_id = auth.uid())
  );

DROP POLICY IF EXISTS "Only admins can upload platform QR" ON storage.objects;
CREATE POLICY "Only admins can upload platform QR"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'platform-qr'
    AND EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = true)
  );


-- ------------------------------------------------------------
-- RECEIPTS (Commission & Promotion)
-- ------------------------------------------------------------
DROP POLICY IF EXISTS "Sellers upload commission receipt" ON storage.objects;
CREATE POLICY "Sellers upload commission receipt"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'commission-receipts'
    AND public.is_shop_owner((storage.foldername(name))[1])
  );

DROP POLICY IF EXISTS "Sellers upload promotion receipt" ON storage.objects;
CREATE POLICY "Sellers upload promotion receipt"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'promotion-receipts'
    AND auth.role() = 'authenticated'
  );

-- Note: Broad SELECT policies allowing directory listing of storage buckets
-- have been intentionally removed. Public buckets automatically serve file assets
-- via their direct URL without needing a permissive SELECT listing policy.
