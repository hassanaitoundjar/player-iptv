import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/storage_helper.dart';
import '../../../../core/constants/app_constants.dart';
import 'dart:ui';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _setOrientation();
    _initializeAnimations();
    _checkLoginStatus();
  }

  void _setOrientation() {
    // Determine device type based on screen diagonal
    final data = MediaQueryData.fromView(WidgetsBinding.instance.platformDispatcher.views.first);
    final shortestSide = data.size.shortestSide;
    final longestSide = data.size.longestSide;
    final diagonal = (shortestSide * shortestSide + longestSide * longestSide);
    
    // Phone: < 600dp shortest side, Tablet/Laptop/TV: >= 600dp
    final isPhone = shortestSide < 600;
    
    if (isPhone) {
      // Force portrait on phones
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    } else {
      // Force landscape on tablets, laptops, and TVs
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _animationController.forward();
  }

  Future<void> _checkLoginStatus() async {
    await Future.delayed(const Duration(seconds: 3));
    
    if (!mounted) return;
    
    // Check if onboarding is completed
    if (!StorageHelper.isOnboardingCompleted()) {
      Get.offAllNamed('/onboarding');
      return;
    }
    
    if (StorageHelper.isLoggedIn()) {
      Get.offAllNamed('/home');
    } else {
      Get.offAllNamed('/menu');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    // Restore all orientations
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final responsive = _ResponsiveConfig.fromConstraints(constraints);
          
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.backgroundDark,
                  AppTheme.surfaceDark,
                  AppTheme.backgroundDark,
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
            child: Stack(
              children: [
                _buildAnimatedBackground(),
                SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: responsive.maxContentWidth,
                      ),
                      child: _buildContent(responsive),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildContent(_ResponsiveConfig config) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: child,
        );
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildLogo(config),
          SizedBox(height: config.logoSpacing),
          _buildTitle(config),
          SizedBox(height: config.titleSpacing),
          _buildSubtitle(config),
          SizedBox(height: config.loadingSpacing),
          _buildLoadingIndicator(config),
        ],
      ),
    );
  }

  Widget _buildLogo(_ResponsiveConfig config) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return ScaleTransition(
          scale: _scaleAnimation,
          child: child,
        );
      },
      child: Container(
        padding: EdgeInsets.all(config.logoPadding),
        decoration: BoxDecoration(
          color: AppTheme.primaryGreen.withValues(alpha: 0.1),
          shape: BoxShape.circle,
          border: Border.all(
            color: AppTheme.primaryGreen.withValues(alpha: 0.3),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryGreen.withValues(alpha: 0.3),
              blurRadius: 30,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Icon(
          Icons.play_circle_filled,
          size: config.logoSize,
          color: AppTheme.primaryGreen,
        ),
      ),
    );
  }

  Widget _buildTitle(_ResponsiveConfig config) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: config.horizontalPadding),
      child: Text(
        AppConstants.appName,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white,
          fontSize: config.titleSize,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
          height: 1.2,
        ),
      ),
    );
  }

  Widget _buildSubtitle(_ResponsiveConfig config) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: config.horizontalPadding * 1.5),
      child: Text(
        'Premium IPTV Streaming Experience',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.7),
          letterSpacing: 0.8,
          fontSize: config.subtitleSize,
          fontWeight: FontWeight.w500,
          height: 1.4,
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator(_ResponsiveConfig config) {
    return LoadingAnimationWidget.threeArchedCircle(
      color: AppTheme.primaryGreen,
      size: config.loadingSize,
    );
  }

  Widget _buildAnimatedBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topRight,
          radius: 1.5,
          colors: [
            AppTheme.primaryGreen.withValues(alpha: 0.08),
            Colors.transparent,
          ],
        ),
      ),
    );
  }
}

/// Responsive configuration class for better maintainability
class _ResponsiveConfig {
  final DeviceType deviceType;
  final double logoSize;
  final double logoPadding;
  final double titleSize;
  final double subtitleSize;
  final double loadingSize;
  final double logoSpacing;
  final double titleSpacing;
  final double loadingSpacing;
  final double horizontalPadding;
  final double maxContentWidth;

  _ResponsiveConfig({
    required this.deviceType,
    required this.logoSize,
    required this.logoPadding,
    required this.titleSize,
    required this.subtitleSize,
    required this.loadingSize,
    required this.logoSpacing,
    required this.titleSpacing,
    required this.loadingSpacing,
    required this.horizontalPadding,
    required this.maxContentWidth,
  });

  factory _ResponsiveConfig.fromConstraints(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final height = constraints.maxHeight;
    final shortestSide = width < height ? width : height;
    final longestSide = width > height ? width : height;
    final isPortrait = height > width;
    
    // Device type classification
    DeviceType deviceType;
    if (shortestSide < 600) {
      deviceType = DeviceType.phone;
    } else if (shortestSide < 900) {
      deviceType = DeviceType.tablet;
    } else if (shortestSide < 1200) {
      deviceType = DeviceType.laptop;
    } else {
      deviceType = DeviceType.tv;
    }

    // Responsive sizing based on device type
    switch (deviceType) {
      case DeviceType.phone:
        final isSmallPhone = height < 600;
        return _ResponsiveConfig(
          deviceType: deviceType,
          logoSize: isSmallPhone ? 48.0 : 56.0,
          logoPadding: isSmallPhone ? 16.0 : 18.0,
          titleSize: isSmallPhone ? 24.0 : 28.0,
          subtitleSize: isSmallPhone ? 12.0 : 14.0,
          loadingSize: isSmallPhone ? 40.0 : 48.0,
          logoSpacing: isSmallPhone ? height * 0.04 : height * 0.05,
          titleSpacing: isSmallPhone ? height * 0.02 : height * 0.025,
          loadingSpacing: isSmallPhone ? height * 0.08 : height * 0.1,
          horizontalPadding: width * 0.05,
          maxContentWidth: width * 0.9,
        );
      
      case DeviceType.tablet:
        return _ResponsiveConfig(
          deviceType: deviceType,
          logoSize: 72.0,
          logoPadding: 20.0,
          titleSize: 36.0,
          subtitleSize: 16.0,
          loadingSize: 56.0,
          logoSpacing: isPortrait ? height * 0.05 : height * 0.08,
          titleSpacing: isPortrait ? height * 0.025 : height * 0.04,
          loadingSpacing: isPortrait ? height * 0.1 : height * 0.12,
          horizontalPadding: width * 0.08,
          maxContentWidth: isPortrait ? width * 0.85 : 600.0,
        );
      
      case DeviceType.laptop:
        return _ResponsiveConfig(
          deviceType: deviceType,
          logoSize: 88.0,
          logoPadding: 24.0,
          titleSize: 44.0,
          subtitleSize: 18.0,
          loadingSize: 64.0,
          logoSpacing: height * 0.06,
          titleSpacing: height * 0.03,
          loadingSpacing: height * 0.12,
          horizontalPadding: width * 0.1,
          maxContentWidth: 700.0,
        );
      
      case DeviceType.tv:
        return _ResponsiveConfig(
          deviceType: deviceType,
          logoSize: 120.0,
          logoPadding: 32.0,
          titleSize: 56.0,
          subtitleSize: 22.0,
          loadingSize: 80.0,
          logoSpacing: height * 0.08,
          titleSpacing: height * 0.04,
          loadingSpacing: height * 0.15,
          horizontalPadding: width * 0.12,
          maxContentWidth: 900.0,
        );
    }
  }
}

enum DeviceType {
  phone,
  tablet,
  laptop,
  tv,
}