import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/admob_service.dart';
import '../../../../core/utils/storage_helper.dart';

class AppSidebar extends StatefulWidget {
  final int selectedIndex;
  final Function(int)? onItemSelected;
  final VoidCallback? onFocusRequested;
  final Function(VoidCallback)? focusCallbackSetter;

  const AppSidebar({
    super.key,
    this.selectedIndex = 0,
    this.onItemSelected,
    this.onFocusRequested,
    this.focusCallbackSetter,
  });

  @override
  State<AppSidebar> createState() => _AppSidebarState();
}

class _AppSidebarState extends State<AppSidebar> {
  final List<FocusNode> _navItemFocusNodes = [];
  final List<VoidCallback> _focusListeners = [];
  final FocusNode _keyboardListenerFocus = FocusNode();
  final ScrollController _scrollController = ScrollController();
  int _focusedIndex = 0;
  
  void requestFocusOnFirstItem() {
    if (_navItemFocusNodes.isNotEmpty) {
      final indexToFocus = widget.selectedIndex < _navItemFocusNodes.length 
          ? widget.selectedIndex 
          : 0;
      _navItemFocusNodes[indexToFocus].requestFocus();
      setState(() => _focusedIndex = indexToFocus);
      _scrollToItem(indexToFocus);
    }
  }
  
