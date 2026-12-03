import 'package:flutter/foundation.dart';
import 'package:pic_grid/sharedpreference/sharedpreferences.dart';

/// Holds the locally cached subscription entitlement and temporary banner
/// visibility overrides.
class AdVisibilityService extends ValueNotifier<bool> {
  AdVisibilityService._() : super(false);

  static final AdVisibilityService instance = AdVisibilityService._();

  final ValueNotifier<bool> _bannerVisibleNotifier = ValueNotifier<bool>(true);
  int _bannerSuppressionCount = 0;

  bool get isSubscribed => value;

  bool get shouldShowBanner => !isSubscribed && _bannerSuppressionCount == 0;

  /// Notifies listeners whenever banner visibility changes (subscription status
  /// or temporary suppression such as while picking photos).
  ValueListenable<bool> get bannerVisibility => _bannerVisibleNotifier;

  @override
  set value(bool newValue) {
    super.value = newValue;
    _syncBannerVisibility();
  }

  Future<void> initialize() async {
    value = await SharedPreference.loadSubscriptionStatus();
  }

  /// Call after a purchase or restored entitlement has been verified.
  Future<void> setSubscribed(bool isSubscribed) async {
    await SharedPreference.saveSubscriptionStatus(isSubscribed);
    value = isSubscribed;
  }

  /// Temporarily hides the global bottom banner until [popBannerSuppression] is
  /// called.
  void pushBannerSuppression() {
    _bannerSuppressionCount++;
    _syncBannerVisibility();
  }

  /// Releases one temporary banner suppression requested by
  /// [pushBannerSuppression].
  void popBannerSuppression() {
    if (_bannerSuppressionCount > 0) {
      _bannerSuppressionCount--;
      _syncBannerVisibility();
    }
  }

  void _syncBannerVisibility() {
    _bannerVisibleNotifier.value = shouldShowBanner;
  }
}
