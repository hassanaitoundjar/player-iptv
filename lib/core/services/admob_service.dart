import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../constants/ad_constants.dart';
import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class AdMobService {
  static final AdMobService _instance = AdMobService._internal();
  factory AdMobService() => _instance;
  AdMobService._internal();

  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  bool _isInterstitialAdReady = false;
  bool _isRewardedAdReady = false;
  DateTime? _lastInterstitialAdShown;
  DateTime? _lastRewardedAdShown;
  int _interstitialLoadAttempts = 0;
  int _rewardedLoadAttempts = 0;

  // Initialize AdMob
  Future<void> initialize() async {
    // Only initialize on supported platforms (Android/iOS)
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }
    
    try {
      await MobileAds.instance.initialize();
      
      // Load first ads
      _loadInterstitialAd();
      _loadRewardedAd();
    } catch (e) {
    }
  }

  // ==================== INTERSTITIAL ADS ====================
  
  void _loadInterstitialAd() {
    // Only load ads on supported platforms
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }
    
    if (_interstitialLoadAttempts >= AdConstants.maxAdLoadAttempts) {
      return;
    }

    InterstitialAd.load(
      adUnitId: AdConstants.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          _interstitialAd = ad;
          _isInterstitialAdReady = true;
          _interstitialLoadAttempts = 0;
          
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (InterstitialAd ad) {
              ad.dispose();
              _interstitialAd = null;
              _isInterstitialAdReady = false;
              _lastInterstitialAdShown = DateTime.now();
              
              // Preload next ad after a delay
              Future.delayed(const Duration(seconds: 30), () {
                _loadInterstitialAd();
              });
            },
            onAdFailedToShowFullScreenContent: (InterstitialAd ad, AdError error) {
              ad.dispose();
              _interstitialAd = null;
              _isInterstitialAdReady = false;
              _loadInterstitialAd();
            },
            onAdShowedFullScreenContent: (InterstitialAd ad) {
            },
          );
          
        },
        onAdFailedToLoad: (LoadAdError error) {
          _interstitialLoadAttempts++;
          _isInterstitialAdReady = false;
          
          // Retry after delay
          Future.delayed(Duration(seconds: 5 * _interstitialLoadAttempts), () {
            _loadInterstitialAd();
          });
        },
      ),
    );
  }

  Future<bool> showInterstitialAd() async {
    // Check cooldown period
    if (_lastInterstitialAdShown != null) {
      final timeSinceLastAd = DateTime.now().difference(_lastInterstitialAdShown!);
      if (timeSinceLastAd.inSeconds < AdConstants.interstitialAdCooldown) {
        final remainingSeconds = AdConstants.interstitialAdCooldown - timeSinceLastAd.inSeconds;
        return false;
      }
    }

    if (!_isInterstitialAdReady || _interstitialAd == null) {
      // Try to load one
      _loadInterstitialAd();
      return false;
    }

    try {
      await _interstitialAd!.show();
      _lastInterstitialAdShown = DateTime.now();
      return true;
    } catch (e) {
      _isInterstitialAdReady = false;
      _loadInterstitialAd();
      return false;
    }
  }

  // ==================== REWARDED VIDEO ADS ====================
  
  void _loadRewardedAd() {
    // Only load ads on supported platforms
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }
    
    if (_rewardedLoadAttempts >= AdConstants.maxAdLoadAttempts) {
      return;
    }

    RewardedAd.load(
      adUnitId: AdConstants.rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (RewardedAd ad) {
          _rewardedAd = ad;
          _isRewardedAdReady = true;
          _rewardedLoadAttempts = 0;
          
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (RewardedAd ad) {
              ad.dispose();
              _rewardedAd = null;
              _isRewardedAdReady = false;
              _lastRewardedAdShown = DateTime.now();
              
              // Preload next ad after a delay
              Future.delayed(const Duration(seconds: 30), () {
                _loadRewardedAd();
              });
            },
            onAdFailedToShowFullScreenContent: (RewardedAd ad, AdError error) {
              ad.dispose();
              _rewardedAd = null;
              _isRewardedAdReady = false;
              _loadRewardedAd();
            },
            onAdShowedFullScreenContent: (RewardedAd ad) {
            },
          );
          
        },
        onAdFailedToLoad: (LoadAdError error) {
          _rewardedLoadAttempts++;
          _isRewardedAdReady = false;
          
          // Retry after delay
          Future.delayed(Duration(seconds: 5 * _rewardedLoadAttempts), () {
            _loadRewardedAd();
          });
        },
      ),
    );
  }

  Future<bool> showRewardedAd({
    required Function() onRewarded,
    Function(String? error)? onError,
  }) async {
    // Check cooldown period
    if (_lastRewardedAdShown != null) {
      final timeSinceLastAd = DateTime.now().difference(_lastRewardedAdShown!);
      if (timeSinceLastAd.inSeconds < AdConstants.rewardedAdCooldown) {
        final remainingSeconds = AdConstants.rewardedAdCooldown - timeSinceLastAd.inSeconds;
        if (onError != null) {
          onError('Please wait ${remainingSeconds}s before watching another ad');
        }
        return false;
      }
    }

    if (!_isRewardedAdReady || _rewardedAd == null) {
      if (onError != null) {
        onError('Ad is not ready. Please try again in a moment.');
      }
      // Try to load one
      _loadRewardedAd();
      return false;
    }

    try {
      _rewardedAd!.show(
        onUserEarnedReward: (ad, reward) {
          onRewarded();
        },
      );
      _lastRewardedAdShown = DateTime.now();
      return true;
    } catch (e) {
      _isRewardedAdReady = false;
      if (onError != null) {
        onError('Failed to show ad. Please try again.');
      }
      _loadRewardedAd();
      return false;
    }
  }

  // Check if rewarded ad is ready
  bool get isRewardedAdReady => _isRewardedAdReady;

  // Dispose ads when app closes
  void dispose() {
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    _interstitialAd = null;
    _rewardedAd = null;
    _isInterstitialAdReady = false;
    _isRewardedAdReady = false;
  }
}

