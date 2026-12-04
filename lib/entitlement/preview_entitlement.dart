/// Development switch for features that have been implemented.
///
/// This is not a purchase, a receipt, or a call to the original membership
/// API. No free-tier quota is encoded here: the original limits were not
/// recovered.
class PreviewEntitlement {
  const PreviewEntitlement();

  static const unlockAllImplementedPremiumFeatures = true;

  bool get premiumFeaturesAvailable => unlockAllImplementedPremiumFeatures;
}
