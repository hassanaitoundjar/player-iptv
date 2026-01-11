import '../../../../core/exports/app_exports.dart';

class SeriesScreen extends StatefulWidget {
  const SeriesScreen({super.key});

  @override
  State<SeriesScreen> createState() => _SeriesScreenState();
}

class _SeriesScreenState extends State<SeriesScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _categoryScrollController = ScrollController();
  final ScrollController _gridScrollController = ScrollController();

  List<CategoryModel> _categories = [];
  List<SeriesModel> _series = [];
  List<SeriesModel> _filteredSeries = [];

  bool _isLoading = true;
  String? _selectedCategoryId;
  bool _showFavoritesOnly = false;

  // Caching state
  final Set<String> _loadedCategoryIds = {};
  bool _allSeriesLoaded = false;

  // Remote control state
  int _focusedSeriesIndex = 0;
  int _focusedCategoryIndex =
      -1; // -1 = none, 0 = all, 1 = favorites, 2+ = categories
  bool _isSearchFocused = false;
  bool _showSearchClear = false;
  static const int _gridColumns = 6;
  static const int _gridColumnsPhone = 4; // 4 columns on phones in portrait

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
    RemoteControlHelper.dispose();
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
  }

  Future<void> _loadContent() async {
    // First, try to load from cache
    _loadFromCache();

    // Only show loading if we don't have cached data
    final hasCachedData = _series.isNotEmpty || _categories.isNotEmpty;

    // Then load fresh data from API (silently if cache exists)
    await _loadFromApi(showLoading: !hasCachedData);
  }

  void _loadFromCache() {
    try {
      // Load categories from cache first (fast)
      final cachedCategories = StorageHelper.getCachedSeriesCategories();
      if (cachedCategories != null) {
        final hiddenCategoryIds =
            StorageHelper.getHiddenCategories('series').toSet();
        final visibleCategories = cachedCategories
            .where((cat) =>
                !hiddenCategoryIds.contains(cat['category_id']?.toString()))
            .map((json) => CategoryModel.fromJson(json))
            .toList();
        setState(() {
          _categories = visibleCategories;
        });
      }

      // Load series from cache
      final cachedSeries = StorageHelper.getCachedSeries();
      if (cachedSeries != null && cachedSeries.isNotEmpty) {
        final hiddenCategoryIds =
            StorageHelper.getHiddenCategories('series').toSet();
        final visibleSeries = cachedSeries
            .where((series) =>
                !hiddenCategoryIds.contains(series['category_id']?.toString()))
            .map((json) => SeriesModel.fromJson(json))
            .toList();
        setState(() {
          _series = visibleSeries;

          // Populate loaded categories from cache
          _loadedCategoryIds.clear();
          for (var item in visibleSeries) {
            _loadedCategoryIds.add(item.categoryId);
          }

          // Show all cached series initially
          _filteredSeries = visibleSeries;
          _isLoading = false;
        });
      }
    } catch (e) {
      // Error loading from cache
    }
  }

  Future<void> _loadFromApi({bool showLoading = true}) async {
    if (showLoading && _series.isEmpty) {
      if (mounted) {
        setState(() {
          _isLoading = true;
          // Clear cache trackers on full refresh
          if (!showLoading) {
            // If we are refreshing silently or explicitly, we might want to clear loaded flags
            // to force fresh data. But _loadFromApi is usually 'initial load' or 'refresh'.
            _loadedCategoryIds.clear();
            _allSeriesLoaded = false;
          }
        });
      }
    }

    try {
      // Load categories first (fast)
      final categories = await _apiService.getSeriesCategories();

      // Filter out hidden categories
      final hiddenCategoryIds =
          StorageHelper.getHiddenCategories('series').toSet();
      final visibleCategories = categories
          .where((cat) => !hiddenCategoryIds.contains(cat.categoryId))
          .toList();

      // Save categories to cache immediately
      await StorageHelper.saveSeriesCategories(
        categories.map((e) => e.toJson()).toList(),
      );

      if (mounted) {
        setState(() {
          _categories = visibleCategories;
        });
      }

      // Auto-select and load first category
      if (visibleCategories.isNotEmpty && _selectedCategoryId == null) {
        if (mounted) {
          await _loadSeriesByCategory(visibleCategories.first.categoryId,
              showLoading: showLoading);
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadSeriesByCategory(String? categoryId,
      {bool showLoading = true}) async {
    // Check if we already have data for this category
    if (categoryId != null) {
      if (_allSeriesLoaded || _loadedCategoryIds.contains(categoryId)) {
        setState(() {
          _selectedCategoryId = categoryId;
          _isLoading = false;
          _filteredSeries =
              _series.where((s) => s.categoryId == categoryId).toList();

          // Reset focus
          _focusedSeriesIndex = 0;
          _scrollToFocusedSeries();
        });
        return;
      }
    } else {
      // "All" category
      if (_allSeriesLoaded) {
        setState(() {
          _selectedCategoryId = null;
          _isLoading = false;
          _filteredSeries = _series;

          // Reset focus
          _focusedSeriesIndex = 0;
          _scrollToFocusedSeries();
        });
        return;
      }
    }

    if (showLoading) {
      if (mounted) setState(() => _isLoading = true);
    }

    try {
      final series = await _apiService.getSeries(categoryId: categoryId);

      // Filter out series from hidden categories
      final hiddenCategoryIds =
          StorageHelper.getHiddenCategories('series').toSet();
      final visibleSeries = series
          .where((s) => !hiddenCategoryIds.contains(s.categoryId))
          .toList();

      if (mounted) {
        setState(() {
          if (categoryId == null) {
            // "All" category - replace all
            _series = visibleSeries;
            _filteredSeries = visibleSeries;
            _allSeriesLoaded = true;

            // Mark all categories as loaded
            _loadedCategoryIds.clear();
            for (var s in visibleSeries) {
              _loadedCategoryIds.add(s.categoryId);
            }
          } else {
            // Specific category - merge with existing
            _series.removeWhere((s) => s.categoryId == categoryId);
            _series.addAll(visibleSeries);
            _filteredSeries = visibleSeries;
            _loadedCategoryIds.add(categoryId);
          }
          _selectedCategoryId = categoryId;
          _isLoading = false;

          // Reset focus to first series when loading new category
          _focusedSeriesIndex = 0;
          _scrollToFocusedSeries();
        });
      }

      // Save to cache
      await StorageHelper.saveSeries(
        _series.map((e) => e.toJson()).toList(),
      );
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  int _getFavoriteSeriesCount() {
    final favoriteIds = StorageHelper.getFavorites().toSet();
    return _series
        .where((series) => favoriteIds.contains(series.seriesId.toString()))
        .length;
  }

  void _filterSeries(String? categoryId, {bool favoritesOnly = false}) {
    if (favoritesOnly) {
      setState(() {
        _selectedCategoryId = null;
        _showFavoritesOnly = true;
        final favoriteIds = StorageHelper.getFavorites().toSet();
        _filteredSeries = _series
            .where((series) => favoriteIds.contains(series.seriesId.toString()))
            .toList();

        // Reset focus to first series
        _focusedSeriesIndex = 0;
        _scrollToFocusedSeries();
      });
      _searchSeries(_searchController.text);
      return;
    }

    _showFavoritesOnly = false;

    // Always load by category
    _loadSeriesByCategory(categoryId, showLoading: true);
  }

  void _searchSeries(String query) {
    setState(() {
      List<SeriesModel> baseSeries;

      if (_showFavoritesOnly) {
        final favoriteIds = StorageHelper.getFavorites();
        baseSeries = _series
            .where((series) => favoriteIds.contains(series.seriesId.toString()))
            .toList();
      } else if (_selectedCategoryId == null) {
        baseSeries = _series;
      } else {
        baseSeries = _series
            .where((series) => series.categoryId == _selectedCategoryId)
            .toList();
      }

      if (query.isEmpty) {
        _filteredSeries = baseSeries;
      } else {
        _filteredSeries = baseSeries
            .where((series) =>
                series.name.toLowerCase().contains(query.toLowerCase()))
            .toList();
      }

      // Reset focus to first series when searching
      _focusedSeriesIndex = 0;
      _scrollToFocusedSeries();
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

        // Navigation in series grid
        _handleSeriesGridNavigation(key);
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
      // Move to series grid
      setState(() {
        _focusedCategoryIndex = -1;
        _focusedSeriesIndex = 0;
      });
    } else if (key == LogicalKeyboardKey.arrowUp) {
      // Move to search
      _searchFocusNode.requestFocus();
    } else if (key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter) {
      _selectCategory(_focusedCategoryIndex);
    }
  }

  void _handleSeriesGridNavigation(LogicalKeyboardKey key) {
    if (_filteredSeries.isEmpty) return;

    final columns = _getGridColumns(context);
    final totalSeries = _filteredSeries.length;

    // Use helper for grid navigation
    final newIndex = RemoteControlHelper.navigateGrid(
      key: key,
      currentIndex: _focusedSeriesIndex,
      totalItems: totalSeries,
      columns: columns,
    );

    if (newIndex != null) {
      setState(() {
        _focusedSeriesIndex = newIndex;
        _scrollToFocusedSeries();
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
      _openSeriesEpisodes(_filteredSeries[_focusedSeriesIndex]);
    } else if (key == LogicalKeyboardKey.keyF ||
        key == LogicalKeyboardKey.mediaRecord) {
      _toggleFavorite(_filteredSeries[_focusedSeriesIndex]);
    } else if (key == LogicalKeyboardKey.keyI) {
      // Info key - show episodes
      _openSeriesEpisodes(_filteredSeries[_focusedSeriesIndex]);
    }
  }

  void _selectCategory(int index) {
    if (index == 0) {
      // All
      _filterSeries(null, favoritesOnly: false);
    } else if (index == 1) {
      // Favorites
      _filterSeries(null, favoritesOnly: true);
    } else {
      // Specific category
      final category = _categories[index - 2];
      _filterSeries(category.categoryId, favoritesOnly: false);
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

  void _scrollToFocusedSeries() {
    if (!_gridScrollController.hasClients || _filteredSeries.isEmpty) return;

    final columns = _getGridColumns(context);
    final itemHeight = ResponsiveHelper.getValue(
      context: context,
      phone: 200.0,
      tablet: 240.0,
      laptop: 260.0,
      tv: 280.0,
    );
    final spacing = ResponsiveHelper.getSpacing(context,
        phone: 10.0, tablet: 15.0, laptop: 20.0, tv: 24.0);
    final padding = ResponsiveHelper.getVerticalPadding(context);

    final currentRow = _focusedSeriesIndex ~/ columns;
    final scrollOffset = (currentRow * (itemHeight + spacing)) - padding;

    RemoteControlHelper.smoothScrollTo(
      controller: _gridScrollController,
      position: scrollOffset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _openSeriesEpisodes(SeriesModel series) {
    Get.toNamed('/series-episodes', arguments: series);
  }

  void _toggleFavorite(SeriesModel series) async {
    final isFavorite = StorageHelper.isFavorite(series.seriesId.toString());
    if (isFavorite) {
      await StorageHelper.removeFromFavorites(series.seriesId.toString());
    } else {
      await StorageHelper.addToFavorites(series.seriesId.toString());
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
              // Top Bar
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
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                _buildBackButton(isPhone: isPhone),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'TV Series',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    FontAwesomeIcons.arrowsRotate,
                    color: Colors.white,
                    size: 16,
                  ),
                  onPressed: () {
                    // Clear loaded flags to force refresh
                    setState(() {
                      _loadedCategoryIds.clear();
                      _allSeriesLoaded = false;
                    });
                    _loadFromApi();
                  },
                  tooltip: 'Refresh',
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                onChanged: _searchSeries,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: InputDecoration(
                  hintText: 'Search series...',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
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
                            _searchSeries('');
                          },
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(),
                        )
                      : null,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return AppTopBar(
      title: 'TV Series',
      searchController: _searchController,
      searchHint: 'Search series... (Press Up to focus)',
      onSearchChanged: _searchSeries,
      onRefresh: () {
        setState(() {
          _loadedCategoryIds.clear();
          _allSeriesLoaded = false;
        });
        _loadFromApi();
      },
      searchFocusNode: _searchFocusNode,
      showBackButton: true,
      onBack: () => Get.offAllNamed('/home'),
    );
  }

  Widget _buildBackButton({bool isPhone = false}) {
    return InkWell(
      onTap: () {
        Get.offAllNamed('/home');
      },
      borderRadius: BorderRadius.circular(isPhone ? 6 : 8),
      child: Container(
        padding: EdgeInsets.all(isPhone ? 6 : 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(isPhone ? 6 : 8),
        ),
        child: Icon(
          FontAwesomeIcons.arrowLeft,
          color: Colors.white,
          size: isPhone ? 16 : 20,
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const AppLoadingState(message: 'Loading series...');
  }

  Widget _buildContent() {
    if (_series.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Categories Filter
        if (_categories.isNotEmpty) _buildCategoryFilter(),

        // Series Count & Instructions
        _buildSeriesCount(),

        // Series Grid
        Expanded(
          child: _filteredSeries.isEmpty
              ? const AppNoResultsState(
                  title: 'No Series Found',
                  subtitle: 'Try a different search or category',
                )
              : _buildSeriesGrid(),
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
      child: ListView(
        controller: _categoryScrollController,
        scrollDirection: Axis.horizontal,
        children: [
          // All Button
          _buildCategoryChip(
            label: 'All',
            isSelected: _selectedCategoryId == null && !_showFavoritesOnly,
            isFocused: _focusedCategoryIndex == 0,
            onTap: () => _filterSeries(null, favoritesOnly: false),
            isPhone: isPhone,
          ),
          SizedBox(width: isPhone ? 8 : 12),

          // Favorites Button
          _buildCategoryChip(
            label: 'Favorites (${_getFavoriteSeriesCount()})',
            isSelected: _showFavoritesOnly,
            isFocused: _focusedCategoryIndex == 1,
            onTap: () => _filterSeries(null, favoritesOnly: true),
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
                onTap: () =>
                    _filterSeries(category.categoryId, favoritesOnly: false),
                isPhone: isPhone,
              ),
            );
          }).toList(),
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

  Widget _buildSeriesCount() {
    final isPhone = _isPhone(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isPhone ? 12 : 30,
        vertical: isPhone ? 8 : 16,
      ),
      child: Row(
        children: [
          Text(
            '${_filteredSeries.length} ${_filteredSeries.length == 1 ? 'Series' : 'Series'}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: isPhone ? 11 : 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeriesGrid() {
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
          tablet: 0.72,
          laptop: 0.7,
          tv: 0.68,
        ),
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing * 1.25,
      ),
      itemCount: _filteredSeries.length,
      itemBuilder: (context, index) {
        final series = _filteredSeries[index];
        final isFocused = !_isSearchFocused &&
            _focusedCategoryIndex < 0 &&
            _focusedSeriesIndex == index;
        return _buildSeriesCard(series, isFocused, isPhone: isPhone);
      },
    );
  }

  Widget _buildSeriesCard(SeriesModel series, bool isFocused,
      {bool isPhone = false}) {
    final isFavorite = StorageHelper.isFavorite(series.seriesId.toString());

    return InkWell(
      onTap: () => _openSeriesEpisodes(series),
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
                tablet: 1.05,
                laptop: 1.07,
                tv: 1.08,
              ),
            ),
          ),
        decoration: BoxDecoration(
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
        child: Stack(
          children: [
            // Poster Image
            ClipRRect(
              borderRadius: BorderRadius.circular(isPhone ? 8 : 12),
              child: series.cover.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: series.cover,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: AppTheme.surfaceDark,
                        child: Center(
                          child: LoadingAnimationWidget.staggeredDotsWave(
                            color: AppTheme.primaryGreen,
                            size: isPhone ? 20 : 30,
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: AppTheme.surfaceDark,
                        child: Center(
                          child: Icon(
                            FontAwesomeIcons.clapperboard,
                            color: Colors.white.withValues(alpha: 0.3),
                            size: isPhone ? 28 : 40,
                          ),
                        ),
                      ),
                    )
                  : Container(
                      color: const Color(0xFF1C1E22),
                      child: Center(
                        child: Icon(
                          FontAwesomeIcons.clapperboard,
                          color: Colors.white.withValues(alpha: 0.3),
                          size: isPhone ? 28 : 40,
                        ),
                      ),
                    ),
            ),

            // Gradient Overlay
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.all(isPhone ? 6 : 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(isPhone ? 8 : 12),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.9),
                    ],
                  ),
                ),
                child: Text(
                  series.name,
                  maxLines: isPhone ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isPhone ? 10 : 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            // Focus Indicator (Episodes Icon)
            if (isFocused)
              Center(
                child: Container(
                  padding: EdgeInsets.all(isPhone ? 10 : 16),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    FontAwesomeIcons.list,
                    color: Colors.white,
                    size: isPhone ? 20 : 32,
                  ),
                ),
              ),

            // Favorite Button
            Positioned(
              top: isPhone ? 4 : 8,
              right: isPhone ? 4 : 8,
              child: InkWell(
                onTap: () => _toggleFavorite(series),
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
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return AppEmptyState(
      icon: FontAwesomeIcons.clapperboard,
      title: 'No Series Available',
      onRetry: _loadFromApi,
      retryLabel: 'Retry',
    );
  }
}
