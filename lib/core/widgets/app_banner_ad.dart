import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import '../constants/ad_constants.dart';
import '../theme/app_theme.dart';

class AppBannerAd extends StatefulWidget {
  final AdSize? adSize;
  final EdgeInsets? margin;
  
  const AppBannerAd({
    super.key,
    this.adSize,
    this.margin,
  });

  @override
  State<AppBannerAd> createState() => _AppBannerAdState();
}

class _AppBannerAdState extends State<AppBannerAd> {
  BannerAd? _bannerAd;
  bool _isAdReady = false;
  bool _isAdFailed = false;

  @override
  void initState() {
    super.initState();
    // Only load ads on supported platforms (Android/iOS)
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      _loadBannerAd();
    }
  }

  void _loadBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: AdConstants.bannerAdUnitId,
      size: widget.adSize ?? AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) {
            setState(() {
              _isAdReady = true;
              _isAdFailed = false;
            });
          }
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (mounted) {
            setState(() {
              _isAdReady = false;
              _isAdFailed = true;
            });
          }
        },
        onAdOpened: (_) {
        },
        onAdClosed: (_) {
        },
      ),
    );

    _bannerAd?.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isAdFailed) {
      // Don't show anything if ad fails - better UX
      return const SizedBox.shrink();
    }

    if (!_isAdReady || _bannerAd == null) {
      // Don't show loading indicator - better UX
      return const SizedBox.shrink();
    }

    return Container(
      margin: widget.margin ?? const EdgeInsets.only(bottom: 8),
      alignment: Alignment.center,
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(8),
      ),
      child: AdWidget(ad: _bannerAd!),
    );
  }
}

