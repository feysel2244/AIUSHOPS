-- ============================================================
-- 05. NOTIFICATIONS & BACKGROUND AUTOMATION SCHEMA
-- Handles user notifications, preferences, web push, and automated cleanup cron.
-- ============================================================

-- ------------------------------------------------------------
-- NOTIFICATIONS TABLE
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.notifications (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  icon       TEXT DEFAULT '🔔',
  title      TEXT NOT NULL,
  body       TEXT NOT NULL,
  type       TEXT NOT NULL DEFAULT 'system',
  link_to    TEXT,
  is_unread  BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can read own notifications"
  ON public.notifications FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can update own notifications"
  ON public.notifications FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Authenticated users can create notifications"
  ON public.notifications FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() IS NOT NULL);


-- ------------------------------------------------------------
-- NOTIFICATION PREFERENCES TABLE
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.notification_preferences (
  user_id               UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  order_updates         BOOLEAN NOT NULL DEFAULT true,
  bookings              BOOLEAN NOT NULL DEFAULT true,
  reviews               BOOLEAN NOT NULL DEFAULT true,
  promotions            BOOLEAN NOT NULL DEFAULT false,
  shop_updates          BOOLEAN NOT NULL DEFAULT true,
  browser_notifications BOOLEAN NOT NULL DEFAULT true,
  sound                 BOOLEAN NOT NULL DEFAULT true,
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.notification_preferences ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can read own notification preferences"
  ON public.notification_preferences FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own notification preferences"
  ON public.notification_preferences FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own notification preferences"
  ON public.notification_preferences FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);


-- ------------------------------------------------------------
-- PUSH SUBSCRIPTIONS TABLE (Web Push API)
-- ------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.push_subscriptions (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  endpoint   TEXT NOT NULL UNIQUE,
  p256dh     TEXT NOT NULL,
  auth       TEXT NOT NULL,
  user_agent TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE public.push_subscriptions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can read own push subscriptions"
  ON public.push_subscriptions FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own push subscriptions"
  ON public.push_subscriptions FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own push subscriptions"
  ON public.push_subscriptions FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete own push subscriptions"
  ON public.push_subscriptions FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);


-- ------------------------------------------------------------
-- TRIGGER: Web Push Delivery on Notification Insert
-- Calls the Supabase Edge Function asynchronously via pg_net.
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.trigger_send_web_push()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, net
AS $$
BEGIN
  PERFORM net.http_post(
    url     := 'https://ilqexfieqqktafjimvqo.supabase.co/functions/v1/send-web-push',
    body    := jsonb_build_object(
      'record', jsonb_build_object(
        'id',      NEW.id,
        'user_id', NEW.user_id,
        'title',   NEW.title,
        'body',    NEW.body,
        'type',    NEW.type,
        'link_to', NEW.link_to,
        'icon',    NEW.icon
      )
    ),
    headers := jsonb_build_object(
      'Content-Type',  'application/json',
      'Authorization', 'Bearer sb_publishable_OEKz1puusdoPzqIhs7Zxug_nt8uprcP'
    )
  );
  RETURN NEW;
EXCEPTION
  WHEN OTHERS THEN
    -- Never block notification creation if push notification fails
    RAISE WARNING 'Push trigger failed: %', sqlerrm;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_send_web_push ON public.notifications;
CREATE TRIGGER trg_send_web_push
  AFTER INSERT ON public.notifications
  FOR EACH ROW
  EXECUTE FUNCTION public.trigger_send_web_push();


-- ------------------------------------------------------------
-- AUTOMATED DATA CLEANUP & CRON JOB
-- Deletes old notifications (> 1 day) and expired payment proofs.
-- ------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.cleanup_old_data()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  order_record record;
  object_path  text;
BEGIN
  -- 1. Delete notifications older than 1 day
  DELETE FROM public.notifications
  WHERE created_at < now() - INTERVAL '1 day';

  -- 2. Delete payment receipts for approved orders older than 1 day
  FOR order_record IN
    SELECT id, payment_proof_url
    FROM public.orders
    WHERE payment_status = 'paid'
      AND payment_confirmed_at < now() - INTERVAL '1 day'
      AND payment_proof_url IS NOT NULL
  LOOP
    object_path := substring(order_record.payment_proof_url FROM '/payment-proofs/(.*)$');

    IF object_path IS NOT NULL THEN
      DELETE FROM storage.objects
      WHERE bucket_id = 'payment-proofs' AND name = object_path;
    END IF;

    UPDATE public.orders
    SET payment_proof_url = NULL
    WHERE id = order_record.id;
  END LOOP;
END;
$$;

-- Schedule job via pg_cron
CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA extensions;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'cleanup_old_data_job') THEN
    PERFORM cron.unschedule('cleanup_old_data_job');
  END IF;
END $$;

SELECT cron.schedule(
  'cleanup_old_data_job',
  '0 * * * *',
  $$ SELECT public.cleanup_old_data(); $$
);
