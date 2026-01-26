import '../../../../core/exports/app_exports.dart';

class MoviesScreen extends StatefulWidget {
  const MoviesScreen({super.key});

  @override
  State<MoviesScreen> createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _categoryScrollController = ScrollController();
  final ScrollController _gridScrollController = ScrollController();

  List<CategoryModel> _categories = [];
  List<VodModel> _movies = [];
  List<VodModel> _filteredMovies = [];

  bool _isLoading = true;
  String? _selectedCategoryId;
  bool _showFavoritesOnly = false;
  String? _errorMessage;

  // Remote control state
  int _focusedMovieIndex = 0;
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

    // Then load fresh data from API
    await _loadFromApi();
  }

  void _loadFromCache() {
    try {
      // Load categories from cache first (fast)
      final cachedCategories = StorageHelper.getCachedVodCategories();
      if (cachedCategories != null) {
        final hiddenCategoryIds =
            StorageHelper.getHiddenCategories('vod').toSet();
        final visibleCategories = cachedCategories
            .where((cat) =>
                !hiddenCategoryIds.contains(cat['category_id']?.toString()))
            .map((json) => CategoryModel.fromJson(json))
            .toList();
        setState(() {
          _categories = visibleCategories;
        });
      }

      // Load movies from cache
      final cachedMovies = StorageHelper.getCachedMovies();
      if (cachedMovies != null) {
        final hiddenCategoryIds =
            StorageHelper.getHiddenCategories('vod').toSet();
        final visibleMovies = cachedMovies
            .where((movie) =>
                !hiddenCategoryIds.contains(movie['category_id']?.toString()))
            .map((json) => VodModel.fromJson(json))
            .toList();
        setState(() {
          _movies = visibleMovies;
          _filteredMovies = visibleMovies;
          _isLoading = false;
        });
      }
    } catch (e) {}
  }

  Future<void> _loadFromApi() async {
    if (_movies.isEmpty) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      // Load categories and movies in parallel for faster loading
      final results = await Future.wait([
        _apiService.getVodCategories(),
        _apiService.getVodStreams(),
      ]);

      final categories = results[0] as List<CategoryModel>;
      final movies = results[1] as List<VodModel>;

      // Filter out hidden categories
      final hiddenCategoryIds =
          StorageHelper.getHiddenCategories('vod').toSet();
      final visibleCategories = categories
          .where((cat) => !hiddenCategoryIds.contains(cat.categoryId))
          .toList();

      // Filter out movies from hidden categories
      final visibleMovies = movies
          .where((movie) => !hiddenCategoryIds.contains(movie.categoryId))
          .toList();

      // Show categories immediately (don't wait for movies to save)
      if (mounted) {
        setState(() {
          _categories = visibleCategories;
          // Also update movies immediately if we have them
          _movies = visibleMovies;
          _filteredMovies = visibleMovies;
          _isLoading = false;
          _errorMessage = null;
        });
      }

      // Save to cache in background (fire and forget)
      Future.wait([
        StorageHelper.saveVodCategories(
          categories.map((e) => e.toJson()).toList(),
        ),
        StorageHelper.saveMovies(
          movies.map((e) => e.toJson()).toList(),
        ),
      ]).catchError((e) {
        // Ignore cache errors
      });
    } catch (e) {
      String errorMsg = 'Failed to load movies';

      if (e.toString().contains('502')) {
        errorMsg = 'Server is temporarily unavailable. Please try again.';
      } else if (e.toString().contains('503')) {
        errorMsg = 'Server is busy. Please try again in a moment.';
      } else if (e.toString().contains('timeout')) {
        errorMsg = 'Request timed out. Check your internet connection.';
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = errorMsg;
        });
      }
    }
  }

  int _getFavoriteMoviesCount() {
    final favoriteIds = StorageHelper.getFavorites().toSet();
    return _movies
        .where((movie) => favoriteIds.contains(movie.streamId.toString()))
        .length;
  }

  void _filterMovies(String? categoryId, {bool favoritesOnly = false}) {
    setState(() {
      _selectedCategoryId = categoryId;
      _showFavoritesOnly = favoritesOnly;

      if (favoritesOnly) {
        // Show only favorites
        final favoriteIds = StorageHelper.getFavorites().toSet();
        _filteredMovies = _movies
            .where((movie) => favoriteIds.contains(movie.streamId.toString()))
            .toList();
      } else if (categoryId == null) {
        _filteredMovies = _movies;
      } else {
        _filteredMovies =
            _movies.where((movie) => movie.categoryId == categoryId).toList();
      }
      _searchMovies(_searchController.text);

      // Reset focus to first movie when filtering
      _focusedMovieIndex = 0;
      _scrollToFocusedMovie();
    });
  }

  void _searchMovies(String query) {
    setState(() {
      List<VodModel> baseMovies;

      if (_showFavoritesOnly) {
        final favoriteIds = StorageHelper.getFavorites();
        baseMovies = _movies
            .where((movie) => favoriteIds.contains(movie.streamId.toString()))
            .toList();
      } else if (_selectedCategoryId == null) {
        baseMovies = _movies;
      } else {
        baseMovies = _movies
            .where((movie) => movie.categoryId == _selectedCategoryId)
            .toList();
      }

      if (query.isEmpty) {
        _filteredMovies = baseMovies;
      } else {
        _filteredMovies = baseMovies
            .where((movie) =>
                movie.name.toLowerCase().contains(query.toLowerCase()))
            .toList();
      }

      // Reset focus to first movie when searching
      _focusedMovieIndex = 0;
      _scrollToFocusedMovie();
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

        // Navigation in movie grid
        _handleMovieGridNavigation(key);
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
      // Move to movie grid
      setState(() {
        _focusedCategoryIndex = -1;
        _focusedMovieIndex = 0;
      });
    } else if (key == LogicalKeyboardKey.arrowUp) {
      // Move to search
      _searchFocusNode.requestFocus();
    } else if (key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter) {
      _selectCategory(_focusedCategoryIndex);
    }
  }

  void _handleMovieGridNavigation(LogicalKeyboardKey key) {
    if (_filteredMovies.isEmpty) return;

    final columns = _getGridColumns(context);
    final totalMovies = _filteredMovies.length;

    // Use helper for grid navigation
    final newIndex = RemoteControlHelper.navigateGrid(
      key: key,
      currentIndex: _focusedMovieIndex,
      totalItems: totalMovies,
      columns: columns,
    );

    if (newIndex != null) {
      setState(() {
        _focusedMovieIndex = newIndex;
        _scrollToFocusedMovie();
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
      _openMovieDetails(_filteredMovies[_focusedMovieIndex]);
    } else if (key == LogicalKeyboardKey.keyF ||
        key == LogicalKeyboardKey.mediaRecord) {
      _toggleFavorite(_filteredMovies[_focusedMovieIndex]);
    } else if (key == LogicalKeyboardKey.keyI) {
      // Info key - show details
      _openMovieDetails(_filteredMovies[_focusedMovieIndex]);
    }
  }

  void _selectCategory(int index) {
    if (index == 0) {
      // All
      _filterMovies(null, favoritesOnly: false);
    } else if (index == 1) {
      // Favorites
      _filterMovies(null, favoritesOnly: true);
    } else {
      // Specific category
      final category = _categories[index - 2];
      _filterMovies(category.categoryId, favoritesOnly: false);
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

  void _scrollToFocusedMovie() {
    if (!_gridScrollController.hasClients || _filteredMovies.isEmpty) return;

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

    final currentRow = _focusedMovieIndex ~/ columns;
    final scrollOffset = (currentRow * (itemHeight + spacing)) - padding;

    RemoteControlHelper.smoothScrollTo(
      controller: _gridScrollController,
      position: scrollOffset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _openMovieDetails(VodModel movie) {
    Get.toNamed('/movie-details', arguments: movie);
  }

  void _toggleFavorite(VodModel movie) async {
    final isFavorite = StorageHelper.isFavorite(movie.streamId.toString());
    if (isFavorite) {
      await StorageHelper.removeFromFavorites(movie.streamId.toString());
    } else {
      await StorageHelper.addToFavorites(movie.streamId.toString());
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
                    'Movies',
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
                  onPressed: _loadFromApi,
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
                onChanged: _searchMovies,
                style: const TextStyle(color: Colors.white, fontSize: 12),
                decoration: InputDecoration(
                  hintText: 'Search movies...',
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
                            _searchMovies('');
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
      title: 'Movies',
      searchController: _searchController,
      searchHint: 'Search movies... (Press Up to focus)',
      onSearchChanged: _searchMovies,
      onRefresh: _loadFromApi,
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
    return const AppLoadingState(message: 'Loading movies...');
  }

  Widget _buildContent() {
    if (_movies.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Categories Filter
        if (_categories.isNotEmpty) _buildCategoryFilter(),

        // Movie Count & Instructions
        _buildMovieCount(),

        // Movies Grid
        Expanded(
          child: _filteredMovies.isEmpty
              ? const AppNoResultsState(
                  title: 'No Movies Found',
                  subtitle: 'Try a different search or category',
                )
              : _buildMoviesGrid(),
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
            onTap: () => _filterMovies(null, favoritesOnly: false),
            isPhone: isPhone,
          ),
          SizedBox(width: isPhone ? 8 : 12),

          // Favorites Button
          _buildCategoryChip(
            label: 'Favorites (${_getFavoriteMoviesCount()})',
            isSelected: _showFavoritesOnly,
            isFocused: _focusedCategoryIndex == 1,
            onTap: () => _filterMovies(null, favoritesOnly: true),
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
                    _filterMovies(category.categoryId, favoritesOnly: false),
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

  Widget _buildMovieCount() {
    final isPhone = _isPhone(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isPhone ? 12 : 30,
        vertical: isPhone ? 8 : 16,
      ),
      child: Row(
        children: [
          Text(
            '${_filteredMovies.length} ${_filteredMovies.length == 1 ? 'Movie' : 'Movies'}',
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

  Widget _buildMoviesGrid() {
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
      itemCount: _filteredMovies.length,
      itemBuilder: (context, index) {
        final movie = _filteredMovies[index];
        final isFocused = !_isSearchFocused &&
            _focusedCategoryIndex < 0 &&
            _focusedMovieIndex == index;
        return _buildMovieCard(movie, isFocused, isPhone: isPhone);
      },
    );
  }

  Widget _buildMovieCard(VodModel movie, bool isFocused,
      {bool isPhone = false}) {
    final isFavorite = StorageHelper.isFavorite(movie.streamId.toString());

    return InkWell(
      onTap: () => _openMovieDetails(movie),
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
              child: movie.streamIcon.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: movie.streamIcon,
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
                            FontAwesomeIcons.film,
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
                          FontAwesomeIcons.film,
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      movie.name,
                      maxLines: isPhone ? 1 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isPhone ? 10 : 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (movie.ratingValue > 0 && !isPhone) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.star,
                            color: Color(0xFFFFD700),
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            movie.ratingValue.toStringAsFixed(1),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Focus Indicator (Play Icon)
            if (isFocused)
              Center(
                child: Container(
                  padding: EdgeInsets.all(isPhone ? 10 : 16),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.play_arrow,
                    color: Colors.white,
                    size: isPhone ? 24 : 40,
                  ),
                ),
              ),

            // Favorite Button
            Positioned(
              top: isPhone ? 4 : 8,
              right: isPhone ? 4 : 8,
              child: InkWell(
                onTap: () => _toggleFavorite(movie),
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
      icon: _errorMessage != null
          ? FontAwesomeIcons.triangleExclamation
          : FontAwesomeIcons.film,
      title: _errorMessage ?? 'No Movies Available',
      subtitle: _errorMessage != null
          ? 'The server may be overloaded or down.'
          : null,
      onRetry: _errorMessage != null ? _loadFromApi : null,
      retryLabel: 'Retry',
    );
  }
}
