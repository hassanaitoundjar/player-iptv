import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import 'dart:ui';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  // Focus nodes for TV remote navigation
  final FocusNode _streamPanelFocus = FocusNode();
  final FocusNode _playerApiFocus = FocusNode();
  final FocusNode _m3uPortalFocus = FocusNode();
  final FocusNode _listPlaylistsFocus = FocusNode();
  
  int _selectedIndex = 0;
  
  @override
  void initState() {
    super.initState();
    
    // Force portrait orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    
    // Request focus on first option after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _streamPanelFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    // Dispose focus nodes
    _streamPanelFocus.dispose();
    _playerApiFocus.dispose();
    _m3uPortalFocus.dispose();
    _listPlaylistsFocus.dispose();
    
    // Restore orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  // Handle TV remote key events
  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      // Handle D-Pad navigation
      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        _moveFocusDown();
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        _moveFocusUp();
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
        _moveFocusLeft();
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
        _moveFocusRight();
        return KeyEventResult.handled;
      }
      // Handle Enter/Select button
      else if (event.logicalKey == LogicalKeyboardKey.select ||
          event.logicalKey == LogicalKeyboardKey.enter) {
        _handleSelection();
        return KeyEventResult.handled;
      }
      // Handle Back button
      else if (event.logicalKey == LogicalKeyboardKey.escape ||
          event.logicalKey == LogicalKeyboardKey.goBack) {
        SystemNavigator.pop();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _moveFocusDown() {
    setState(() {
      if (_selectedIndex < 3) {
        _selectedIndex++;
        _requestFocusForIndex(_selectedIndex);
      }
    });
  }

  void _moveFocusUp() {
    setState(() {
      if (_selectedIndex > 0) {
        _selectedIndex--;
        _requestFocusForIndex(_selectedIndex);
      }
    });
  }

  void _moveFocusLeft() {
    // In desktop mode, move between horizontal options
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth > 900 && _selectedIndex < 3) {
      setState(() {
        if (_selectedIndex > 0) {
          _selectedIndex--;
          _requestFocusForIndex(_selectedIndex);
        }
      });
    }
  }

  void _moveFocusRight() {
    // In desktop mode, move between horizontal options
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth > 900 && _selectedIndex < 2) {
      setState(() {
        _selectedIndex++;
        _requestFocusForIndex(_selectedIndex);
      });
    }
  }

  void _requestFocusForIndex(int index) {
    switch (index) {
      case 0:
        _streamPanelFocus.requestFocus();
        break;
      case 1:
        _playerApiFocus.requestFocus();
        break;
      case 2:
        _m3uPortalFocus.requestFocus();
        break;
      case 3:
        _listPlaylistsFocus.requestFocus();
        break;
    }
  }

  void _handleSelection() {
    switch (_selectedIndex) {
      case 0:
        Get.toNamed('/login', arguments: {'type': 'stream_panel'});
        break;
      case 1:
        Get.toNamed('/login', arguments: {'type': 'player_api'});
        break;
      case 2:
        Get.toNamed('/login', arguments: {'type': 'm3u_portal'});
        break;
      case 3:
        Get.toNamed('/user-list');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get screen size for responsive design
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isLargeScreen = screenWidth > 900;
    final isTablet = screenWidth > 600 && screenWidth <= 900;
    final isMobile = screenWidth <= 600;
    
    return Scaffold(
      body: Container(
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
            // Animated background
            _buildAnimatedBackground(),
            
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isLargeScreen ? 1200 : double.infinity,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 4.w : (isTablet ? 6.w : 40.0),
                      vertical: isMobile ? 2.h : (isTablet ? 3.h : 20.0),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Logo and Title
                        _buildHeader(context, isMobile, isTablet, isLargeScreen),
                        SizedBox(height: isMobile ? 3.h : (isTablet ? 4.h : 40.0)),
                        
                        // Login Options
                        if (isLargeScreen)
                          // Desktop/TV: Horizontal layout
                          _buildHorizontalOptions(context)
                        else
                          // Mobile/Tablet: Vertical layout
                          _buildVerticalOptions(context, isMobile, isTablet),
                        
                        SizedBox(height: isMobile ? 2.5.h : (isTablet ? 3.h : 30.0)),
                        
                        // List Playlists Button
                        _buildListPlaylistsButton(context, isMobile, isTablet),
                        
                        SizedBox(height: isMobile ? 2.h : (isTablet ? 2.5.h : 24.0)),
                        
                        // Terms of Use
                        _buildTermsText(context, isMobile, isTablet),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topRight,
          radius: 1.5,
          colors: [
            AppTheme.primaryGreen.withValues(alpha: 0.05),
            Colors.transparent,
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isMobile, bool isTablet, bool isLargeScreen) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 600;
    
    final logoSize = isMobile ? (isSmallScreen ? 32.0 : 36.0) : (isTablet ? 40.0 : 48.0);
    final titleSize = isMobile ? (isSmallScreen ? 24.sp : 28.sp).toDouble() : (isTablet ? 32.0 : 36.0);
    final subtitleSize = isMobile ? (isSmallScreen ? 12.sp : 13.sp).toDouble() : (isTablet ? 14.0 : 16.0);
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Logo - Hulu Style
        Container(
          padding: EdgeInsets.all(isMobile ? (isSmallScreen ? 12 : 14).toDouble() : 16.0),
          decoration: BoxDecoration(
            color: AppTheme.primaryGreen.withValues(alpha: 0.1),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppTheme.primaryGreen.withValues(alpha: 0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(
            Icons.play_circle_filled,
            size: logoSize,
            color: AppTheme.primaryGreen,
          ),
        ),
        SizedBox(height: isMobile ? (isSmallScreen ? 1.5.h : 2.h).toDouble() : 20.0),
        
        // App Name
        Text(
          AppConstants.appName,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: titleSize,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        SizedBox(height: isMobile ? (isSmallScreen ? 0.5.h : 0.8.h).toDouble() : 8.0),
        
        // Subtitle
        Text(
          'Premium IPTV Experience',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: subtitleSize,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildVerticalOptions(BuildContext context, bool isMobile, bool isTablet) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 600;
    final spacing = isMobile ? (isSmallScreen ? 2.h : 2.5.h).toDouble() : 20.0;
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildLoginOption(
          context: context,
          icon: FontAwesomeIcons.database,
          title: 'STREAM PANEL',
          subtitle: '(API Based)',
          color: const Color(0xFF6C63FF),
          isMobile: isMobile,
          isTablet: isTablet,
          focusNode: _streamPanelFocus,
          index: 0,
          onTap: () {
            Get.toNamed('/login', arguments: {'type': 'stream_panel'});
          },
        ),
        SizedBox(height: spacing),
        _buildLoginOption(
          context: context,
          icon: FontAwesomeIcons.play,
          title: 'PLAYER API',
          subtitle: '(Xtream Code API)',
          color: AppTheme.primaryGreen,
          isMobile: isMobile,
          isTablet: isTablet,
          focusNode: _playerApiFocus,
          index: 1,
          onTap: () {
            Get.toNamed('/login', arguments: {'type': 'player_api'});
          },
        ),
        SizedBox(height: spacing),
        _buildLoginOption(
          context: context,
          icon: FontAwesomeIcons.fileVideo,
          title: 'M3U PORTAL',
          subtitle: '(M3U File & URL)',
          color: const Color(0xFFFF6584),
          isMobile: isMobile,
          isTablet: isTablet,
          focusNode: _m3uPortalFocus,
          index: 2,
          onTap: () {
            Get.toNamed('/login', arguments: {'type': 'm3u_portal'});
          },
        ),
      ],
    );
  }

  Widget _buildHorizontalOptions(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: _buildLoginOption(
              context: context,
              icon: FontAwesomeIcons.database,
              title: 'STREAM PANEL',
              subtitle: '(API Based)',
              color: const Color(0xFF6C63FF),
              isMobile: false,
              isTablet: false,
              isDesktop: true,
              focusNode: _streamPanelFocus,
              index: 0,
              onTap: () {
                Get.toNamed('/login', arguments: {'type': 'stream_panel'});
              },
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: _buildLoginOption(
              context: context,
              icon: FontAwesomeIcons.play,
              title: 'PLAYER API',
              subtitle: '(Xtream Code API)',
              color: AppTheme.primaryGreen,
              isMobile: false,
              isTablet: false,
              isDesktop: true,
              focusNode: _playerApiFocus,
              index: 1,
              onTap: () {
                Get.toNamed('/login', arguments: {'type': 'player_api'});
              },
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: _buildLoginOption(
              context: context,
              icon: FontAwesomeIcons.fileVideo,
              title: 'M3U PORTAL',
              subtitle: '(M3U File & URL)',
              color: const Color(0xFFFF6584),
              isMobile: false,
              isTablet: false,
              isDesktop: true,
              focusNode: _m3uPortalFocus,
              index: 2,
              onTap: () {
                Get.toNamed('/login', arguments: {'type': 'm3u_portal'});
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginOption({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required bool isMobile,
    required FocusNode focusNode,
    required int index,
    bool isTablet = false,
    bool isDesktop = false,
    required VoidCallback onTap,
  }) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 600;
    
    final cardHeight = isMobile ? (isSmallScreen ? 14.h : 16.h) : (isTablet ? 18.h : (isDesktop ? 200.0 : 180.0));
    final iconSize = isMobile ? (isSmallScreen ? 7.w : 8.w) : (isTablet ? 6.w : (isDesktop ? 44.0 : 40.0));
    final titleFontSize = isMobile ? (isSmallScreen ? 15.sp : 16.sp) : (isTablet ? 14.sp : (isDesktop ? 18.0 : 16.0));
    final subtitleFontSize = isMobile ? (isSmallScreen ? 11.sp : 12.sp) : (isTablet ? 11.sp : (isDesktop ? 13.0 : 12.0));

    return Focus(
      focusNode: focusNode,
      onKeyEvent: _handleKeyEvent,
      onFocusChange: (hasFocus) {
        if (hasFocus) {
          setState(() {
            _selectedIndex = index;
          });
        }
      },
      child: Builder(
        builder: (context) {
          final isFocused = Focus.of(context).hasFocus;
          
          return AnimatedScale(
            scale: isFocused ? 1.05 : 1.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              focusColor: Colors.transparent,
              hoverColor: Colors.transparent,
              splashColor: color.withValues(alpha: 0.1),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: double.infinity,
                    height: cardHeight is num ? cardHeight.toDouble() : cardHeight,
                    decoration: BoxDecoration(
                      color: isFocused 
                          ? color.withValues(alpha: 0.2)
                          : AppTheme.surfaceDark.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isFocused 
                            ? color.withValues(alpha: 0.8)
                            : color.withValues(alpha: 0.3),
                        width: isFocused ? 3.0 : 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: isFocused ? 0.4 : 0.2),
                          blurRadius: isFocused ? 30 : 20,
                          spreadRadius: isFocused ? 5 : 2,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Icon
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: EdgeInsets.all(isMobile ? (isSmallScreen ? 2.w : 2.5.w) : (isTablet ? 2.w : 10.0)),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: isFocused ? 0.3 : 0.15),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: color.withValues(alpha: isFocused ? 0.8 : 0.4),
                              width: isFocused ? 2.5 : 2,
                            ),
                          ),
                          child: Icon(
                            icon,
                            size: iconSize is num ? iconSize.toDouble() : iconSize,
                            color: color,
                          ),
                        ),
                        SizedBox(height: isMobile ? (isSmallScreen ? 1.5.h : 2.h) : 16),
                        
                        // Title
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12.0),
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: isFocused ? FontWeight.w900 : FontWeight.bold,
                              fontSize: titleFontSize is num ? titleFontSize.toDouble() : titleFontSize,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        SizedBox(height: isMobile ? (isSmallScreen ? 0.4.h : 0.6.h) : 6),
                        
                        // Subtitle
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12.0),
                          child: Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: isFocused ? 0.9 : 0.7),
                              fontSize: subtitleFontSize is num ? subtitleFontSize.toDouble() : subtitleFontSize,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildListPlaylistsButton(BuildContext context, bool isMobile, bool isTablet) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 600;
    
    return Container(
      constraints: BoxConstraints(
        maxWidth: isMobile ? double.infinity : 400,
      ),
      margin: EdgeInsets.symmetric(horizontal: isMobile ? 4.w : 0),
      child: Focus(
        focusNode: _listPlaylistsFocus,
        onKeyEvent: _handleKeyEvent,
        onFocusChange: (hasFocus) {
          if (hasFocus) {
            setState(() {
              _selectedIndex = 3;
            });
          }
        },
        child: Builder(
          builder: (context) {
            final isFocused = Focus.of(context).hasFocus;
            
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: isMobile ? (isSmallScreen ? 5.h : 6.h) : 52,
              decoration: BoxDecoration(
                color: isFocused 
                    ? AppTheme.primaryGreen.withValues(alpha: 0.2)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isFocused 
                      ? AppTheme.primaryGreen.withValues(alpha: 0.8)
                      : Colors.white.withValues(alpha: 0.2),
                  width: isFocused ? 2.5 : 1.5,
                ),
                boxShadow: isFocused ? [
                  BoxShadow(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ] : null,
              ),
              child: ElevatedButton.icon(
                onPressed: () {
                  Get.toNamed('/user-list');
                },
                icon: Icon(
                  FontAwesomeIcons.list,
                  size: isMobile ? 16 : (isTablet ? 18 : 20),
                  color: isFocused 
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.9),
                ),
                label: Text(
                  'List Playlists',
                  style: TextStyle(
                    color: isFocused 
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.9),
                    fontWeight: isFocused ? FontWeight.bold : FontWeight.w600,
                    fontSize: isMobile ? (isSmallScreen ? 14.sp : 15.sp) : 16,
                    letterSpacing: 0.5,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTermsText(BuildContext context, bool isMobile, bool isTablet) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 600;
    
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isMobile ? 4.w : (isTablet ? 6.w : 40)),
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          text: 'By using this application, You must agree to ',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: isMobile ? (isSmallScreen ? 10.sp : 11.sp) : (isTablet ? 12 : 13),
            fontWeight: FontWeight.w400,
          ),
          children: [
            TextSpan(
              text: 'Terms of Use',
              style: TextStyle(
                color: AppTheme.primaryGreen,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
                decorationColor: AppTheme.primaryGreen,
              ),
            ),
            const TextSpan(text: '.'),
          ],
        ),
      ),
    );
  }
}