  void _scrollToItem(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        final itemHeight = 60.0; // Approximate height of each item
        final scrollPosition = index * itemHeight;
        _scrollController.animateTo(
          scrollPosition.clamp(0.0, _scrollController.position.maxScrollExtent),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
    }
    });
  }
  
  @override
  void initState() {
    super.initState();
    
    // Register focus callback with parent
    if (widget.focusCallbackSetter != null) {
      widget.focusCallbackSetter!(requestFocusOnFirstItem);
    }
    
    // Initialize focused index to selected index
    _focusedIndex = widget.selectedIndex;
    
    // Create focus nodes for each nav item (7 items total)
    for (int i = 0; i < 7; i++) {
      _navItemFocusNodes.add(FocusNode());
      
      // Create and store listener
      final listener = () {
        if (_navItemFocusNodes[i].hasFocus) {
          setState(() => _focusedIndex = i);
          _scrollToItem(i);
        }
      };
      _focusListeners.add(listener);
      _navItemFocusNodes[i].addListener(listener);
    }
    
    // Request focus on selected item after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final indexToFocus = widget.selectedIndex < _navItemFocusNodes.length 
          ? widget.selectedIndex 
          : 0;
      _navItemFocusNodes[indexToFocus].requestFocus();
      _focusedIndex = indexToFocus;
      _scrollToItem(indexToFocus);
    });
  }
  
  @override
  void didUpdateWidget(AppSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update focus when selectedIndex changes
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      final indexToFocus = widget.selectedIndex < _navItemFocusNodes.length 
          ? widget.selectedIndex 
          : 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _navItemFocusNodes[indexToFocus].requestFocus();
          setState(() => _focusedIndex = indexToFocus);
          _scrollToItem(indexToFocus);
        }
      });
    }
  }
  
  @override
  void dispose() {
    // Remove listeners and dispose focus nodes
    for (int i = 0; i < _navItemFocusNodes.length; i++) {
      _navItemFocusNodes[i].removeListener(_focusListeners[i]);
      _navItemFocusNodes[i].dispose();
    }
    _keyboardListenerFocus.dispose();
    _scrollController.dispose();
    super.dispose();
  }
  
  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        _moveFocusDown();
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        _moveFocusUp();
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.select ||
          event.logicalKey == LogicalKeyboardKey.enter) {
        _handleSelection();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }
  
  void _moveFocusDown() {
    if (_focusedIndex < _navItemFocusNodes.length - 1) {
      final nextIndex = _focusedIndex + 1;
      _navItemFocusNodes[nextIndex].requestFocus();
      setState(() => _focusedIndex = nextIndex);
      _scrollToItem(nextIndex);
    }
  }
  
  void _moveFocusUp() {
    if (_focusedIndex > 0) {
      final prevIndex = _focusedIndex - 1;
      _navItemFocusNodes[prevIndex].requestFocus();
      setState(() => _focusedIndex = prevIndex);
      _scrollToItem(prevIndex);
    }
  }
  
  void _handleSelection() {
    _handleNavigation(_focusedIndex);
    if (widget.onItemSelected != null) {
      widget.onItemSelected!(_focusedIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _keyboardListenerFocus,
      onKeyEvent: (event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            _moveFocusDown();
          } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            _moveFocusUp();
          } else if (event.logicalKey == LogicalKeyboardKey.select ||
              event.logicalKey == LogicalKeyboardKey.enter) {
            _handleSelection();
          }
        }
      },
      child: Container(
        width: 240,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.backgroundPurple.withValues(alpha: 0.95),
              AppTheme.surfaceDark.withValues(alpha: 0.98),
            ],
          ),
          border: Border(
            right: BorderSide(
              color: AppTheme.primaryPurple.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 20,
              spreadRadius: 0,
              offset: const Offset(4, 0),
            ),
          ],
        ),
        child: Column(
          children: [
            const SizedBox(height: 32),
            
            // Logo Section
            _buildLogoSection(),
            
            const SizedBox(height: 40),
            
            // Navigation Items
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
            _buildNavItem(FontAwesomeIcons.house, 'Home', 0),
                  const SizedBox(height: 8),
            _buildNavItem(FontAwesomeIcons.tv, 'Live TV', 1),
                  const SizedBox(height: 8),
            _buildNavItem(FontAwesomeIcons.film, 'Movies', 2),
                  const SizedBox(height: 8),
            _buildNavItem(FontAwesomeIcons.clapperboard, 'Series', 3),
                  const SizedBox(height: 8),
                  _buildNavItem(FontAwesomeIcons.circlePlay, 'Continue Watching', 4),
                  const SizedBox(height: 8),
            _buildNavItem(FontAwesomeIcons.heart, 'Favorites', 5),
                ],
              ),
            ),
            
            // Bottom Section
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: AppTheme.primaryPurple.withValues(alpha: 0.1),
                    width: 1,
                  ),
                ),
              ),
              child: _buildNavItem(FontAwesomeIcons.gear, 'Settings', 6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryPurple.withValues(alpha: 0.4),
            blurRadius: 20,
            spreadRadius: 0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.play_circle_filled,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'OPUS',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = widget.selectedIndex == index;
    final focusNode = _navItemFocusNodes[index];
    
    return Focus(
      focusNode: focusNode,
      onKeyEvent: _handleKeyEvent,
      skipTraversal: false,
      canRequestFocus: true,
      child: Builder(
        builder: (context) {
          final hasFocus = focusNode.hasFocus || _focusedIndex == index;
          final isActive = isSelected || hasFocus;
          
          return GestureDetector(
            onTap: () {
              focusNode.requestFocus();
              setState(() => _focusedIndex = index);
              _handleNavigation(index);
              if (widget.onItemSelected != null) {
                widget.onItemSelected!(index);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                gradient: isActive
                    ? LinearGradient(
                        colors: [
                          AppTheme.primaryPurple.withValues(alpha: 0.3),
                          AppTheme.secondaryOrange.withValues(alpha: 0.2),
                        ],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      )
                    : null,
                color: isActive ? null : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: isActive
                    ? Border.all(
                        color: AppTheme.primaryPurple.withValues(alpha: 0.5),
                        width: 1.5,
                      )
                    : null,
                boxShadow: isActive
                    ? [
                  BoxShadow(
                          color: AppTheme.primaryPurple.withValues(alpha: 0.4),
                          blurRadius: 16,
                          spreadRadius: 0,
                          offset: const Offset(0, 4),
                  ),
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isActive
                          ? Colors.white.withValues(alpha: 0.15)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: AnimatedScale(
                      scale: isActive ? 1.1 : 1.0,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                    child: Icon(
                      icon,
                        color: isActive
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.6),
                      size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                    label,
                      style: GoogleFonts.poppins(
                        color: isActive
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.7),
                        fontSize: 14,
                        fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  if (isSelected)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(left: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.accentPink,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.accentPink.withValues(alpha: 0.9),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _handleNavigation(int index) {
    switch (index) {
      case 0:
        // Home - use offAllNamed to clear stack or just go back if already on home
        if (Get.currentRoute == '/home') {
          // Already on home, do nothing
          return;
        } else {
          // Navigate to home and clear back stack
          Get.offAllNamed('/home');
        }
        break;
      case 1:
        if (Get.currentRoute != '/live-tv') {
          _showInterstitialAdIfNeeded(() => Get.toNamed('/live-tv'));
        }
        break;
      case 2:
        if (Get.currentRoute != '/movies') {
          _showInterstitialAdIfNeeded(() => Get.toNamed('/movies'));
        }
        break;
      case 3:
        if (Get.currentRoute != '/series') {
          _showInterstitialAdIfNeeded(() => Get.toNamed('/series'));
        }
        break;
      case 4:
        if (Get.currentRoute != '/continue-watching') {
          _showInterstitialAdIfNeeded(() => Get.toNamed('/continue-watching'));
        }
        break;
      case 5:
        if (Get.currentRoute != '/favorites') {
          _showInterstitialAdIfNeeded(() => Get.toNamed('/favorites'));
        }
        break;
      case 6:
        if (Get.currentRoute != '/settings') {
          Get.toNamed('/settings');
        }
        break;
      default:
        // Home - do nothing or navigate to home
        if (Get.currentRoute != '/home') {
          Get.offAllNamed('/home');
        }
        break;
    }
  }

  void _showInterstitialAdIfNeeded(VoidCallback onAdDismissed) {
    // Don't show ads if user has premium
    if (StorageHelper.isPremium()) {
      onAdDismissed();
      return;
    }
    
    // Show interstitial ad only sometimes (not too frequently)
    // This follows AdMob best practices - don't show ads on every navigation
    final shouldShowAd = DateTime.now().millisecondsSinceEpoch % 3 == 0; // 33% chance
    
    if (shouldShowAd) {
      AdMobService().showInterstitialAd().then((shown) {
        // Navigate regardless of whether ad was shown
        onAdDismissed();
      });
    } else {
      onAdDismissed();
    }
  }
}

