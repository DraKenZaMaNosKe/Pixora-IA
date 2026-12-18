-- Security hardening for Supabase advisor findings reported 2026-09-07.
--
-- Important: PostgreSQL grants EXECUTE on new functions to PUBLIC by default.
-- Revoking only anon/authenticated is insufficient because both inherit PUBLIC.

begin;

-- ---------------------------------------------------------------------------
-- Admin and server-only views
-- ---------------------------------------------------------------------------

alter view public.admin_accounts             set (security_invoker = on);
alter view public.admin_anon_devices         set (security_invoker = on);
alter view public.v_credits_reconciliation   set (security_invoker = on);
alter view public.v_purchase_history         set (security_invoker = on);
alter view public.v_stats_divergence         set (security_invoker = on);
alter view public.v_subs_dashboard           set (security_invoker = on);
alter view public.v_subs_monthly             set (security_invoker = on);
alter view public.v_subs_mrr                 set (security_invoker = on);
alter view public.v_usage_reconciliation     set (security_invoker = on);

revoke all on table
  public.admin_accounts,
  public.admin_anon_devices,
  public.v_credits_reconciliation,
  public.v_purchase_history,
  public.v_stats_divergence,
  public.v_subs_dashboard,
  public.v_subs_monthly,
  public.v_subs_mrr,
  public.v_usage_reconciliation
from public, anon, authenticated;

grant select on table
  public.admin_accounts,
  public.admin_anon_devices,
  public.v_credits_reconciliation,
  public.v_purchase_history,
  public.v_stats_divergence,
  public.v_subs_dashboard,
  public.v_subs_monthly,
  public.v_subs_mrr,
  public.v_usage_reconciliation
to service_role;

-- ---------------------------------------------------------------------------
-- Admin/server-only SECURITY DEFINER functions
-- ---------------------------------------------------------------------------

revoke execute on function public.admin_usage_stats(integer) from public, anon, authenticated;
revoke execute on function public.admin_user_detail(text) from public, anon, authenticated;
revoke execute on function public.admin_wallpaper_audience(text, integer) from public, anon, authenticated;
revoke execute on function public.admin_wallpaper_installers(text, integer) from public, anon, authenticated;
revoke execute on function public.expire_stale_subscriptions() from public, anon, authenticated;
revoke execute on function public.refund_credits(uuid, integer, bigint) from public, anon, authenticated;
revoke execute on function public.refund_free_gen(uuid) from public, anon, authenticated;
revoke execute on function public.refund_subscription_gen(uuid) from public, anon, authenticated;
revoke execute on function public.resolve_report(uuid, text, text) from public, anon, authenticated;
revoke execute on function public.wp_ad_stats() from public, anon, authenticated;
revoke execute on function public.wp_recompute_trending() from public, anon, authenticated;
revoke execute on function public.wp_stats() from public, anon, authenticated;

grant execute on function public.admin_usage_stats(integer) to service_role;
grant execute on function public.admin_user_detail(text) to service_role;
grant execute on function public.admin_wallpaper_audience(text, integer) to service_role;
grant execute on function public.admin_wallpaper_installers(text, integer) to service_role;
grant execute on function public.expire_stale_subscriptions() to service_role;
grant execute on function public.refund_credits(uuid, integer, bigint) to service_role;
grant execute on function public.refund_free_gen(uuid) to service_role;
grant execute on function public.refund_subscription_gen(uuid) to service_role;
grant execute on function public.resolve_report(uuid, text, text) to service_role;
grant execute on function public.wp_ad_stats() to service_role;
grant execute on function public.wp_recompute_trending() to service_role;
grant execute on function public.wp_stats() to service_role;

-- Trigger helpers never need to be callable through PostgREST.
revoke execute on function public.handle_policy_update() from public, anon, authenticated;
revoke execute on function public.bump_updated_at() from public, anon, authenticated;
revoke execute on function public.set_updated_at() from public, anon, authenticated;
revoke execute on function public.wp_update_tsv() from public, anon, authenticated;
revoke execute on function public.ae_set_ts_minute() from public, anon, authenticated;
revoke execute on function public.we_set_ts_minute() from public, anon, authenticated;
revoke execute on function public.bump_app_strings_updated_at() from public, anon, authenticated;
revoke execute on function public.subs_expire_stale_before_insert() from public, anon, authenticated;
revoke execute on function public.log_subscription_event() from public, anon, authenticated;
revoke execute on function public.pixora_touch_updated_at() from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Immutable function name resolution
-- ---------------------------------------------------------------------------

alter function public.handle_policy_update() set search_path = public, pg_temp;
alter function public.increment_downloads(text) set search_path = public, pg_temp;
alter function public.bump_updated_at() set search_path = public, pg_temp;
alter function public.increment_views(text) set search_path = public, pg_temp;
alter function public.set_updated_at() set search_path = public, pg_temp;
alter function public.wp_update_tsv() set search_path = public, pg_temp;
alter function public.wp_storage_base() set search_path = public, pg_temp;
alter function public.ae_set_ts_minute() set search_path = public, pg_temp;
alter function public.we_set_ts_minute() set search_path = public, pg_temp;
alter function public.bump_app_strings_updated_at() set search_path = public, pg_temp;
alter function public.ad_rate_per_show(text) set search_path = public, pg_temp;
alter function public.increment_likes(text) set search_path = public, pg_temp;
alter function public.decrement_likes(text) set search_path = public, pg_temp;
alter function public.subs_expire_stale_before_insert() set search_path = public, pg_temp;
alter function public.log_subscription_event() set search_path = public, pg_temp;
alter function public.pixora_touch_updated_at() set search_path = public, pg_temp;

-- A public bucket already supports public object URLs. This policy only adds
-- directory listing through the Storage API and is not used by the AURA app.
drop policy if exists "aura-audio public read" on storage.objects;

commit;
