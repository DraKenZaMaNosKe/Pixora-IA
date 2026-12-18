-- Safe Supabase performance-advisor fixes.
-- These changes preserve policy semantics while avoiding per-row auth lookups,
-- and add covering indexes for foreign keys used by joins and cascades.

alter policy "Allow users to view their own profile"
  on public.profiles
  using ((select auth.uid()) = id);

alter policy "Allow users to update their own profile"
  on public.profiles
  using ((select auth.uid()) = id);

alter policy users_read_own_sub
  on public.user_subscriptions
  using ((select auth.uid()) = user_id);

alter policy users_read_own_queue
  on public.ia_generation_queue
  using ((select auth.uid()) = user_id);

alter policy authenticated_read_blocklist
  on public.moderation_blocklist
  using ((select auth.uid()) is not null);

alter policy "Allow users to update their own tianguis items"
  on public.tianguis_items
  using ((select auth.uid()) = user_id);

alter policy "Users manage own favorites"
  on public.user_favorites
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

alter policy "Users manage own downloads"
  on public.user_downloads
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

alter policy wallpapers_admin_insert
  on public.wallpapers
  with check (((select auth.jwt()) ->> 'role') = 'service_role');

alter policy wallpapers_admin_update
  on public.wallpapers
  using (((select auth.jwt()) ->> 'role') = 'service_role');

alter policy wallpapers_admin_delete
  on public.wallpapers
  using (((select auth.jwt()) ->> 'role') = 'service_role');

create index if not exists idx_ad_events_wallpaper_id
  on public.ad_events (wallpaper_id);

create index if not exists idx_app_events_user_id
  on public.app_events (user_id);

create index if not exists idx_service_tickets_user_id
  on public.service_tickets (user_id);

create index if not exists idx_subscription_events_subscription_id
  on public.subscription_events (subscription_id);

create index if not exists idx_tianguis_items_user_id
  on public.tianguis_items (user_id);
