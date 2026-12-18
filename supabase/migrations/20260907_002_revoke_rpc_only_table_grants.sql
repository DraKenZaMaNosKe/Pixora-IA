-- Defense in depth for tables intentionally accessed only through reviewed
-- RPCs or the server-side service role. RLS already blocks direct client rows;
-- removing broad table grants does not change the public RPC contract.

revoke all on table
  public.ad_events,
  public.alert_device_exclusions,
  public.app_events,
  public.billing_events,
  public.device_aliases,
  public.device_presence,
  public.new_user_alerts,
  public.subscription_events,
  public.subscription_products,
  public.usage_credits,
  public.usage_totals,
  public.user_terms_acceptance,
  public.wallpaper_events,
  public.wallpaper_reports
from anon, authenticated;
