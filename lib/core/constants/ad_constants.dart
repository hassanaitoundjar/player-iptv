class AdConstants {
  // Test Ad Unit IDs - Use these during development
  // Replace with your real ad unit IDs from AdMob console before production
  
  // Test Banner Ad Unit ID (works on all platforms)
  static const String testBannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';
  
  // Test Interstitial Ad Unit ID
  static const String testInterstitialAdUnitId = 'ca-app-pub-3940256099942544/1033173712';
  
  // Test Rewarded Video Ad Unit ID
  static const String testRewardedAdUnitId = 'ca-app-pub-3940256099942544/5224354917';
  
  // Production Ad Unit IDs - Replace these with your actual AdMob ad unit IDs
  // TODO: Get these from AdMob console: https://apps.admob.com/
  static const String productionBannerAdUnitId = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';
  static const String productionInterstitialAdUnitId = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';
  static const String productionRewardedAdUnitId = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';
  
  // Use test ads during development, production in release builds
  static const bool isTesting = true; // Set to false in production
  
  // Get ad unit IDs based on build mode
  static String get bannerAdUnitId => isTesting ? testBannerAdUnitId : productionBannerAdUnitId;
  static String get interstitialAdUnitId => isTesting ? testInterstitialAdUnitId : productionInterstitialAdUnitId;
  static String get rewardedAdUnitId => isTesting ? testRewardedAdUnitId : productionRewardedAdUnitId;
  
  // Ad cooldown periods (in seconds) - prevent showing ads too frequently
  static const int interstitialAdCooldown = 180; // 3 minutes between interstitial ads
  static const int rewardedAdCooldown = 60; // 1 minute between rewarded ads
  
  // Maximum ad attempts before giving up
  static const int maxAdLoadAttempts = 3;
}

