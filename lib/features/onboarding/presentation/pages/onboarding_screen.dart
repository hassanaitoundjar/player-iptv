import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../../core/exports/app_exports.dart';
import '../../../../core/utils/storage_helper.dart';
import '../../../../core/utils/responsive_helper.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingPage> _pages = [
    OnboardingPage(
      title: 'Welcome to ${AppConstants.appName}',
      description: 'Your premium IPTV streaming experience starts here. Enjoy live TV, movies, and series in one place.',
      icon: FontAwesomeIcons.tv,
      gradient: [
        AppTheme.primaryGreen,
        AppTheme.primaryGreen.withValues(alpha: 0.7),
      ],
    ),
    OnboardingPage(
      title: 'Live TV Channels',
      description: 'Watch your favorite live TV channels with EPG guide support. Browse by categories and find what you love.',
      icon: FontAwesomeIcons.satelliteDish,
      gradient: [
        AppTheme.primaryGreen.withValues(alpha: 0.8),
        AppTheme.primaryGreen.withValues(alpha: 0.5),
      ],
    ),
    OnboardingPage(
      title: 'Movies & Series',
      description: 'Access thousands of movies and TV series. Continue watching where you left off with resume playback.',
      icon: FontAwesomeIcons.clapperboard,
      gradient: [
        AppTheme.primaryGreen.withValues(alpha: 0.6),
        AppTheme.primaryGreen.withValues(alpha: 0.3),
      ],
    ),
    OnboardingPage(
      title: 'Smart Features',
      description: 'Favorites, continue watching, parental controls, and more. Customize your experience to your liking.',
      icon: FontAwesomeIcons.star,
      gradient: [
        AppTheme.primaryGreen.withValues(alpha: 0.7),
        AppTheme.primaryGreen.withValues(alpha: 0.4),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _setOrientation();
  }

  void _setOrientation() {
    final isPhone = ResponsiveHelper.isPhone(context);
    if (isPhone) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    } else {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _skipOnboarding() {
    _completeOnboarding();
  }

  Future<void> _completeOnboarding() async {
    await StorageHelper.setOnboardingCompleted(true);
    if (mounted) {
      if (StorageHelper.isLoggedIn()) {
        Get.offAllNamed('/home');
      } else {
        Get.offAllNamed('/menu');
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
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
    final isPhone = ResponsiveHelper.isPhone(context);
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.backgroundDark,
              AppTheme.backgroundDark.withValues(alpha: 0.95),
              AppTheme.surfaceDark,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Skip button
              if (!isPhone)
                Padding(
                  padding: EdgeInsets.all(ResponsiveHelper.getHorizontalPadding(context)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: _skipOnboarding,
                        child: Text(
                          'Skip',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: ResponsiveHelper.getFontSize(
                              context,
                              phone: 14.0,
                              tablet: 16.0,
                              laptop: 18.0,
                              tv: 20.0,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              
              // Page view
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() {
                      _currentPage = index;
                    });
                  },
                  itemCount: _pages.length,
                  itemBuilder: (context, index) {
                    return _buildPage(_pages[index], isPhone);
                  },
                ),
              ),
              
              // Page indicators
              _buildPageIndicators(isPhone),
              
              // Navigation buttons
              Padding(
                padding: EdgeInsets.all(ResponsiveHelper.getHorizontalPadding(context)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Back button
                    if (_currentPage > 0)
                      TextButton(
                        onPressed: () {
                          _pageController.previousPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              FontAwesomeIcons.arrowLeft,
                              size: ResponsiveHelper.getIconSize(
                                context,
                                phone: 16.0,
                                tablet: 18.0,
                                laptop: 20.0,
                                tv: 22.0,
                              ),
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                            SizedBox(width: ResponsiveHelper.getSpacing(context, phone: 8.0, tablet: 10.0, laptop: 12.0, tv: 14.0)),
                            Text(
                              'Back',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: ResponsiveHelper.getFontSize(
                                  context,
                                  phone: 14.0,
                                  tablet: 16.0,
                                  laptop: 18.0,
                                  tv: 20.0,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                    
                    // Next/Get Started button
                    ElevatedButton(
                      onPressed: _nextPage,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(
                          horizontal: ResponsiveHelper.getSpacing(context, phone: 24.0, tablet: 32.0, laptop: 40.0, tv: 48.0),
                          vertical: ResponsiveHelper.getSpacing(context, phone: 12.0, tablet: 16.0, laptop: 20.0, tv: 24.0),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            ResponsiveHelper.getValue(
                              context: context,
                              phone: 8.0,
                              tablet: 10.0,
                              laptop: 12.0,
                              tv: 14.0,
                            ),
                          ),
                        ),
                        elevation: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _currentPage == _pages.length - 1 ? 'Get Started' : 'Next',
                            style: TextStyle(
                              fontSize: ResponsiveHelper.getFontSize(
                                context,
                                phone: 14.0,
                                tablet: 16.0,
                                laptop: 18.0,
                                tv: 20.0,
                              ),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_currentPage < _pages.length - 1) ...[
                            SizedBox(width: ResponsiveHelper.getSpacing(context, phone: 8.0, tablet: 10.0, laptop: 12.0, tv: 14.0)),
                            Icon(
                              FontAwesomeIcons.arrowRight,
                              size: ResponsiveHelper.getIconSize(
                                context,
                                phone: 16.0,
                                tablet: 18.0,
                                laptop: 20.0,
                                tv: 22.0,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPage(OnboardingPage page, bool isPhone) {
    return Padding(
      padding: EdgeInsets.all(ResponsiveHelper.getHorizontalPadding(context)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon with gradient background
          Container(
            width: ResponsiveHelper.getValue(
              context: context,
              phone: 120.0,
              tablet: 160.0,
              laptop: 200.0,
              tv: 240.0,
            ),
            height: ResponsiveHelper.getValue(
              context: context,
              phone: 120.0,
              tablet: 160.0,
              laptop: 200.0,
              tv: 240.0,
            ),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: page.gradient,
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
              page.icon,
              size: ResponsiveHelper.getValue(
                context: context,
                phone: 60.0,
                tablet: 80.0,
                laptop: 100.0,
                tv: 120.0,
              ),
              color: Colors.white,
            ),
          ),
          
          SizedBox(height: ResponsiveHelper.getSpacing(context, phone: 40.0, tablet: 60.0, laptop: 80.0, tv: 100.0)),
          
          // Title
          Text(
            page.title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: ResponsiveHelper.getFontSize(
                context,
                phone: 24.0,
                tablet: 32.0,
                laptop: 40.0,
                tv: 48.0,
              ),
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          
          SizedBox(height: ResponsiveHelper.getSpacing(context, phone: 20.0, tablet: 30.0, laptop: 40.0, tv: 50.0)),
          
          // Description
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: ResponsiveHelper.getHorizontalPadding(context),
            ),
            child: Text(
              page.description,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: ResponsiveHelper.getFontSize(
                  context,
                  phone: 14.0,
                  tablet: 16.0,
                  laptop: 18.0,
                  tv: 20.0,
                ),
                color: Colors.white.withValues(alpha: 0.8),
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageIndicators(bool isPhone) {
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: ResponsiveHelper.getSpacing(context, phone: 20.0, tablet: 30.0, laptop: 40.0, tv: 50.0),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(
          _pages.length,
          (index) => AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: EdgeInsets.symmetric(
              horizontal: ResponsiveHelper.getSpacing(context, phone: 4.0, tablet: 6.0, laptop: 8.0, tv: 10.0),
            ),
            width: _currentPage == index
                ? ResponsiveHelper.getValue(context: context, phone: 24.0, tablet: 32.0, laptop: 40.0, tv: 48.0)
                : ResponsiveHelper.getValue(context: context, phone: 8.0, tablet: 10.0, laptop: 12.0, tv: 14.0),
            height: ResponsiveHelper.getValue(context: context, phone: 8.0, tablet: 10.0, laptop: 12.0, tv: 14.0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: _currentPage == index
                  ? AppTheme.primaryGreen
                  : Colors.white.withValues(alpha: 0.3),
            ),
          ),
        ),
      ),
    );
  }
}

class OnboardingPage {
  final String title;
  final String description;
  final IconData icon;
  final List<Color> gradient;

  OnboardingPage({
    required this.title,
    required this.description,
    required this.icon,
    required this.gradient,
  });
}

