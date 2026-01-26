import '../../../../core/exports/app_exports.dart';
import '../../../../core/utils/parental_control_helper.dart';

class LiveTVScreen extends StatefulWidget {
  const LiveTVScreen({super.key});

  @override
  State<LiveTVScreen> createState() => _LiveTVScreenState();
}

class _LiveTVScreenState extends State<LiveTVScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _categoryScrollController = ScrollController();
  final ScrollController _gridScrollController = ScrollController();

  List<CategoryModel> _categories = [];
  List<LiveChannelModel> _channels = [];
  List<LiveChannelModel> _filteredChannels = [];

  bool _isLoading = true;
  String? _selectedCategoryId;
  bool _showFavoritesOnly = false;
  String? _connectionError;

  // Remote control state
  int _focusedChannelIndex = 0;
  int _focusedCategoryIndex =
      -1; // -1 = none, 0 = all, 1 = favorites, 2+ = categories
  bool _isSearchFocused = false;
  bool _showSearchClear = false;

  @override
  void initState() {
    super.initState();

    _loadUserInfo();
    _loadContent();

    // Listen to search focus changes
    _searchFocusNode.addListener(_onSearchFocusChanged);

    // Listen to search text changes
    _searchController.addListener(_onSearchTextChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Set orientation after dependencies are available
    _setOrientation();
  }

  void _setOrientation() {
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

  void _onSearchTextChanged() {
    setState(() {
      _showSearchClear = _searchController.text.isNotEmpty;
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchTextChanged);
    _searchFocusNode.removeListener(_onSearchFocusChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    _categoryScrollController.dispose();
    _gridScrollController.dispose();
    // Restore all orientations
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  bool _isPhone(BuildContext context) {
    return ResponsiveHelper.isPhone(context);
  }

  int _getGridColumns(BuildContext context) {
    return ResponsiveHelper.getGridColumns(
      context,
      phone: 4,
      tablet: 5,
      laptop: 6,
      tv: 8,
    );
  }

  void _onSearchFocusChanged() {
    setState(() {
      _isSearchFocused = _searchFocusNode.hasFocus;
    });
  }

  void _loadUserInfo() {
    // User info loading is handled by AppTopBar if needed
    // No need to store _userName here since it's not used
  }

  Future<void> _loadContent() async {
    // First, try to load from cache
    _loadFromCache();

    // Then load fresh data from API
    await _loadFromApi();
  }

  void _loadFromCache() {
    try {
      // Load categories from cache first (fast)
      final cachedCategories = StorageHelper.getCachedLiveCategories();
      if (cachedCategories != null) {
        final hiddenCategoryIds =
            StorageHelper.getHiddenCategories('live').toSet();
        final visibleCategories = cachedCategories
            .where((cat) =>
                !hiddenCategoryIds.contains(cat['category_id']?.toString()))
            .map((json) => CategoryModel.fromJson(json))
            .where((cat) => !ParentalControlHelper.isAdultContent(
                  contentName: cat.categoryName,
                  categoryId: cat.categoryId,
                  type: 'live',
                ))
            .toList();

        // Sort categories: adult categories go to the end
        visibleCategories.sort((a, b) {
          final aIsAdult = _isAdultCategory(a.categoryName);
          final bIsAdult = _isAdultCategory(b.categoryName);

          // If one is adult and the other isn't, adult goes to the end
          if (aIsAdult && !bIsAdult) return 1;
          if (!aIsAdult && bIsAdult) return -1;

          // Otherwise, sort alphabetically
          return a.categoryName
              .toLowerCase()
              .compareTo(b.categoryName.toLowerCase());
        });

        setState(() {
          _categories = visibleCategories;
        });
      }

      // Load channels from cache
      final cachedChannels = StorageHelper.getCachedLiveChannels();
      if (cachedChannels != null) {
        final hiddenCategoryIds =
            StorageHelper.getHiddenCategories('live').toSet();
        final visibleChannels = cachedChannels
            .where((channel) =>
                !hiddenCategoryIds.contains(channel['category_id']?.toString()))
            .map((json) => LiveChannelModel.fromJson(json))
            .where((channel) => !ParentalControlHelper.isAdultContent(
                  contentName: channel.name,
                  categoryId: channel.categoryId,
                  type: 'live',
                ))
            .toList();
        setState(() {
          _channels = visibleChannels;
          _filteredChannels = visibleChannels;
          _isLoading = false;
        });
      }
    } catch (e) {}
  }

  Future<void> _loadFromApi() async {
    if (_channels.isEmpty) {
      setState(() {
        _isLoading = true;
        _connectionError = null;
      });
    }

    try {
      // Load categories and channels in parallel for faster loading
      final results = await Future.wait([
        _apiService.getLiveCategories(),
        _apiService.getLiveStreams(),
      ]);

      final categories = results[0] as List<CategoryModel>;
      final channels = results[1] as List<LiveChannelModel>;

      // Filter out hidden categories
      final hiddenCategoryIds =
          StorageHelper.getHiddenCategories('live').toSet();
      final visibleCategories = categories
          .where((cat) =>
              !hiddenCategoryIds.contains(cat.categoryId) &&
              !ParentalControlHelper.isAdultContent(
                contentName: cat.categoryName,
                categoryId: cat.categoryId,
                type: 'live',
              ))
          .toList();

      // Sort categories: adult categories go to the end
      visibleCategories.sort((a, b) {
        final aIsAdult = _isAdultCategory(a.categoryName);
        final bIsAdult = _isAdultCategory(b.categoryName);

        // If one is adult and the other isn't, adult goes to the end
        if (aIsAdult && !bIsAdult) return 1;
        if (!aIsAdult && bIsAdult) return -1;

        // Otherwise, sort alphabetically
        return a.categoryName
            .toLowerCase()
            .compareTo(b.categoryName.toLowerCase());
      });

      // Filter out channels from hidden categories
      final visibleChannels = channels
          .where((channel) =>
              !hiddenCategoryIds.contains(channel.categoryId) &&
              !ParentalControlHelper.isAdultContent(
                contentName: channel.name,
                categoryId: channel.categoryId,
                type: 'live',
              ))
          .toList();

      // Show categories immediately (don't wait for channels to save)
      if (mounted) {
        setState(() {
          _categories = visibleCategories;
          // Also update channels if we have them, don't wait for cache
          _channels = visibleChannels;
          _filteredChannels = visibleChannels;
          _isLoading = false;
          _connectionError = null;
        });
      }

      // Save to cache in background (fire and forget/non-blocking)
      Future.wait([
        StorageHelper.saveLiveCategories(
          categories.map((e) => e.toJson()).toList(),
        ),
        StorageHelper.saveLiveChannels(
          channels.map((e) => e.toJson()).toList(),
        ),
      ]).catchError((e) {
        // Ignore cache errors
      });
    } catch (e) {
      // Only show error if we have no cached data
      if (_channels.isEmpty) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            if (ConnectionHelper.isConnectionError(e)) {
              _connectionError = ConnectionHelper.getErrorMessage(e);
            }
          });
        }
      } else {
        // We have cached data, just stop loading
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  bool _isAdultCategory(String categoryName) {
    final lowerName = categoryName.toLowerCase();
    final adultKeywords = [
      'adult',
      'xxx',
      'porn',
      '18+',
      '+18',
      'erotic',
      'sex',
      'mature',
    ];

    return adultKeywords.any((keyword) => lowerName.contains(keyword));
  }

  int _getFavoriteChannelsCount() {
    final favoriteIds = StorageHelper.getFavorites().toSet();
    return _channels
        .where((channel) => favoriteIds.contains(channel.streamId))
        .length;
  }

  void _filterChannels(String? categoryId, {bool favoritesOnly = false}) {
    setState(() {
      _selectedCategoryId = categoryId;
      _showFavoritesOnly = favoritesOnly;

      if (favoritesOnly) {
        // Show only favorites - normalize to string for consistent comparison
        final favoriteIds = StorageHelper.getFavorites().toSet();
        _filteredChannels = _channels
            .where((channel) => favoriteIds.contains(channel.streamId))
            .toList();
      } else if (categoryId == null) {
        _filteredChannels = _channels;
      } else {
        _filteredChannels = _channels
            .where((channel) => channel.categoryId == categoryId)
            .toList();
      }
      _searchChannels(_searchController.text);

      // Reset focus to first channel when filtering
      _focusedChannelIndex = 0;
      _scrollToFocusedChannel();
    });
  }

  void _searchChannels(String query) {
    setState(() {
      List<LiveChannelModel> baseChannels;

      if (_showFavoritesOnly) {
        // Filter by favorites - normalize to string for consistent comparison
        final favoriteIds = StorageHelper.getFavorites().toSet();
        baseChannels = _channels
            .where((channel) => favoriteIds.contains(channel.streamId))
            .toList();
      } else if (_selectedCategoryId == null) {
        baseChannels = _channels;
      } else {
        baseChannels = _channels
            .where((channel) => channel.categoryId == _selectedCategoryId)
            .toList();
      }

      if (query.isEmpty) {
        _filteredChannels = baseChannels;
      } else {
        _filteredChannels = baseChannels
            .where((channel) =>
                channel.name.toLowerCase().contains(query.toLowerCase()))
            .toList();
      }

      // Reset focus to first channel when searching
      _focusedChannelIndex = 0;
      _scrollToFocusedChannel();
    });
  }

  // Remote control navigation handlers
  void _handleRemoteNavigation(RawKeyEvent event) {
    RemoteControlHelper.handleNavigation(
      event: event,
      onKey: (key) {
        // Handle search input separately
        if (_isSearchFocused) {
          if (key == LogicalKeyboardKey.arrowDown ||
              key == LogicalKeyboardKey.escape) {
            _searchFocusNode.unfocus();
            setState(() {
              _focusedCategoryIndex = 0;
            });
          }
          return;
        }

        // Navigation in category bar
        if (_focusedCategoryIndex >= 0) {
          _handleCategoryNavigation(key);
          return;
        }

        // Navigation in channel grid
        _handleChannelGridNavigation(key);
      },
    );
  }

  void _handleCategoryNavigation(LogicalKeyboardKey key) {
    final totalCategories =
        2 + _categories.length; // All + Favorites + categories

    if (key == LogicalKeyboardKey.arrowLeft) {
      setState(() {
        _focusedCategoryIndex =
            (_focusedCategoryIndex - 1).clamp(0, totalCategories - 1);
        _scrollToFocusedCategory();
      });
    } else if (key == LogicalKeyboardKey.arrowRight) {
      setState(() {
        _focusedCategoryIndex =
            (_focusedCategoryIndex + 1).clamp(0, totalCategories - 1);
        _scrollToFocusedCategory();
      });
    } else if (key == LogicalKeyboardKey.arrowDown) {
      // Move to channel grid
      setState(() {
        _focusedCategoryIndex = -1;
        _focusedChannelIndex = 0;
      });
    } else if (key == LogicalKeyboardKey.arrowUp) {
      // Move to search
      _searchFocusNode.requestFocus();
    } else if (key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter) {
      _selectCategory(_focusedCategoryIndex);
    }
  }

  void _handleChannelGridNavigation(LogicalKeyboardKey key) {
    if (_filteredChannels.isEmpty) return;

    final gridColumns = _getGridColumns(context);
    final totalChannels = _filteredChannels.length;

    // Use helper for grid navigation
    final newIndex = RemoteControlHelper.navigateGrid(
      key: key,
      currentIndex: _focusedChannelIndex,
      totalItems: totalChannels,
      columns: gridColumns,
    );

    if (newIndex != null) {
      setState(() {
        _focusedChannelIndex = newIndex;
        _scrollToFocusedChannel();
      });
    } else if (key == LogicalKeyboardKey.arrowUp) {
      // Move to category bar when can't go up
      setState(() {
        _focusedCategoryIndex = _selectedCategoryId == null
            ? (_showFavoritesOnly ? 1 : 0)
            : _categories
                    .indexWhere((c) => c.categoryId == _selectedCategoryId) +
                2;
      });
    } else if (RemoteControlHelper.isSelectionKey(key)) {
      _playChannel(_filteredChannels[_focusedChannelIndex]);
    } else if (key == LogicalKeyboardKey.keyF ||
        key == LogicalKeyboardKey.mediaRecord) {
      _toggleFavorite(_filteredChannels[_focusedChannelIndex]);
    }
  }

  void _selectCategory(int index) {
    if (index == 0) {
      // All
      _filterChannels(null, favoritesOnly: false);
    } else if (index == 1) {
      // Favorites
      _filterChannels(null, favoritesOnly: true);
    } else {
      // Specific category
      final category = _categories[index - 2];
      _filterChannels(category.categoryId, favoritesOnly: false);
    }
  }

  void _scrollToFocusedCategory() {
    if (!_categoryScrollController.hasClients) return;

    final itemWidth = ResponsiveHelper.getValue(
      context: context,
      phone: 100.0,
      tablet: 120.0,
      laptop: 140.0,
      tv: 160.0,
    );
    final padding = ResponsiveHelper.getHorizontalPadding(context);
    final scrollOffset = (_focusedCategoryIndex * itemWidth) - padding;

    RemoteControlHelper.smoothScrollTo(
      controller: _categoryScrollController,
      position: scrollOffset,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
  }

  void _scrollToFocusedChannel() {
    if (!_gridScrollController.hasClients || _filteredChannels.isEmpty) return;

    final isPhone = _isPhone(context);
    final gridColumns = _getGridColumns(context);
    final itemHeight = ResponsiveHelper.getValue(
      context: context,
      phone: 200.0,
      tablet: 220.0,
      laptop: 240.0,
      tv: 260.0,
    );
    final spacing = ResponsiveHelper.getSpacing(context,
        phone: 10.0, tablet: 15.0, laptop: 20.0, tv: 24.0);
    final padding = ResponsiveHelper.getVerticalPadding(context);

    final currentRow = _focusedChannelIndex ~/ gridColumns;
    final scrollOffset = (currentRow * (itemHeight + spacing)) - padding;

    RemoteControlHelper.smoothScrollTo(
      controller: _gridScrollController,
      position: scrollOffset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _playChannel(LiveChannelModel channel) async {
    // Check parental controls - only block if content is adult
    if (ParentalControlHelper.shouldBlockAccess(
      contentName: channel.name,
      categoryId: channel.categoryId,
      type: 'live',
    )) {
      final verified = await ParentalControlHelper.verifyPin(context);
      if (!verified) {
        return; // PIN verification failed, don't play
      }
    }

    // Unlock orientation before navigating to player so it can force landscape
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Small delay to ensure orientation is unlocked before navigation
    Future.delayed(const Duration(milliseconds: 50), () {
      Get.toNamed('/player', arguments: {
        'type': 'live',
        'id': channel.streamId,
        'title': channel.name,
        'url': _apiService.buildLiveStreamUrl(channel.streamId),
        'icon': channel.streamIcon,
        'hasCatchup': channel.hasCatchup,
      });
    });
  }

  void _toggleFavorite(LiveChannelModel channel) async {
    final isFavorite = StorageHelper.isFavorite(channel.streamId);
    if (isFavorite) {
      await StorageHelper.removeFromFavorites(channel.streamId);
    } else {
      await StorageHelper.addToFavorites(channel.streamId);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = _isPhone(context);

    return RawKeyboardListener(
      focusNode: FocusNode(),
      autofocus: true,
      onKey: _handleRemoteNavigation,
      child: Scaffold(
        body: Container(
          color: AppTheme.backgroundDark,
          child: Column(
            children: [
              // Top Bar (with back button on phones)
              _buildTopBar(isPhone: isPhone),

              // Content
              Expanded(
                child: _isLoading ? _buildLoadingState() : _buildContent(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar({bool isPhone = false}) {
    if (isPhone) {
      // For phones: show back button and search field
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: AppTheme.backgroundDark.withValues(alpha: 0.95),
          border: Border(
            bottom: BorderSide(
              color: Colors.white.withValues(alpha: 0.05),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // First row: Back button, Title, Refresh button
            Row(
              children: [
                // Back Button
                InkWell(
                  onTap: () {
                    Get.offAllNamed('/home');
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      FontAwesomeIcons.arrowLeft,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Title
                const Expanded(
                  child: Text(
                    'Live TV',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                // EPG Timeline Button
                IconButton(
                  icon: const Icon(
                    FontAwesomeIcons.calendarDays,
                    color: Colors.white,
                    size: 16,
                  ),
                  onPressed: () {
                    Get.toNamed('/epg-timeline', arguments: {
                      'channels': _channels,
                      'selectedChannel': _filteredChannels.isNotEmpty &&
                              _focusedChannelIndex < _filteredChannels.length
                          ? _filteredChannels[_focusedChannelIndex]
                          : null,
                    });
                  },
                  tooltip: 'EPG Timeline',
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 4),
                // Refresh Button
                IconButton(
                  icon: const Icon(
                    FontAwesomeIcons.arrowsRotate,
                    color: Colors.white,
                    size: 16,
                  ),
                  onPressed: _loadFromApi,
                  tooltip: 'Refresh',
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            // Second row: Search field
            const SizedBox(height: 6),
            Container(
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                onChanged: _searchChannels,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: InputDecoration(
                  hintText: 'Search channels...',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                  ),
                  prefixIcon: Icon(
                    FontAwesomeIcons.magnifyingGlass,
                    color: Colors.white.withValues(alpha: 0.7),
                    size: 14,
                  ),
                  suffixIcon: _showSearchClear
                      ? IconButton(
                          icon: Icon(
                            FontAwesomeIcons.xmark,
                            color: Colors.white.withValues(alpha: 0.7),
                            size: 12,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            _searchChannels('');
                          },
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // For larger screens: use the standard AppTopBar
    return AppTopBar(
      title: 'Live TV',
      searchController: _searchController,
      searchHint: 'Search channels... (Press Up to focus)',
      onSearchChanged: _searchChannels,
      onRefresh: _loadFromApi,
      onEpg: () {
        Get.toNamed('/epg-timeline', arguments: {
          'channels': _channels,
          'selectedChannel': _filteredChannels.isNotEmpty &&
                  _focusedChannelIndex < _filteredChannels.length
              ? _filteredChannels[_focusedChannelIndex]
              : null,
        });
      },
      showEpg: true,
      searchFocusNode: _searchFocusNode,
      showBackButton: true,
      onBack: () => Get.offAllNamed('/home'),
    );
  }

  Widget _buildLoadingState() {
    return const AppLoadingState(message: 'Loading channels...');
  }

  Widget _buildContent() {
    if (_channels.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Categories Filter
        if (_categories.isNotEmpty) _buildCategoryFilter(),

        // Channel Count & Instructions

        // Channels Grid
        Expanded(
          child: _filteredChannels.isEmpty
              ? const AppNoResultsState(
                  title: 'No Channels Found',
                  subtitle: 'Try a different search or category',
                )
              : _buildChannelsGrid(),
        ),
      ],
    );
  }

  Widget _buildCategoryFilter() {
    final isPhone = _isPhone(context);
    return Container(
      height: isPhone ? 45 : 60,
      padding: EdgeInsets.symmetric(
        horizontal: isPhone ? 16 : 30,
        vertical: isPhone ? 6 : 8,
      ),
      child: Row(
        children: [
          // EPG Timeline Button (more visible)
          Container(
            margin: EdgeInsets.only(right: isPhone ? 8 : 12),
            child: InkWell(
              onTap: () {
                Get.toNamed('/epg-timeline', arguments: {
                  'channels': _channels,
                  'selectedChannel': _filteredChannels.isNotEmpty &&
                          _focusedChannelIndex < _filteredChannels.length
                      ? _filteredChannels[_focusedChannelIndex]
                      : null,
                });
              },
              borderRadius: BorderRadius.circular(isPhone ? 8 : 12),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isPhone ? 10 : 14,
                  vertical: isPhone ? 6 : 8,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(isPhone ? 8 : 12),
                  border: Border.all(
                    color: AppTheme.primaryGreen,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      FontAwesomeIcons.calendarDays,
                      color: AppTheme.primaryGreen,
                      size: isPhone ? 14 : 16,
                    ),
                    SizedBox(width: isPhone ? 6 : 8),
                    Text(
                      'EPG',
                      style: TextStyle(
                        color: AppTheme.primaryGreen,
                        fontSize: isPhone ? 12 : 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Categories List
          Expanded(
            child: ListView(
              controller: _categoryScrollController,
              scrollDirection: Axis.horizontal,
              children: [
                // All Button
                _buildCategoryChip(
                  label: 'All (${_channels.length})',
                  isSelected:
                      _selectedCategoryId == null && !_showFavoritesOnly,
                  isFocused: _focusedCategoryIndex == 0,
                  onTap: () => _filterChannels(null, favoritesOnly: false),
                  isPhone: isPhone,
                ),
                SizedBox(width: isPhone ? 8 : 12),

                // Favorites Button
                _buildCategoryChip(
                  label: 'Favorites (${_getFavoriteChannelsCount()})',
                  isSelected: _showFavoritesOnly,
                  isFocused: _focusedCategoryIndex == 1,
                  onTap: () => _filterChannels(null, favoritesOnly: true),
                  icon: FontAwesomeIcons.heart,
                  isPhone: isPhone,
                ),
                SizedBox(width: isPhone ? 8 : 12),

                // Category Buttons
                ..._categories.asMap().entries.map((entry) {
                  final index = entry.key;
                  final category = entry.value;
                  return Padding(
                    padding: EdgeInsets.only(right: isPhone ? 8 : 12),
                    child: _buildCategoryChip(
                      label: category.categoryName,
                      isSelected: _selectedCategoryId == category.categoryId,
                      isFocused: _focusedCategoryIndex == index + 2,
                      onTap: () => _filterChannels(category.categoryId,
                          favoritesOnly: false),
                      isPhone: isPhone,
                    ),
                  );
                }).toList(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip({
    required String label,
    required bool isSelected,
    required bool isFocused,
    required VoidCallback onTap,
    IconData? icon,
    bool isPhone = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(isPhone ? 16 : 20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: isPhone ? 12 : 20,
          vertical: isPhone ? 6 : 10,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryGreen
              : (isFocused
                  ? Colors.white.withValues(alpha: 0.15)
                  : Colors.white.withValues(alpha: 0.05)),
          borderRadius: BorderRadius.circular(isPhone ? 16 : 20),
          border: Border.all(
            color: isFocused ? AppTheme.primaryGreen : Colors.transparent,
            width: isPhone ? 1.5 : 2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                color: Colors.white,
                size: isPhone ? 11 : 14,
              ),
              SizedBox(width: isPhone ? 6 : 8),
            ],
            Text(
              label,
              style: TextStyle(
                color: Colors.white,
                fontSize: isPhone ? 11 : 14,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChannelsGrid() {
    final isPhone = _isPhone(context);
    final columns = _getGridColumns(context);
    final horizontalPadding = ResponsiveHelper.getHorizontalPadding(context);
    final verticalPadding = ResponsiveHelper.getVerticalPadding(context);
    final spacing = ResponsiveHelper.getSpacing(context,
        phone: 10.0, tablet: 15.0, laptop: 20.0, tv: 24.0);

    return GridView.builder(
      controller: _gridScrollController,
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: verticalPadding,
      ),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        childAspectRatio: ResponsiveHelper.getValue(
          context: context,
          phone: 0.75,
          tablet: 0.78,
          laptop: 0.8,
          tv: 0.82,
        ),
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
      ),
      itemCount: _filteredChannels.length,
      itemBuilder: (context, index) {
        final channel = _filteredChannels[index];
        final isFocused = !_isSearchFocused &&
            _focusedCategoryIndex < 0 &&
            _focusedChannelIndex == index;
        return _buildChannelCard(channel, isFocused, isPhone: isPhone);
      },
    );
  }

  Widget _buildChannelCard(LiveChannelModel channel, bool isFocused,
      {bool isPhone = false}) {
    final isFavorite = StorageHelper.isFavorite(channel.streamId);
    final isAdultContent = ParentalControlHelper.isParentalControlEnabled() &&
        ParentalControlHelper.isAdultContent(
          contentName: channel.name,
          categoryId: channel.categoryId,
          type: 'live',
        );

    return InkWell(
      onTap: () => _playChannel(channel),
      borderRadius: BorderRadius.circular(isPhone ? 8 : 12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        transform: Matrix4.identity()
          ..scale(
            RemoteControlHelper.getFocusScale(
              isFocused,
              scale: ResponsiveHelper.getValue(
                context: context,
                phone: 1.03,
                tablet: 1.04,
                laptop: 1.05,
                tv: 1.06,
              ),
            ),
          ),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(isPhone ? 8 : 12),
          border: Border.all(
            color: isFocused ? AppTheme.primaryGreen : Colors.transparent,
            width: RemoteControlHelper.getFocusBorderWidth(
              isFocused,
              width: ResponsiveHelper.getValue(
                context: context,
                phone: 2.0,
                tablet: 2.5,
                laptop: 3.0,
                tv: 3.5,
              ),
            ),
          ),
          boxShadow: [
            ...RemoteControlHelper.getFocusShadow(
              isFocused,
              AppTheme.primaryGreen,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: isPhone ? 6 : 10,
              offset: Offset(0, isPhone ? 3 : 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Channel Logo
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(isPhone ? 8 : 12),
                  ),
                ),
                child: Stack(
                  children: [
                    // Logo Image
                    if (channel.streamIcon.isNotEmpty)
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(isPhone ? 8 : 12),
                          ),
                          child: CachedNetworkImage(
                            imageUrl: channel.streamIcon,
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.contain,
                            placeholder: (context, url) => Center(
                              child: LoadingAnimationWidget.staggeredDotsWave(
                                color: AppTheme.primaryGreen,
                                size: isPhone ? 20 : 30,
                              ),
                            ),
                            errorWidget: (context, url, error) => Center(
                              child: Icon(
                                FontAwesomeIcons.tv,
                                color: Colors.white.withValues(alpha: 0.3),
                                size: isPhone ? 28 : 40,
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      Center(
                        child: Icon(
                          FontAwesomeIcons.tv,
                          color: Colors.white.withValues(alpha: 0.3),
                          size: isPhone ? 28 : 40,
                        ),
                      ),

                    // Live Badge
                    Positioned(
                      top: isPhone ? 4 : 8,
                      left: isPhone ? 4 : 8,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isPhone ? 5 : 8,
                          vertical: isPhone ? 2 : 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(isPhone ? 3 : 4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.circle,
                              color: Colors.white,
                              size: isPhone ? 6 : 8,
                            ),
                            SizedBox(width: isPhone ? 3 : 4),
                            Text(
                              'LIVE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isPhone ? 8 : 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Favorite Button
                    Positioned(
                      top: isPhone ? 4 : 8,
                      right: channel.hasCatchup
                          ? (isPhone ? 28 : 40)
                          : (isPhone ? 4 : 8),
                      child: InkWell(
                        onTap: () => _toggleFavorite(channel),
                        child: Container(
                          padding: EdgeInsets.all(isPhone ? 4 : 6),
                          decoration: BoxDecoration(
                            color: isFavorite
                                ? AppTheme.favoriteRed
                                : Colors.black.withValues(alpha: 0.5),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isFavorite
                                ? FontAwesomeIcons.solidHeart
                                : FontAwesomeIcons.heart,
                            color: Colors.white,
                            size: isPhone ? 10 : 14,
                          ),
                        ),
                      ),
                    ),

                    // Catchup Badge
                    if (channel.hasCatchup)
                      Positioned(
                        top: isPhone ? 4 : 8,
                        right: isPhone ? 4 : 8,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isPhone ? 4 : 6,
                            vertical: isPhone ? 2 : 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryGreen,
                            borderRadius:
                                BorderRadius.circular(isPhone ? 3 : 4),
                          ),
                          child: Icon(
                            FontAwesomeIcons.clockRotateLeft,
                            color: Colors.white,
                            size: isPhone ? 8 : 10,
                          ),
                        ),
                      ),

                    // Parental Control Icon (PIN Lock) - Bottom Right
                    if (isAdultContent)
                      Positioned(
                        bottom: isPhone ? 4 : 8,
                        right: isPhone ? 4 : 8,
                        child: Container(
                          padding: EdgeInsets.all(isPhone ? 5 : 7),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white,
                              width: isPhone ? 1.5 : 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.4),
                                blurRadius: isPhone ? 4 : 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            FontAwesomeIcons.shield,
                            color: Colors.white,
                            size: isPhone ? 10 : 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Channel Name & Catch-up Indicator
            Container(
              padding: EdgeInsets.all(isPhone ? 6 : 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    channel.name,
                    maxLines: isPhone ? 1 : 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isPhone ? 10 : 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  // Catch-up text indicator below channel name
                  if (channel.hasCatchup) ...[
                    SizedBox(height: isPhone ? 2 : 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          FontAwesomeIcons.clockRotateLeft,
                          color: AppTheme.primaryGreen,
                          size: isPhone ? 8 : 10,
                        ),
                        SizedBox(width: isPhone ? 3 : 4),
                        Text(
                          'Catch-up',
                          style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontSize: isPhone ? 8 : 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return AppEmptyState(
      icon: _connectionError != null
          ? FontAwesomeIcons.triangleExclamation
          : FontAwesomeIcons.tv,
      title: _connectionError ?? 'No Channels Available',
      subtitle: _connectionError != null
          ? 'Please check:\n• Your internet connection\n• Server URL is correct\n• Server is online'
          : null,
      onRetry: _connectionError != null ? _loadFromApi : null,
      retryLabel: 'Retry',
    );
  }
}
