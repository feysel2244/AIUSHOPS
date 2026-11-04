
-- Function already exists in the live DB; this is a no-op re-apply guard.
CREATE OR REPLACE FUNCTION get_category_counts()
RETURNS TABLE (category text, count bigint)
LANGUAGE sql
AS $$
  SELECT category, count(*)
  FROM (
    SELECT category FROM public.quick_listings WHERE status = 'active' AND expires_at > now()
  ) all_items
  GROUP BY category;
$$;

