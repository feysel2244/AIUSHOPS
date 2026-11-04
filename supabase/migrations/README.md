# Supabase Migrations Directory

> **Important:** This directory contains the chronological migration history for the project. Supabase CLI tracks each migration file in the remote database's `supabase_migrations.schema_migrations` table by its timestamp prefix. **Do not rename or delete existing migration files**, as doing so will desync the CLI tracker.
>
> 💡 **For a clean, organized view of the full database architecture**, see [`supabase/schema/`](../schema/):
> - `01_auth_and_profiles.sql` — Auth triggers, university email domain enforcement, user profiles & admin protection.
> - `02_shops_and_marketplace.sql` — Categories, shops, products, services, quick listings & listing views.
> - `03_orders_and_payments.sql` — Orders, items, P2P payments, anti-tampering triggers & commissions.
> - `04_reviews_and_ratings.sql` — Reviews, anti-spam guards, and automatic rating calculators.
> - `05_notifications_and_cron.sql` — User notifications, preferences, web push & automated cleanup cron.
> - `06_storage_buckets.sql` — Storage buckets & upload security policies.

---

## Migration History

| Timestamp | File Name | Description |
|---|---|---|
| `202608150001` | `202608150001_billplz_payments.sql` | Billplz payment gateway table & product promotion timestamps |
| `202608150002` | `202608150002_storage_buckets.sql` | Initial storage buckets (`avatars`, `shop-logos`, `product-images`, etc.) |
| `202608150003` | `202608150003_p2p_payments.sql` | P2P QR bank transfer payment flows & platform settings singleton |
| `202608150004` | `202608150004_final_fixes.sql` | Categories table, `platform-qr` bucket, `is_suspended` column & listing views |
| `202608170001` | `202608170001_storage_upload_policy_fixes.sql` | Storage upload RLS policies and `is_shop_owner()` helper function |
| `202608170002` | `202608170002_review_rating_limits.sql` | Shop & product rating recalculation triggers; 2-review limit per shop |
| `202608170003` | `202608170003_commission_tracking.sql` | Per-order commission rate tracking & monthly settlement receipts |
| `202608180001` | `202608180001_notifications_realtime.sql` | Notifications table schema, RLS policies, and Realtime publication |
| `202608190001` | `202608190001_editable_announcement.sql` | Admin editable announcement banner configuration |
| `202608190002` | `202608190002_seller_listing_delete.sql` | Delete policies for seller marketplace products and services |
| `202608190003` | `202608190003_final_marketplace_fixes.sql` | Shop deactivation, buyer payment proofs bucket, and seller notifications |
| `202608250001` | `202608250001_review_per_listing.sql` | Restrict reviews to 1 review per product/service |
| `202608250002` | `202608250002_complete_notifications.sql` | Notification preferences, web push subscriptions & booking notifications |
| `202608250003` | `202608250003_public_review_read.sql` | Public read access for customer reviews |
| `202608270001` | `202608270001_push_notification_trigger.sql` | `pg_net` trigger to call `send-web-push` edge function |
| `202608270002` | `202608270002_seller_new_order_notification.sql` | Automatic seller notifications when cash or service orders are placed |
| `202608270003` | `202608270003_drop_service_availability_check.sql` | Remove deprecated service availability constraint |
| `202608270004` | `202608270004_drop_orders_status_check.sql` | Remove legacy order status constraints |
| `202608270005` | `202608270005_notify_pending_buyer_approval.sql` | Notification trigger for pending buyer approvals |
| `202608270006` | `202608270006_automated_cleanup.sql` | Hourly `pg_cron` job cleaning notifications & old payment proofs |
| `202609220001` | `202609220001_quick_sell.sql` | Quick Sell feature: student-to-student casual listings |
| `202609220002` | `202609220002_profile_payment_fields.sql` | Bank details and QR payment URLs on user profiles |
| `202609230001` | `202609230001_category_counts.sql` | Function returning item counts per category |
| `202609240001` | `202609240001_update_orders_type_check.sql` | Support `quick_sale` order type in order constraint |
| `202609240002` | `202609240002_order_items_nullable_product.sql` | Allow nullable `product_id` for quick-sell order items |
| `202611040001` | `202611040001_security_advisor_fixes.sql` | Security Advisor patch: bucket listing fixes, search paths, and function permissions |
| `202611040002` | `202611040002_revoke_public_execute.sql` | Security patch: Revoke `PUBLIC` execute on all 17 internal & trigger functions |
| `202611040003` | `202611040003_security_hardening.sql` | Database guardrails: AIU email domain enforcement, admin protection, and order tamper prevention |

---

## How to Apply Future Changes

1. Create a new migration file with a fresh timestamp:
   ```bash
   supabase migration new your_feature_name
   ```
2. Write your SQL statements.
3. Push changes to the remote database:
   ```bash
   supabase db push
   ```
