import '../../../../core/exports/app_exports.dart';
import '../../../../core/widgets/pin_entry_dialog.dart';
import '../../../../core/utils/network_monitor.dart';

class SettingsGridItem {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback action;

  SettingsGridItem({
    required this.title,
    required this.icon,
    required this.color,
    required this.action,
  });
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  UserProfileModel? _activeProfile;
  bool _isRefreshing = false;
  String? _expireDate;
  bool _isLoadingExpireDate = false;
  String? _maxConnections;
  bool _isLoadingMaxConnections = false;
  bool _parentalControlEnabled = false;
  bool _hasParentalPin = false;

  // Subtitle settings
  int _subtitleColor = 0xFFFFFFFF;
  double _subtitleSize = 24.0;

  // Remote control navigation
  final FocusNode _keyboardFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  int _focusedGridIndex = 0;
  bool _isBackButtonFocused = false;
  static const int _gridRows = 5; // Updated to 5 rows to accommodate 13 items

  int _getGridColumns(BuildContext context) {
    return ResponsiveHelper.getGridColumns(
      context,
      phone: 2,
      tablet: 3,
      laptop: 4,
      tv: 5,
    );
  }

  int _getTotalGridItems(BuildContext context) {
    return _getGridColumns(context) * _gridRows;
  }

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _loadAccountInfo();
    _loadParentalControlState();
    _loadSubtitleSettings();
  }

  void _loadParentalControlState() {
    setState(() {
      _parentalControlEnabled = StorageHelper.getParentalControl();
      _hasParentalPin = StorageHelper.getParentalPin() != null &&
          StorageHelper.getParentalPin()!.isNotEmpty;
    });
  }

  void _loadSubtitleSettings() {
    setState(() {
      _subtitleColor = StorageHelper.getSubtitleColor();
      _subtitleSize = StorageHelper.getSubtitleSize();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Set orientation after dependencies are available
    _setOrientation();
  }

  void _setOrientation() {
    // On Linux desktop, don't force orientation - allow all orientations
    if (Platform.isLinux) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
      return;
    }

    final mediaQuery = MediaQuery.of(context);
    final shortestSide = mediaQuery.size.shortestSide;
    final isPhone = shortestSide < 600;

    if (isPhone) {
      // Force portrait on phones
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    } else {
      // Landscape on larger screens
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  bool _isPhone(BuildContext context) {
    return ResponsiveHelper.isPhone(context);
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    _scrollController.dispose();
    // Restore all orientations
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  // Remote control navigation
  void _handleRemoteNavigation(RawKeyEvent event) {
    if (event is! RawKeyDownEvent) return;

    final key = event.logicalKey;

    if (_isBackButtonFocused) {
      if (key == LogicalKeyboardKey.select ||
          key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.arrowRight) {
        Get.back();
      } else if (key == LogicalKeyboardKey.arrowDown) {
        setState(() {
          _isBackButtonFocused = false;
          _focusedGridIndex = 0;
        });
      } else if (key == LogicalKeyboardKey.escape ||
          key == LogicalKeyboardKey.goBack) {
        Get.back();
      }
      return;
    }

    // Navigation through grid items
    final columns = _getGridColumns(context);
    final totalItems = _getTotalGridItems(context);

    if (key == LogicalKeyboardKey.arrowUp) {
      if (_focusedGridIndex < columns) {
        setState(() {
          _isBackButtonFocused = true;
        });
      } else {
        setState(() {
          final columns = _getGridColumns(context);
          final totalItems = _getTotalGridItems(context);
          _focusedGridIndex =
              (_focusedGridIndex - columns).clamp(0, totalItems - 1);
        });
      }
    } else if (key == LogicalKeyboardKey.arrowDown) {
      setState(() {
        final columns = _getGridColumns(context);
        final totalItems = _getTotalGridItems(context);
        _focusedGridIndex =
            (_focusedGridIndex + columns).clamp(0, totalItems - 1);
      });
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      final columns = _getGridColumns(context);
      if (_focusedGridIndex % columns > 0) {
        setState(() {
          _focusedGridIndex = _focusedGridIndex - 1;
        });
      }
    } else if (key == LogicalKeyboardKey.arrowRight) {
      final columns = _getGridColumns(context);
      final totalItems = _getTotalGridItems(context);
      if (_focusedGridIndex % columns < columns - 1 &&
          _focusedGridIndex < totalItems - 1) {
        setState(() {
          _focusedGridIndex = _focusedGridIndex + 1;
        });
      }
    } else if (key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter) {
      final items = _getSettingsItems();
      if (_focusedGridIndex < items.length) {
        items[_focusedGridIndex].action();
      }
    } else if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.goBack) {
      Get.back();
    }
  }

  void _handleButtonAction(int index) {
    switch (index) {
      case 0:
        _refreshData();
        break;
      case 1:
        Get.toNamed('/user-list');
        break;
      case 2:
        _watchRewardedAd();
        break;
      case 3:
        _logout();
        break;
    }
  }

  void _loadUserInfo() {
    setState(() {
      _activeProfile = UserProfileHelper.getActiveProfile();
    });
  }

  Future<void> _loadAccountInfo() async {
    if (_activeProfile == null) return;

    setState(() {
      _isLoadingExpireDate = true;
      _isLoadingMaxConnections = true;
    });

    try {
      final apiService = ApiService();
      final accountInfo = await apiService.authenticate(
        serverUrl: _activeProfile!.serverUrl,
        username: _activeProfile!.username,
        password: _activeProfile!.password,
      );

      // Extract expiration date from account info
      // Check both top-level and nested user_info
      String? expireDateStr;

      // Check top-level fields
      expireDateStr = _extractField(accountInfo, [
        'expires_at',
        'exp_date',
        'valid_until',
        'expiration_date',
        'exp',
        'expire',
        'expired',
        'exp_time',
        'expiration',
        'valid_to',
      ]);

      // Check nested user_info if available
      if (expireDateStr == null && accountInfo['user_info'] != null) {
        final userInfo = accountInfo['user_info'] as Map<String, dynamic>?;
        if (userInfo != null) {
          expireDateStr = _extractField(userInfo, [
            'expires_at',
            'exp_date',
            'valid_until',
            'expiration_date',
            'exp',
            'expire',
            'expired',
          ]);
        }
      }

      // Extract max connections from account info
      String? maxConnectionsStr;

      // Check top-level fields
      maxConnectionsStr = _extractField(accountInfo, [
        'max_connections',
        'connections_limit',
        'multi_user',
        'max_concurrent_connections',
        'max_conn',
        'connections',
        'num_connections',
        'allowed_connections',
      ]);

      // Check nested user_info if available
      if (maxConnectionsStr == null && accountInfo['user_info'] != null) {
        final userInfo = accountInfo['user_info'] as Map<String, dynamic>?;
        if (userInfo != null) {
          maxConnectionsStr = _extractField(userInfo, [
            'max_connections',
            'connections_limit',
            'multi_user',
            'max_concurrent_connections',
            'max_conn',
            'connections',
          ]);
        }
      }

      setState(() {
        _expireDate = _formatExpireDate(expireDateStr);
        _isLoadingExpireDate = false;
        _maxConnections = _formatMaxConnections(maxConnectionsStr);
        _isLoadingMaxConnections = false;
      });
    } catch (e) {
      setState(() {
        _expireDate = 'Not available';
        _isLoadingExpireDate = false;
        _maxConnections = 'Not available';
        _isLoadingMaxConnections = false;
      });
    }
  }

  String? _extractField(Map<String, dynamic> data, List<String> fieldNames) {
    for (var fieldName in fieldNames) {
      if (data[fieldName] != null) {
        final value = data[fieldName];
        if (value != null &&
            value.toString().isNotEmpty &&
            value.toString() != 'null' &&
            value.toString() != '0') {
          return value.toString();
        }
      }
    }
    return null;
  }

  String _formatMaxConnections(String? maxConnStr) {
    if (maxConnStr == null ||
        maxConnStr.isEmpty ||
        maxConnStr == '0' ||
        maxConnStr == 'null') {
      return 'Not available';
    }

    try {
      final maxConn = int.tryParse(maxConnStr);
      if (maxConn != null && maxConn > 0) {
        return maxConn.toString();
      }
      return maxConnStr;
    } catch (e) {
      return maxConnStr;
    }
  }

  String _formatExpireDate(String? dateStr) {
    if (dateStr == null ||
        dateStr.isEmpty ||
        dateStr == '0' ||
        dateStr == 'null' ||
        dateStr == 'null') {
      return 'Not available';
    }

    try {
      // Try parsing as Unix timestamp (seconds since epoch)
      final timestamp = int.tryParse(dateStr);
      if (timestamp != null && timestamp > 0) {
        // Check if it's in seconds (common) or milliseconds
        DateTime date;
        if (timestamp < 10000000000) {
          // Likely seconds, convert to milliseconds
          date = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
        } else {
          // Likely milliseconds
          date = DateTime.fromMillisecondsSinceEpoch(timestamp);
        }

        // Check if date is valid (not year 1970 which would indicate invalid timestamp)
        if (date.year > 1970) {
          return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
        }
      }

      // Try parsing as ISO date string (YYYY-MM-DD or similar)
      if (dateStr.contains('-') || dateStr.contains('/')) {
        final date = DateTime.parse(dateStr);
        return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
      }

      // If it's a numeric string that failed timestamp parsing, return as is
      if (RegExp(r'^\d+$').hasMatch(dateStr)) {
        return 'Not available';
      }

      // Return formatted string if it looks like a date
      if (dateStr.length >= 8) {
        return dateStr.substring(0, dateStr.length > 10 ? 10 : dateStr.length);
      }

      return dateStr;
    } catch (e) {
      // If parsing fails, return as is or formatted string
      if (dateStr.length > 10) {
        return dateStr.substring(0, 10);
      }
      return dateStr;
    }
  }

  Future<void> _refreshData() async {
    setState(() => _isRefreshing = true);

    try {
      final apiService = ApiService();

      // Refresh all content in parallel
      await Future.wait([
        apiService.getLiveStreams().then((channels) async {
          await StorageHelper.saveLiveChannels(
            channels.map((e) => e.toJson()).toList(),
          );
        }),
        apiService.getVodStreams().then((movies) async {
          await StorageHelper.saveMovies(
            movies.map((e) => e.toJson()).toList(),
          );
        }),
        apiService.getSeries().then((series) async {
          await StorageHelper.saveSeries(
            series.map((e) => e.toJson()).toList(),
          );
        }),
      ]);

      _showSnackBar(
        title: 'Success!',
        message: 'Data refreshed successfully',
        contentType: ContentType.success,
      );
    } catch (e) {
      _showSnackBar(
        title: 'Error!',
        message: 'Failed to refresh data. Please try again.',
        contentType: ContentType.failure,
      );
    } finally {
      setState(() => _isRefreshing = false);
    }
  }

  Future<void> _watchRewardedAd() async {
    // Check if ad is ready
    if (!AdMobService().isRewardedAdReady) {
      _showSnackBar(
        title: 'Ad Not Ready',
        message: 'Please wait a moment and try again.',
        contentType: ContentType.warning,
      );
      return;
    }

    // Show rewarded ad
    AdMobService().showRewardedAd(
      onRewarded: () {
        // User watched the ad - give them premium benefits
        // For example: Remove ads for 1 hour, unlock premium features, etc.
        final premiumUntil = DateTime.now().add(const Duration(hours: 1));
        StorageHelper.savePremiumUntil(premiumUntil);

        _showSnackBar(
          title: 'Premium Unlocked!',
          message: 'You have premium features for 1 hour!',
          contentType: ContentType.success,
        );
      },
      onError: (error) {
        _showSnackBar(
          title: 'Error',
          message: error ?? 'Failed to show ad',
          contentType: ContentType.failure,
        );
      },
    );
  }

  Future<void> _logout() async {
    final confirmed = await _showLogoutConfirmation();
    if (confirmed == true) {
      await StorageHelper.logout();
      await UserProfileHelper.clearActiveProfile();
      Get.offAllNamed('/menu');
    }
  }

  Future<bool?> _showLogoutConfirmation() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Logout',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to logout?',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
            ),
            child: const Text(
              'Logout',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _clearCache() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Clear Cache',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'This will clear all downloaded content lists (Channels, Movies, Series). You will need to reload them. Your login will be kept.\n\nContinue?',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
            ),
            child: const Text(
              'Clear',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isRefreshing = true);
      try {
        await StorageHelper.clearContentCache();
        _showSnackBar(
          title: 'Cache Cleared',
          message: 'All content cache has been cleared.',
          contentType: ContentType.success,
        );
      } catch (e) {
        _showSnackBar(
          title: 'Error',
          message: 'Failed to clear cache.',
          contentType: ContentType.failure,
        );
      } finally {
        setState(() => _isRefreshing = false);
      }
    }
  }

  void _showSnackBar({
    required String title,
    required String message,
    required ContentType contentType,
  }) {
    final snackBar = SnackBar(
      elevation: 0,
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      content: AwesomeSnackbarContent(
        title: title,
        message: message,
        contentType: contentType,
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = _isPhone(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600 && screenWidth <= 900;

    return RawKeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKey: _handleRemoteNavigation,
      child: Scaffold(
        backgroundColor: AppTheme.backgroundDark,
        body: Container(
          width: double.infinity,
          height: double.infinity,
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
                child: Column(
                  children: [
                    _buildAppBar(isPhone: isPhone),
                    Expanded(
                      child: _buildSettingsGrid(isPhone: isPhone),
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

  Widget _buildAnimatedBackground() {
    return Positioned.fill(
      child: Container(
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
      ),
    );
  }

  Widget _buildAppBar({bool isPhone = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isPhone ? 12 : 20,
        vertical: isPhone ? 10 : 16,
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: _isBackButtonFocused
                  ? AppTheme.primaryGreen.withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(isPhone ? 8 : 10),
              border: Border.all(
                color: _isBackButtonFocused
                    ? AppTheme.primaryGreen
                    : Colors.white.withValues(alpha: 0.2),
                width: _isBackButtonFocused ? 2.0 : 1.0,
              ),
              boxShadow: _isBackButtonFocused
                  ? [
                      BoxShadow(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.5),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: IconButton(
              icon: Icon(
                FontAwesomeIcons.arrowLeft,
                color:
                    _isBackButtonFocused ? AppTheme.primaryGreen : Colors.white,
                size: isPhone ? 18 : 22,
              ),
              onPressed: () => Get.back(),
              padding: EdgeInsets.all(isPhone ? 8 : 12),
            ),
          ),
          SizedBox(width: isPhone ? 12 : 16),
          Text(
            'Settings',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: isPhone ? 20 : 26,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsGrid({bool isPhone = false}) {
    final settingsItems = _getSettingsItems();
    final columns = _getGridColumns(context);
    final totalItems = _getTotalGridItems(context);
    final padding = ResponsiveHelper.getPadding(context);
    final spacing = ResponsiveHelper.getSpacing(context,
        phone: 8.0, tablet: 10.0, laptop: 12.0, tv: 16.0);

    return Padding(
      padding: padding,
      child: GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: spacing,
          mainAxisSpacing: spacing,
          childAspectRatio: ResponsiveHelper.getValue(
            context: context,
            phone: 2.5,
            tablet: 2.8,
            laptop: 3.0,
            tv: 3.2,
          ),
        ),
        itemCount: totalItems,
        itemBuilder: (context, index) {
          if (index < settingsItems.length) {
            final item = settingsItems[index];
            final isFocused =
                !_isBackButtonFocused && _focusedGridIndex == index;
            return _buildSettingsGridItem(
              item: item,
              isFocused: isFocused,
              isPhone: isPhone,
              onTap: () => _handleSettingsItemTap(item),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  List<SettingsGridItem> _getSettingsItems() {
    return [
      SettingsGridItem(
        title: 'User Profile',
        icon: FontAwesomeIcons.user,
        color: AppTheme.primaryGreen,
        action: () => _showUserDetails(),
      ),
      SettingsGridItem(
        title: 'Subscription',
        icon: FontAwesomeIcons.crown,
        color: Colors.amber,
        action: () => _showSubscriptionDetails(),
      ),
      SettingsGridItem(
        title: 'Parental Controls',
        icon: FontAwesomeIcons.shield,
        color: Colors.orange,
        action: () => _showParentalControls(),
      ),
      SettingsGridItem(
        title: 'Subtitle Settings',
        icon: FontAwesomeIcons.closedCaptioning,
        color: Colors.blue,
        action: () => _showSubtitleSettingsDialog(),
      ),
      SettingsGridItem(
        title: 'Category Management',
        icon: FontAwesomeIcons.list,
        color: Colors.purple,
        action: () => Get.toNamed('/category-management'),
      ),
      SettingsGridItem(
        title: 'Refresh Data',
        icon: FontAwesomeIcons.arrowsRotate,
        color: Colors.cyan,
        action: () => _refreshData(),
      ),
      SettingsGridItem(
        title: 'Switch User',
        icon: FontAwesomeIcons.userGroup,
        color: Colors.teal,
        action: () => Get.toNamed('/user-list'),
      ),
      SettingsGridItem(
        title: 'Watch Ad',
        icon: FontAwesomeIcons.video,
        color: Colors.green,
        action: () => _watchRewardedAd(),
      ),
      SettingsGridItem(
        title: 'Video Quality',
        icon: FontAwesomeIcons.tv,
        color: Colors.red,
        action: () => _showVideoQualitySettings(),
      ),
      SettingsGridItem(
        title: 'Player Settings',
        icon: FontAwesomeIcons.sliders,
        color: Colors.deepPurple,
        action: () => _showPlayerSettings(),
      ),
      SettingsGridItem(
        title: 'Language',
        icon: FontAwesomeIcons.language,
        color: Colors.indigo,
        action: () => _showLanguageSettings(),
      ),
      SettingsGridItem(
        title: 'Network Tools',
        icon: FontAwesomeIcons.wifi,
        color: Colors.blueAccent,
        action: () => _showNetworkTools(),
      ),
      SettingsGridItem(
        title: 'Clear Cache',
        icon: FontAwesomeIcons.broom,
        color: Colors.pink,
        action: () => _clearCache(),
      ),
      SettingsGridItem(
        title: 'Logout',
        icon: FontAwesomeIcons.rightFromBracket,
        color: Colors.redAccent,
        action: () => _logout(),
      ),
    ];
  }

  Widget _buildSettingsGridItem({
    required SettingsGridItem item,
    required bool isFocused,
    required bool isPhone,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              item.color.withValues(alpha: 0.2),
              item.color.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
          border: Border.all(
            color: isFocused ? item.color : Colors.white.withValues(alpha: 0.1),
            width: isFocused ? 2.5 : 1,
          ),
          boxShadow: isFocused
              ? [
                  BoxShadow(
                    color: item.color.withValues(alpha: 0.4),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isPhone ? 12 : 16,
                vertical: isPhone ? 10 : 14,
              ),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
              ),
              child: Row(
                children: [
                  // Icon on the left
                  Container(
                    padding: EdgeInsets.all(isPhone ? 8 : 10),
                    decoration: BoxDecoration(
                      color: item.color.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(isPhone ? 6 : 8),
                      border: Border.all(
                        color: item.color.withValues(alpha: 0.5),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      item.icon,
                      color: item.color,
                      size: isPhone ? 18 : 22,
                    ),
                  ),
                  SizedBox(width: isPhone ? 10 : 12),
                  // Text in center/right
                  Expanded(
                    child: Text(
                      item.title,
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isPhone ? 12 : 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _handleSettingsItemTap(SettingsGridItem item) {
    item.action();
  }

  void _showUserDetails() {
    final isPhone = _isPhone(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isPhone ? 16 : 20),
        ),
        title: Text(
          'User Profile',
          style: TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: _buildUserDetailsCard(isPhone: isPhone),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child:
                Text('Close', style: TextStyle(color: AppTheme.primaryGreen)),
          ),
        ],
      ),
    );
  }

  void _showSubscriptionDetails() {
    final isPhone = _isPhone(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isPhone ? 16 : 20),
        ),
        title: Text(
          'Subscription Information',
          style: TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: _buildSubscriptionCard(isPhone: isPhone),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child:
                Text('Close', style: TextStyle(color: AppTheme.primaryGreen)),
          ),
        ],
      ),
    );
  }

  void _showParentalControls() {
    final isPhone = _isPhone(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isPhone ? 16 : 20),
        ),
        title: Text(
          'Parental Controls',
          style: TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: _buildParentalControlsCard(isPhone: isPhone),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child:
                Text('Close', style: TextStyle(color: AppTheme.primaryGreen)),
          ),
        ],
      ),
    );
  }

  void _showVideoQualitySettings() {
    final isPhone = _isPhone(context);
    final currentQuality = StorageHelper.getVideoQuality();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isPhone ? 16 : 20),
        ),
        title: Row(
          children: [
            Icon(FontAwesomeIcons.tv, color: AppTheme.primaryGreen),
            SizedBox(width: 12),
            Text('Video Quality', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: AppConstants.videoQualities.map((quality) {
            final isSelected = quality == currentQuality;
            return ListTile(
              title: Text(quality, style: TextStyle(color: Colors.white)),
              trailing: isSelected
                  ? Icon(FontAwesomeIcons.check, color: AppTheme.primaryGreen)
                  : null,
              selected: isSelected,
              onTap: () {
                StorageHelper.setVideoQuality(quality);
                Navigator.of(context).pop();
                Get.snackbar(
                  'Success',
                  'Video quality set to $quality',
                  backgroundColor: AppTheme.primaryGreen,
                  colorText: Colors.white,
                );
              },
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7))),
          ),
        ],
      ),
    );
  }

  void _showLanguageSettings() {
    final isPhone = _isPhone(context);
    final currentLanguage = StorageHelper.getLanguage();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isPhone ? 16 : 20),
        ),
        title: Row(
          children: [
            Icon(FontAwesomeIcons.language, color: AppTheme.primaryGreen),
            SizedBox(width: 12),
            Text('Select Language', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: AppConstants.supportedLanguages.entries.map((entry) {
            final languageCode = entry.key;
            final languageName = entry.value;
            final isSelected = languageCode == currentLanguage;
            return ListTile(
              leading: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.primaryGreen.withValues(alpha: 0.2)
                      : Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isSelected
                      ? FontAwesomeIcons.check
                      : FontAwesomeIcons.circleDot,
                  color: isSelected
                      ? AppTheme.primaryGreen
                      : Colors.white.withValues(alpha: 0.5),
                  size: 16,
                ),
              ),
              title: Text(
                languageName,
                style: TextStyle(
                  color: isSelected ? AppTheme.primaryGreen : Colors.white,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              trailing: isSelected
                  ? Icon(FontAwesomeIcons.check,
                      color: AppTheme.primaryGreen, size: 20)
                  : null,
              selected: isSelected,
              selectedTileColor: AppTheme.primaryGreen.withValues(alpha: 0.1),
              onTap: () {
                StorageHelper.setLanguage(languageCode);
                Get.updateLocale(Locale(languageCode));
                Navigator.of(context).pop();
                Get.snackbar(
                  'Success',
                  'Language changed to $languageName',
                  backgroundColor: AppTheme.primaryGreen,
                  colorText: Colors.white,
                );
              },
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Cancel',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7))),
          ),
        ],
      ),
    );
  }

  void _showThemeSettings() {
    Get.snackbar(
      'Info',
      'Theme settings coming soon',
      backgroundColor: Colors.pink,
      colorText: Colors.white,
    );
  }

  void _showPlayerSettings() {
    final isPhone = _isPhone(context);
    final hardwareAccel = StorageHelper.getHardwareAcceleration();
    final minBuffer = StorageHelper.getMinBufferDuration();
    final maxBuffer = StorageHelper.getMaxBufferDuration();

    bool tempHardwareAccel = hardwareAccel;
    int tempMinBuffer = minBuffer;
    int tempMaxBuffer = maxBuffer;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surfaceDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(isPhone ? 16 : 20),
          ),
          title: Row(
            children: [
              Icon(FontAwesomeIcons.sliders, color: AppTheme.primaryGreen),
              SizedBox(width: 12),
              Text('Player Settings', style: TextStyle(color: Colors.white)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hardware Acceleration
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hardware Acceleration',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isPhone ? 14 : 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Use GPU for video decoding',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.6),
                              fontSize: isPhone ? 11 : 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: tempHardwareAccel,
                      onChanged: (value) =>
                          setDialogState(() => tempHardwareAccel = value),
                      activeColor: AppTheme.primaryGreen,
                    ),
                  ],
                ),
                SizedBox(height: isPhone ? 20 : 24),

                // Min Buffer Duration
                Text(
                  'Min Buffer Duration',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isPhone ? 14 : 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${tempMinBuffer}s',
                      style: TextStyle(
                        color: AppTheme.primaryGreen,
                        fontSize: isPhone ? 14 : 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: tempMinBuffer.toDouble(),
                  min: 1.0,
                  max: 10.0,
                  divisions: 9,
                  activeColor: AppTheme.primaryGreen,
                  inactiveColor: Colors.white.withValues(alpha: 0.3),
                  onChanged: (value) =>
                      setDialogState(() => tempMinBuffer = value.toInt()),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('1s',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 11)),
                    Text('10s',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 11)),
                  ],
                ),
                SizedBox(height: isPhone ? 20 : 24),

                // Max Buffer Duration
                Text(
                  'Max Buffer Duration',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isPhone ? 14 : 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${tempMaxBuffer}s',
                      style: TextStyle(
                        color: AppTheme.primaryGreen,
                        fontSize: isPhone ? 14 : 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: tempMaxBuffer.toDouble(),
                  min: 10.0,
                  max: 60.0,
                  divisions: 50,
                  activeColor: AppTheme.primaryGreen,
                  inactiveColor: Colors.white.withValues(alpha: 0.3),
                  onChanged: (value) =>
                      setDialogState(() => tempMaxBuffer = value.toInt()),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('10s',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 11)),
                    Text('60s',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancel',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7))),
            ),
            ElevatedButton(
              onPressed: () {
                StorageHelper.setHardwareAcceleration(tempHardwareAccel);
                StorageHelper.setMinBufferDuration(tempMinBuffer);
                StorageHelper.setMaxBufferDuration(tempMaxBuffer);
                Navigator.of(context).pop();
                Get.snackbar(
                  'Success',
                  'Player settings saved',
                  backgroundColor: AppTheme.primaryGreen,
                  colorText: Colors.white,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
              ),
              child: Text('Save', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserDetailsCard({bool isPhone = false}) {
    if (_activeProfile == null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: EdgeInsets.all(isPhone ? 16 : 24),
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    FontAwesomeIcons.user,
                    size: isPhone ? 40 : 56,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                  SizedBox(height: isPhone ? 8 : 12),
                  Text(
                    'No active profile',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: isPhone ? 14 : 18,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: EdgeInsets.all(isPhone ? 16 : 24),
          decoration: BoxDecoration(
            color: AppTheme.surfaceDark.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
            border: Border.all(
              color: AppTheme.primaryGreen.withValues(alpha: 0.3),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                blurRadius: 20,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Avatar
              Container(
                padding: EdgeInsets.all(isPhone ? 10 : 12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: Icon(
                  FontAwesomeIcons.user,
                  size: isPhone ? 24 : 32,
                  color: AppTheme.primaryGreen,
                ),
              ),
              SizedBox(height: isPhone ? 10 : 12),

              // Name
              Text(
                _activeProfile!.displayName,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: isPhone ? 16 : 22,
                  letterSpacing: 0.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: isPhone ? 12 : 16),

              // Info Rows
              _buildInfoRow(
                icon: FontAwesomeIcons.user,
                label: 'Username',
                value: _activeProfile!.username,
                isPhone: isPhone,
              ),
              SizedBox(height: isPhone ? 10 : 12),

              // Password
              _buildInfoRow(
                icon: FontAwesomeIcons.lock,
                label: 'Password',
                value: _activeProfile!.password,
                isPhone: isPhone,
              ),
              SizedBox(height: isPhone ? 10 : 12),

              // Login Type
              _buildInfoRow(
                icon: FontAwesomeIcons.key,
                label: 'Login Type',
                value: _activeProfile!.loginTypeDisplay,
                isPhone: isPhone,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubscriptionCard({bool isPhone = false}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: EdgeInsets.all(isPhone ? 16 : 24),
          decoration: BoxDecoration(
            color: AppTheme.surfaceDark.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
            border: Border.all(
              color: AppTheme.primaryGreen.withValues(alpha: 0.3),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                blurRadius: 20,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(isPhone ? 10 : 12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
                      border: Border.all(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.4),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      FontAwesomeIcons.creditCard,
                      size: isPhone ? 18 : 22,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                  SizedBox(width: isPhone ? 12 : 16),
                  Expanded(
                    child: Text(
                      'Subscription Information',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: isPhone ? 16 : 22,
                        letterSpacing: 0.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              SizedBox(height: isPhone ? 12 : 16),

              // Info Rows
              _buildSubscriptionInfoRow(
                icon: FontAwesomeIcons.circleCheck,
                label: 'Status',
                value: 'Active',
                color: AppTheme.primaryGreen,
                isPhone: isPhone,
              ),
              SizedBox(height: isPhone ? 10 : 12),

              // Expire Date
              _buildSubscriptionInfoRow(
                icon: FontAwesomeIcons.calendarDays,
                label: 'Expire Date',
                value: _isLoadingExpireDate
                    ? 'Loading...'
                    : (_expireDate ?? 'Not available'),
                color: _isLoadingExpireDate ||
                        _expireDate == null ||
                        _expireDate == 'Not available'
                    ? Colors.white.withValues(alpha: 0.7)
                    : (_isExpired() ? Colors.redAccent : AppTheme.primaryGreen),
                isPhone: isPhone,
              ),
              SizedBox(height: isPhone ? 10 : 12),

              // Server Status
              _buildSubscriptionInfoRow(
                icon: FontAwesomeIcons.server,
                label: 'Server Status',
                value: 'Connected',
                color: AppTheme.primaryGreen,
                isPhone: isPhone,
              ),
              SizedBox(height: isPhone ? 10 : 12),

              // Max Connections
              _buildSubscriptionInfoRow(
                icon: FontAwesomeIcons.users,
                label: 'Max Connections',
                value: _isLoadingMaxConnections
                    ? 'Loading...'
                    : (_maxConnections ?? 'Not available'),
                color: _isLoadingMaxConnections ||
                        _maxConnections == null ||
                        _maxConnections == 'Not available'
                    ? Colors.white.withValues(alpha: 0.7)
                    : Colors.white,
                isPhone: isPhone,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubscriptionInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required bool isPhone,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: isPhone ? 16 : 20,
          color: color.withValues(alpha: 0.8),
        ),
        SizedBox(width: isPhone ? 12 : 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: isPhone ? 12 : 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
              SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontSize: isPhone ? 14 : 16,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required bool isPhone,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: isPhone ? 14 : 18,
          color: Colors.white.withValues(alpha: 0.5),
        ),
        SizedBox(width: isPhone ? 12 : 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: isPhone ? 11 : 13,
                  fontWeight: FontWeight.w400,
                ),
              ),
              SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: isPhone ? 13 : 15,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildParentalControlsCard({bool isPhone = false}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: EdgeInsets.all(isPhone ? 16 : 24),
          decoration: BoxDecoration(
            color: AppTheme.surfaceDark.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.1),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(isPhone ? 8 : 10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      FontAwesomeIcons.shield,
                      color: AppTheme.primaryGreen,
                      size: isPhone ? 18 : 22,
                    ),
                  ),
                  SizedBox(width: isPhone ? 12 : 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Parental Controls',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isPhone ? 18 : 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Protect content with a PIN',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: isPhone ? 12 : 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: isPhone ? 16 : 20),

              // Enable/Disable Toggle
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Enable Parental Controls',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isPhone ? 14 : 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          _parentalControlEnabled
                              ? 'Content is protected'
                              : 'Content is not protected',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: isPhone ? 11 : 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _parentalControlEnabled,
                    onChanged: (value) {
                      if (value && !_hasParentalPin) {
                        // Need to set PIN first
                        _showSetPinDialog();
                      } else {
                        _toggleParentalControl(value);
                      }
                    },
                    activeColor: AppTheme.primaryGreen,
                  ),
                ],
              ),
              SizedBox(height: isPhone ? 16 : 20),

              // PIN Management
              if (_hasParentalPin) ...[
                Divider(color: Colors.white.withValues(alpha: 0.1)),
                SizedBox(height: isPhone ? 12 : 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          FontAwesomeIcons.lock,
                          color: AppTheme.primaryGreen,
                          size: isPhone ? 16 : 18,
                        ),
                        SizedBox(width: isPhone ? 8 : 12),
                        Text(
                          'PIN is set',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isPhone ? 14 : 16,
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: _showChangePinDialog,
                      icon: Icon(
                        FontAwesomeIcons.pen,
                        size: isPhone ? 12 : 14,
                      ),
                      label: Text(
                        'Change PIN',
                        style: TextStyle(fontSize: isPhone ? 12 : 14),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.primaryGreen,
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Divider(color: Colors.white.withValues(alpha: 0.1)),
                SizedBox(height: isPhone ? 12 : 16),
                ElevatedButton.icon(
                  onPressed: _showSetPinDialog,
                  icon: Icon(
                    FontAwesomeIcons.key,
                    size: isPhone ? 14 : 16,
                  ),
                  label: Text(
                    'Set PIN',
                    style: TextStyle(fontSize: isPhone ? 14 : 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: isPhone ? 16 : 20,
                      vertical: isPhone ? 12 : 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubtitleSettingsCard({bool isPhone = false}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: EdgeInsets.all(isPhone ? 16 : 24),
          decoration: BoxDecoration(
            color: AppTheme.surfaceDark.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.1),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(isPhone ? 8 : 10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      FontAwesomeIcons.closedCaptioning,
                      color: AppTheme.primaryGreen,
                      size: isPhone ? 18 : 22,
                    ),
                  ),
                  SizedBox(width: isPhone ? 12 : 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Subtitle Settings',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isPhone ? 18 : 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Customize subtitle appearance',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.6),
                            fontSize: isPhone ? 12 : 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: isPhone ? 16 : 20),

              // Current Settings Display
              Container(
                padding: EdgeInsets.all(isPhone ? 12 : 16),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: isPhone ? 24 : 28,
                          height: isPhone ? 24 : 28,
                          decoration: BoxDecoration(
                            color: Color(_subtitleColor),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                              width: 1,
                            ),
                          ),
                        ),
                        SizedBox(width: isPhone ? 12 : 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Color',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: isPhone ? 12 : 13,
                              ),
                            ),
                            Text(
                              _getColorName(_subtitleColor),
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isPhone ? 14 : 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Size',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: isPhone ? 12 : 13,
                          ),
                        ),
                        Text(
                          '${_subtitleSize.toInt()}',
                          style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontSize: isPhone ? 14 : 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: isPhone ? 16 : 20),

              // Configure Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _showSubtitleSettingsDialog,
                  icon: Icon(
                    FontAwesomeIcons.gear,
                    size: isPhone ? 14 : 16,
                  ),
                  label: Text(
                    'Configure Subtitle Settings',
                    style: TextStyle(
                      fontSize: isPhone ? 14 : 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: isPhone ? 16 : 20,
                      vertical: isPhone ? 12 : 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getColorName(int color) {
    switch (color) {
      case 0xFFFFFFFF:
        return 'White';
      case 0xFFFF0000:
        return 'Red';
      case 0xFF00FF00:
        return 'Green';
      case 0xFF0000FF:
        return 'Blue';
      case 0xFFFFFF00:
        return 'Yellow';
      case 0xFFFF00FF:
        return 'Magenta';
      case 0xFF00FFFF:
        return 'Cyan';
      case 0xFFFFA500:
        return 'Orange';
      default:
        return 'Custom';
    }
  }

  Future<void> _showSubtitleSettingsDialog() async {
    final isPhone = MediaQuery.of(context).size.shortestSide < 600;
    int tempColor = _subtitleColor;
    double tempSize = _subtitleSize;

    await showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.8),
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surfaceDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(isPhone ? 16 : 20),
          ),
          title: Row(
            children: [
              Icon(
                FontAwesomeIcons.closedCaptioning,
                color: AppTheme.primaryGreen,
                size: isPhone ? 20 : 24,
              ),
              SizedBox(width: isPhone ? 12 : 16),
              Text(
                'Subtitle Settings',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isPhone ? 18 : 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: isPhone ? double.maxFinite : 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Subtitle Color
                Text(
                  'Color',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isPhone ? 14 : 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: isPhone ? 12 : 16),
                Wrap(
                  spacing: isPhone ? 8 : 12,
                  runSpacing: isPhone ? 8 : 12,
                  children: [
                    _buildSubtitleColorOption(
                      color: 0xFFFFFFFF,
                      label: 'White',
                      isSelected: tempColor == 0xFFFFFFFF,
                      onTap: () => setDialogState(() => tempColor = 0xFFFFFFFF),
                      isPhone: isPhone,
                    ),
                    _buildSubtitleColorOption(
                      color: 0xFFFF0000,
                      label: 'Red',
                      isSelected: tempColor == 0xFFFF0000,
                      onTap: () => setDialogState(() => tempColor = 0xFFFF0000),
                      isPhone: isPhone,
                    ),
                    _buildSubtitleColorOption(
                      color: 0xFF00FF00,
                      label: 'Green',
                      isSelected: tempColor == 0xFF00FF00,
                      onTap: () => setDialogState(() => tempColor = 0xFF00FF00),
                      isPhone: isPhone,
                    ),
                    _buildSubtitleColorOption(
                      color: 0xFF0000FF,
                      label: 'Blue',
                      isSelected: tempColor == 0xFF0000FF,
                      onTap: () => setDialogState(() => tempColor = 0xFF0000FF),
                      isPhone: isPhone,
                    ),
                    _buildSubtitleColorOption(
                      color: 0xFFFFFF00,
                      label: 'Yellow',
                      isSelected: tempColor == 0xFFFFFF00,
                      onTap: () => setDialogState(() => tempColor = 0xFFFFFF00),
                      isPhone: isPhone,
                    ),
                    _buildSubtitleColorOption(
                      color: 0xFFFF00FF,
                      label: 'Magenta',
                      isSelected: tempColor == 0xFFFF00FF,
                      onTap: () => setDialogState(() => tempColor = 0xFFFF00FF),
                      isPhone: isPhone,
                    ),
                    _buildSubtitleColorOption(
                      color: 0xFF00FFFF,
                      label: 'Cyan',
                      isSelected: tempColor == 0xFF00FFFF,
                      onTap: () => setDialogState(() => tempColor = 0xFF00FFFF),
                      isPhone: isPhone,
                    ),
                    _buildSubtitleColorOption(
                      color: 0xFFFFA500,
                      label: 'Orange',
                      isSelected: tempColor == 0xFFFFA500,
                      onTap: () => setDialogState(() => tempColor = 0xFFFFA500),
                      isPhone: isPhone,
                    ),
                  ],
                ),
                SizedBox(height: isPhone ? 24 : 32),

                // Subtitle Size
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Size',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isPhone ? 14 : 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${tempSize.toInt()}',
                      style: TextStyle(
                        color: AppTheme.primaryGreen,
                        fontSize: isPhone ? 14 : 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isPhone ? 12 : 16),
                Slider(
                  value: tempSize,
                  min: 12.0,
                  max: 48.0,
                  divisions: 36,
                  activeColor: AppTheme.primaryGreen,
                  inactiveColor: Colors.white.withValues(alpha: 0.3),
                  onChanged: (value) => setDialogState(() => tempSize = value),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '12',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: isPhone ? 11 : 12,
                      ),
                    ),
                    Text(
                      '48',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: isPhone ? 11 : 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: isPhone ? 14 : 16,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _subtitleColor = tempColor;
                  _subtitleSize = tempSize;
                });
                StorageHelper.setSubtitleColor(tempColor);
                StorageHelper.setSubtitleSize(tempSize);
                Navigator.of(context).pop();
                Get.snackbar(
                  'Success',
                  'Subtitle settings saved',
                  backgroundColor: AppTheme.primaryGreen,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                  duration: const Duration(seconds: 2),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Apply',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isPhone ? 14 : 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubtitleColorOption({
    required int color,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isPhone,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: isPhone ? 60 : 70,
        padding: EdgeInsets.symmetric(
          horizontal: isPhone ? 8 : 10,
          vertical: isPhone ? 8 : 10,
        ),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? AppTheme.primaryGreen
                : Colors.white.withValues(alpha: 0.2),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: isPhone ? 30 : 35,
              height: isPhone ? 30 : 35,
              decoration: BoxDecoration(
                color: Color(color),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
            ),
            SizedBox(height: isPhone ? 4 : 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? AppTheme.primaryGreen
                    : Colors.white.withValues(alpha: 0.7),
                fontSize: isPhone ? 10 : 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleParentalControl(bool enabled) async {
    if (enabled && !_hasParentalPin) {
      _showSnackBar(
        title: 'PIN Required',
        message: 'Please set a PIN first to enable parental controls.',
        contentType: ContentType.warning,
      );
      return;
    }

    await StorageHelper.setParentalControl(enabled);
    setState(() {
      _parentalControlEnabled = enabled;
    });

    _showSnackBar(
      title:
          enabled ? 'Parental Controls Enabled' : 'Parental Controls Disabled',
      message: enabled
          ? 'Content is now protected with a PIN.'
          : 'Content is no longer protected.',
      contentType: enabled ? ContentType.success : ContentType.warning,
    );
  }

  void _showSetPinDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PinEntryDialog(
        title: 'Set Parental Control PIN',
        subtitle: 'Enter a 4-digit PIN to protect content',
        isSetupMode: true,
        onPinSet: (pin) async {
          await StorageHelper.setParentalPin(pin);
          setState(() {
            _hasParentalPin = true;
            _parentalControlEnabled = true;
          });
          await StorageHelper.setParentalControl(true);
          _showSnackBar(
            title: 'PIN Set Successfully',
            message: 'Parental controls have been enabled.',
            contentType: ContentType.success,
          );
        },
      ),
    );
  }

  void _showChangePinDialog() async {
    // First verify current PIN
    final verified = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PinEntryDialog(
        title: 'Verify Current PIN',
        subtitle: 'Enter your current PIN to continue',
        isSetupMode: false,
        onPinVerified: (pin) {},
      ),
    );

    if (verified == true) {
      // PIN verified, now set new PIN
      _showSetPinDialog();
    }
  }

  Widget _buildActionButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required bool isPhone,
    bool isLoading = false,
    bool isFocused = false,
    required VoidCallback onTap,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.surfaceDark.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
            border: Border.all(
              color: isFocused ? color : color.withValues(alpha: 0.3),
              width: isFocused ? 3.0 : 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: isFocused
                    ? color.withValues(alpha: 0.5)
                    : color.withValues(alpha: 0.2),
                blurRadius: isFocused ? 25 : 20,
                spreadRadius: isFocused ? 3 : 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: isLoading ? null : onTap,
              borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
              child: Padding(
                padding: EdgeInsets.all(isPhone ? 12 : 20),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(isPhone ? 10 : 14),
                      decoration: BoxDecoration(
                        color: isFocused
                            ? color.withValues(alpha: 0.25)
                            : color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
                        border: Border.all(
                          color:
                              isFocused ? color : color.withValues(alpha: 0.4),
                          width: isFocused ? 2.5 : 2,
                        ),
                      ),
                      child: isLoading
                          ? SizedBox(
                              width: isPhone ? 20 : 28,
                              height: isPhone ? 20 : 28,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: color,
                              ),
                            )
                          : Icon(
                              icon,
                              size: isPhone ? 18 : 22,
                              color: isFocused ? color : color,
                            ),
                    ),
                    SizedBox(width: isPhone ? 12 : 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              color: isFocused ? color : Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: isPhone ? 14 : 18,
                              letterSpacing: 0.3,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: TextStyle(
                              color: isFocused
                                  ? color.withValues(alpha: 0.8)
                                  : Colors.white.withValues(alpha: 0.7),
                              fontSize: isPhone ? 12 : 15,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      FontAwesomeIcons.chevronRight,
                      size: isPhone ? 14 : 18,
                      color: isFocused
                          ? color
                          : Colors.white.withValues(alpha: 0.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool _isExpired() {
    if (_expireDate == null || _expireDate == 'Not available') return false;

    try {
      // Parse the date string (format: DD/MM/YYYY)
      final parts = _expireDate!.split('/');
      if (parts.length == 3) {
        final day = int.parse(parts[0]);
        final month = int.parse(parts[1]);
        final year = int.parse(parts[2]);
        final expireDate = DateTime(year, month, day);
        return DateTime.now().isAfter(expireDate);
      }
    } catch (e) {
      return false;
    }
    return false;
  }

  void _showNetworkTools() {
    final isPhone = _isPhone(context);
    final networkMonitor = NetworkMonitor();

    // Start monitoring to get current network status
    networkMonitor.startMonitoring();

    // State variables for the dialog
    double currentSpeed = networkMonitor.getCurrentSpeed();
    NetworkQuality currentQuality = networkMonitor.getCurrentQuality();
    String recommendedQuality = networkMonitor.getRecommendedQuality();
    bool _isRunningTest = false;
    bool _isLoadingInitial = true;
    SpeedTestResult? _lastTestResult;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          // Run initial speed test when dialog opens
          if (_isLoadingInitial && !_isRunningTest) {
            _isRunningTest = true;
            networkMonitor.runSpeedTest().then((result) {
              final speed = result.downloadSpeed;
              final quality = networkMonitor.getCurrentQuality();
              final recommended = networkMonitor.getRecommendedQuality();

              setDialogState(() {
                currentSpeed = speed;
                currentQuality = quality;
                recommendedQuality = recommended;
                _isLoadingInitial = false;
                _isRunningTest = false;
              });
            }).catchError((e) {
              setDialogState(() {
                _isLoadingInitial = false;
                _isRunningTest = false;
              });
            });
          }

          return AlertDialog(
            backgroundColor: AppTheme.surfaceDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(isPhone ? 16 : 20),
            ),
            title: Row(
              children: [
                Icon(FontAwesomeIcons.wifi, color: AppTheme.primaryGreen),
                SizedBox(width: 12),
                Text('Network Tools', style: TextStyle(color: Colors.white)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Current Network Status
                  if (_isLoadingInitial)
                    Center(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Column(
                          children: [
                            CircularProgressIndicator(
                                color: AppTheme.primaryGreen),
                            SizedBox(height: 16),
                            Text(
                              'Testing network...',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: isPhone ? 12 : 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    _buildNetworkInfoCard(
                      'Current Speed',
                      '${currentSpeed.toStringAsFixed(2)} Mbps',
                      currentQuality.color,
                      isPhone: isPhone,
                    ),
                    SizedBox(height: isPhone ? 12 : 16),
                    _buildNetworkInfoCard(
                      'Connection Quality',
                      currentQuality.displayName,
                      currentQuality.color,
                      isPhone: isPhone,
                    ),
                    SizedBox(height: isPhone ? 12 : 16),
                    _buildNetworkInfoCard(
                      'Recommended Quality',
                      recommendedQuality,
                      AppTheme.primaryGreen,
                      isPhone: isPhone,
                    ),
                  ],
                  if (!_isLoadingInitial) ...[
                    SizedBox(height: isPhone ? 16 : 20),

                    // Speed Test Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isRunningTest
                            ? null
                            : () async {
                                setDialogState(() => _isRunningTest = true);

                                final result =
                                    await networkMonitor.runSpeedTest();

                                // Update current values with test results
                                final updatedSpeed = result.downloadSpeed;
                                final updatedQuality =
                                    networkMonitor.getCurrentQuality();
                                final updatedRecommended =
                                    networkMonitor.getRecommendedQuality();

                                setDialogState(() {
                                  _isRunningTest = false;
                                  _lastTestResult = result;
                                  currentSpeed = updatedSpeed;
                                  currentQuality = updatedQuality;
                                  recommendedQuality = updatedRecommended;
                                });
                              },
                        icon: _isRunningTest
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : Icon(FontAwesomeIcons.gaugeHigh),
                        label: Text(
                            _isRunningTest ? 'Testing...' : 'Run Speed Test'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryGreen,
                          foregroundColor: Colors.white,
                          padding:
                              EdgeInsets.symmetric(vertical: isPhone ? 12 : 16),
                        ),
                      ),
                    ),
                  ],

                  // Last Test Results
                  if (_lastTestResult != null && !_isLoadingInitial) ...[
                    SizedBox(height: isPhone ? 16 : 20),
                    Divider(color: Colors.white.withValues(alpha: 0.2)),
                    SizedBox(height: isPhone ? 12 : 16),
                    Text(
                      'Last Test Results',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isPhone ? 14 : 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: isPhone ? 12 : 16),
                    _buildNetworkInfoCard(
                      'Download Speed',
                      '${_lastTestResult!.downloadSpeed.toStringAsFixed(2)} Mbps',
                      Colors.green,
                      isPhone: isPhone,
                    ),
                    SizedBox(height: isPhone ? 8 : 12),
                    _buildNetworkInfoCard(
                      'Upload Speed',
                      '${_lastTestResult!.uploadSpeed.toStringAsFixed(2)} Mbps',
                      Colors.blue,
                      isPhone: isPhone,
                    ),
                    SizedBox(height: isPhone ? 8 : 12),
                    _buildNetworkInfoCard(
                      'Ping',
                      '${_lastTestResult!.ping.toStringAsFixed(0)} ms',
                      Colors.orange,
                      isPhone: isPhone,
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  networkMonitor.stopMonitoring();
                  Navigator.of(context).pop();
                },
                child: Text('Close',
                    style: TextStyle(color: AppTheme.primaryGreen)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildNetworkInfoCard(String label, String value, Color color,
      {bool isPhone = false}) {
    return Container(
      padding: EdgeInsets.all(isPhone ? 12 : 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(isPhone ? 8 : 12),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: isPhone ? 13 : 15,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: isPhone ? 14 : 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
