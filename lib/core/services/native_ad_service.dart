import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ad_service.dart';

/// Native ad manager — separate from [AdService] because native ads have a
/// fundamentally different lifecycle:
///   - Multiple ads alive simultaneously (one per carousel slot)
///   - Each ad owned by the widget that displays it (disposed on widget unmount)
///   - No full-screen takeover, no watchdog, no interstitial state machine
///
/// No preloading: a [NativeAdCard] requests an ad the first time its slot is
/// built. When the slot scrolls off screen, a loaded ad is parked here
/// ([park]) under the slot's key and handed back when the slot is built
/// again ([takeParked]), instead of being disposed and requested anew.
/// Before 2026-12-15 every scroll back and forth spent a new request; the
/// carousel's small cacheExtent unmounts ad cards often.
///
/// An ad is only ever owned by one card at a time: [takeParked] removes it
/// from the map, so the same ad can never be in two AdWidgets at once.
///
/// Sub bypass + debug disable both honored by checking [AdService] flags at
/// request time.
class NativeAdService {
  NativeAdService._();
  static final instance = NativeAdService._();

  /// Google's reserved test native ad unit ID for Android. Returns predictable
  /// test creatives + never charges advertisers + never risks suspension on
  /// accidental taps. Production replaces this with the real unit ID.
  static const _testAdUnitIdAndroid = 'ca-app-pub-3940256099942544/2247696110';

  /// Production native ad unit ID (Pixora_Native_Carrusel, created 2026-07-14
  /// for the Play Store launch). Release builds use this; debug builds still
  /// fall back to the test unit via [_adUnitId] (kDebugMode guard).
  static const _prodAdUnitIdAndroid = 'ca-app-pub-6734758230109098/9644077378';

  String get _adUnitId {
    // Debug builds and any non-production track use the test unit. Production
    // unit only serves when the master switch is on (AdService.useProductionAds).
    if (kDebugMode ||
        !AdService.useProductionAds ||
        _prodAdUnitIdAndroid.isEmpty) {
      return _testAdUnitIdAndroid;
    }
    return _prodAdUnitIdAndroid;
  }

  /// True when native ads are globally disabled (debug flag or premium sub).
  /// Mirror of AdService's gating — keep them in sync.
  bool get isDisabled => AdService.adsDisabledForUser;

  /// Loaded ads whose slot is off screen, by slot key, oldest parked first.
  final Map<String, ({NativeAd ad, DateTime loadedAt})> _parked = {};

  /// Few on purpose: each parked ad keeps a native view in memory, and the
  /// carousel already had OOM trouble on mid-range Samsungs.
  static const int _maxParked = 4;

  /// Google stops counting a loaded ad's impression after one hour; drop it
  /// a few minutes early and request a new one instead.
  static const Duration _parkedTtl = Duration(minutes: 55);

  bool _isFresh(DateTime loadedAt) =>
      DateTime.now().difference(loadedAt) < _parkedTtl;

  /// Takes the parked ad for [slotKey] if a fresh one exists. The caller then
  /// owns it: it must [park] it again or dispose it.
  ({NativeAd ad, DateTime loadedAt})? takeParked(String slotKey) {
    final parked = _parked.remove(slotKey);
    if (parked == null) return null;
    if (isDisabled || !_isFresh(parked.loadedAt)) {
      parked.ad.dispose();
      if (isDisabled) _disposeAllParked();
      return null;
    }
    return parked;
  }

  /// Keeps a loaded [ad] for [slotKey] so the slot can reuse it. Disposes it
  /// instead when ads are disabled or it is past its TTL, and evicts the
  /// oldest parked ads beyond [_maxParked].
  void park(String slotKey, NativeAd ad, DateTime loadedAt) {
    if (isDisabled) {
      ad.dispose();
      _disposeAllParked();
      return;
    }
    if (!_isFresh(loadedAt)) {
      ad.dispose();
      return;
    }
    _parked.remove(slotKey)?.ad.dispose();
    _parked[slotKey] = (ad: ad, loadedAt: loadedAt);
    while (_parked.length > _maxParked) {
      _parked.remove(_parked.keys.first)!.ad.dispose();
    }
  }

  void _disposeAllParked() {
    for (final parked in _parked.values) {
      parked.ad.dispose();
    }
    _parked.clear();
  }

  /// Build a NativeAd ready to load. Caller is responsible for `.load()` then
  /// `.dispose()` (or [park]). The [onLoaded] / [onFailed] callbacks fire
  /// from the SDK.
  NativeAd buildAd({
    required VoidCallback onLoaded,
    required void Function(LoadAdError) onFailed,
  }) {
    return NativeAd(
      adUnitId: _adUnitId,
      listener: NativeAdListener(
        onAdLoaded: (_) => onLoaded(),
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          onFailed(error);
        },
      ),
      request: const AdRequest(),
      // Google template — Pixora-themed (gold + dark) so it blends with the
      // app's design language without needing a native Android factory.
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.medium,
        mainBackgroundColor: const Color(0xFF0E0E13),
        cornerRadius: 14.0,
        callToActionTextStyle: NativeTemplateTextStyle(
          textColor: const Color(0xFF0E0E13),
          backgroundColor: const Color(0xFFE6B655),
          style: NativeTemplateFontStyle.bold,
          size: 13.0,
        ),
        primaryTextStyle: NativeTemplateTextStyle(
          textColor: const Color(0xFFE6B655),
          backgroundColor: const Color(0x00000000),
          style: NativeTemplateFontStyle.bold,
          size: 14.0,
        ),
        secondaryTextStyle: NativeTemplateTextStyle(
          textColor: const Color(0xFFD0D0D0),
          backgroundColor: const Color(0x00000000),
          style: NativeTemplateFontStyle.normal,
          size: 12.0,
        ),
        tertiaryTextStyle: NativeTemplateTextStyle(
          textColor: const Color(0xFFA0A0A0),
          backgroundColor: const Color(0x00000000),
          style: NativeTemplateFontStyle.italic,
          size: 11.0,
        ),
      ),
    );
  }
}
