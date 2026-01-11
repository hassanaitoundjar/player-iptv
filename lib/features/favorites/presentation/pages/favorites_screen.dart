import '../../../../core/exports/app_exports.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> with SingleTickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  
  TabController? _tabController;
  String _userName = 'User';
  
  List<LiveChannelModel> _favoriteChannels = [];
  List<VodModel> _favoriteMovies = [];
  List<SeriesModel> _favoriteSeries = [];
  
  List<LiveChannelModel> _filteredChannels = [];
  List<VodModel> _filteredMovies = [];
  List<SeriesModel> _filteredSeries = [];
  
  bool _isLoading = true;
  
  // Remote control navigation
  final FocusNode _keyboardFocusNode = FocusNode();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _channelsScrollController = ScrollController();
  final ScrollController _moviesScrollController = ScrollController();
  final ScrollController _seriesScrollController = ScrollController();
  int _focusedChannelIndex = 0;
  int _focusedMovieIndex = 0;
  int _focusedSeriesIndex = 0;
  bool _isSearchFocused = false;
  bool _isTabBarFocused = false;

  @override
  void initState() {
    super.initState();
    
    _tabController = TabController(length: 3, vsync: this);
    _tabController!.addListener(() {
      // Reset focus when tab changes
      setState(() {
        _focusedChannelIndex = 0;
        _focusedMovieIndex = 0;
        _focusedSeriesIndex = 0;
      });
    });
    
    _searchFocusNode.addListener(() {
      setState(() {
        _isSearchFocused = _searchFocusNode.hasFocus;
      });
    });
    
    _loadUserInfo();
    _loadFavorites();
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

  @override
  void dispose() {
    _tabController?.dispose();
    _searchController.dispose();
    _keyboardFocusNode.dispose();
    _searchFocusNode.dispose();
    _channelsScrollController.dispose();
    _moviesScrollController.dispose();
    _seriesScrollController.dispose();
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
  
  // Remote control navigation
  void _handleRemoteNavigation(RawKeyEvent event) {
    RemoteControlHelper.handleNavigation(
      event: event,
      onKey: (key) {
    // Handle search input separately
    if (_isSearchFocused) {
      if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.escape) {
        _searchFocusNode.unfocus();
        setState(() {
          _isTabBarFocused = true;
        });
      }
      return;
    }
    
    // Handle tab bar navigation
    if (_isTabBarFocused) {
      _handleTabBarNavigation(key);
      return;
    }
    
    // Handle grid navigation based on current tab
    final currentTab = _tabController?.index ?? 0;
    if (currentTab == 0) {
      _handleChannelsGridNavigation(key);
    } else if (currentTab == 1) {
      _handleMoviesGridNavigation(key);
    } else {
      _handleSeriesGridNavigation(key);
    }
      },
    );
  }
  
  void _handleTabBarNavigation(LogicalKeyboardKey key) {
    final currentTab = _tabController?.index ?? 0;
    
    if (key == LogicalKeyboardKey.arrowLeft) {
      if (currentTab > 0) {
        _tabController?.animateTo(currentTab - 1);
        setState(() {
          _focusedChannelIndex = 0;
          _focusedMovieIndex = 0;
          _focusedSeriesIndex = 0;
        });
      }
    } else if (key == LogicalKeyboardKey.arrowRight) {
      if (currentTab < 2) {
        _tabController?.animateTo(currentTab + 1);
        setState(() {
          _focusedChannelIndex = 0;
          _focusedMovieIndex = 0;
          _focusedSeriesIndex = 0;
        });
      }
    } else if (key == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _isTabBarFocused = false;
      });
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _searchFocusNode.requestFocus();
    } else if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.goBack) {
      Get.back();
    }
  }
  
  void _handleChannelsGridNavigation(LogicalKeyboardKey key) {
    if (_filteredChannels.isEmpty) {
      if (key == LogicalKeyboardKey.arrowUp) {
        setState(() {
          _isTabBarFocused = true;
        });
      } else if (RemoteControlHelper.isBackKey(key)) {
        Get.back();
      }
      return;
    }
    
    final columns = _getGridColumns(context);
    final totalChannels = _filteredChannels.length;
    
    // Use helper for grid navigation
    final newIndex = RemoteControlHelper.navigateGrid(
      key: key,
      currentIndex: _focusedChannelIndex,
      totalItems: totalChannels,
      columns: columns,
    );
    
    if (newIndex != null) {
        setState(() {
        _focusedChannelIndex = newIndex;
          _scrollToFocusedChannel();
        });
    } else if (key == LogicalKeyboardKey.arrowUp) {
        setState(() {
          _isTabBarFocused = true;
        });
    } else if (RemoteControlHelper.isSelectionKey(key)) {
      final channel = _filteredChannels[_focusedChannelIndex];
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
      Future.delayed(const Duration(milliseconds: 50), () {
        Get.toNamed('/player', arguments: {
          'type': 'live',
          'id': channel.streamId,
          'title': channel.name,
          'url': _apiService.buildLiveStreamUrl(channel.streamId),
          'icon': channel.streamIcon,
        });
      });
    } else if (RemoteControlHelper.isBackKey(key)) {
      Get.back();
    }
  }
  
  void _handleMoviesGridNavigation(LogicalKeyboardKey key) {
    if (_filteredMovies.isEmpty) {
      if (key == LogicalKeyboardKey.arrowUp) {
        setState(() {
          _isTabBarFocused = true;
        });
      } else if (RemoteControlHelper.isBackKey(key)) {
        Get.back();
      }
      return;
    }
    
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
        setState(() {
          _isTabBarFocused = true;
        });
    } else if (RemoteControlHelper.isSelectionKey(key)) {
      Get.toNamed('/movie-details', arguments: _filteredMovies[_focusedMovieIndex]);
    } else if (RemoteControlHelper.isBackKey(key)) {
      Get.back();
    }
  }
  
  void _handleSeriesGridNavigation(LogicalKeyboardKey key) {
    if (_filteredSeries.isEmpty) {
      if (key == LogicalKeyboardKey.arrowUp) {
        setState(() {
          _isTabBarFocused = true;
        });
      } else if (RemoteControlHelper.isBackKey(key)) {
        Get.back();
      }
      return;
    }
    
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
        setState(() {
          _isTabBarFocused = true;
        });
    } else if (RemoteControlHelper.isSelectionKey(key)) {
      Get.toNamed('/series-episodes', arguments: _filteredSeries[_focusedSeriesIndex]);
    } else if (RemoteControlHelper.isBackKey(key)) {
      Get.back();
    }
  }
  
  void _scrollToFocusedChannel() {
    if (!_channelsScrollController.hasClients || _filteredChannels.isEmpty) return;
    
    final columns = _getGridColumns(context);
    final itemHeight = ResponsiveHelper.getValue(
      context: context,
      phone: 200.0,
      tablet: 210.0,
      laptop: 220.0,
      tv: 240.0,
    );
    final spacing = ResponsiveHelper.getSpacing(context, phone: 10.0, tablet: 12.0, laptop: 16.0, tv: 20.0);
    final padding = ResponsiveHelper.getVerticalPadding(context);
    
      final currentRow = _focusedChannelIndex ~/ columns;
    final scrollOffset = (currentRow * (itemHeight + spacing)) - padding;
    
    RemoteControlHelper.smoothScrollTo(
      controller: _channelsScrollController,
      position: scrollOffset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      );
  }
  
  void _scrollToFocusedMovie() {
    if (!_moviesScrollController.hasClients || _filteredMovies.isEmpty) return;
    
    final columns = _getGridColumns(context);
    final itemHeight = ResponsiveHelper.getValue(
      context: context,
      phone: 280.0,
      tablet: 300.0,
      laptop: 320.0,
      tv: 340.0,
    );
    final spacing = ResponsiveHelper.getSpacing(context, phone: 10.0, tablet: 12.0, laptop: 16.0, tv: 20.0);
    final padding = ResponsiveHelper.getVerticalPadding(context);
    
      final currentRow = _focusedMovieIndex ~/ columns;
    final scrollOffset = (currentRow * (itemHeight + spacing)) - padding;
    
    RemoteControlHelper.smoothScrollTo(
      controller: _moviesScrollController,
      position: scrollOffset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      );
  }
  
  void _scrollToFocusedSeries() {
    if (!_seriesScrollController.hasClients || _filteredSeries.isEmpty) return;
    
    final columns = _getGridColumns(context);
    final itemHeight = ResponsiveHelper.getValue(
      context: context,
      phone: 280.0,
      tablet: 300.0,
      laptop: 320.0,
      tv: 340.0,
    );
    final spacing = ResponsiveHelper.getSpacing(context, phone: 10.0, tablet: 12.0, laptop: 16.0, tv: 20.0);
    final padding = ResponsiveHelper.getVerticalPadding(context);
    
      final currentRow = _focusedSeriesIndex ~/ columns;
    final scrollOffset = (currentRow * (itemHeight + spacing)) - padding;
    
    RemoteControlHelper.smoothScrollTo(
      controller: _seriesScrollController,
      position: scrollOffset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      );
  }

  void _loadUserInfo() {
    final profile = UserProfileHelper.getActiveProfile();
    if (profile != null) {
      setState(() {
        _userName = profile.displayName;
      });
    }
  }

  Future<void> _loadFavorites() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final favoriteIds = StorageHelper.getFavorites();
      
      // Load channels
      final cachedChannels = StorageHelper.getCachedLiveChannels();
      if (cachedChannels != null) {
        final channels = cachedChannels
            .map((json) => LiveChannelModel.fromJson(json))
            .where((channel) => favoriteIds.contains(channel.streamId))
            .toList();
        
        setState(() {
          _favoriteChannels = channels;
          _filteredChannels = channels;
        });
      }
      
      // Load movies
      final cachedMovies = StorageHelper.getCachedMovies();
      if (cachedMovies != null) {
        final movies = cachedMovies
            .map((json) => VodModel.fromJson(json))
            .where((movie) => favoriteIds.contains(movie.streamId))
            .toList();
        
        setState(() {
          _favoriteMovies = movies;
          _filteredMovies = movies;
        });
      }
      
      // Load series
      final cachedSeries = StorageHelper.getCachedSeries();
      if (cachedSeries != null) {
        final series = cachedSeries
            .map((json) => SeriesModel.fromJson(json))
            .where((s) => favoriteIds.contains(s.seriesId))
            .toList();
        
        setState(() {
          _favoriteSeries = series;
          _filteredSeries = series;
        });
      }
      
      _searchChannels(_searchController.text);
    } catch (e) {
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _searchChannels(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredChannels = _favoriteChannels;
        _filteredMovies = _favoriteMovies;
        _filteredSeries = _favoriteSeries;
      } else {
        final lowerQuery = query.toLowerCase();
        _filteredChannels = _favoriteChannels
            .where((channel) => channel.name.toLowerCase().contains(lowerQuery))
            .toList();
        _filteredMovies = _favoriteMovies
            .where((movie) => movie.name.toLowerCase().contains(lowerQuery))
            .toList();
        _filteredSeries = _favoriteSeries
            .where((series) => series.name.toLowerCase().contains(lowerQuery))
            .toList();
      }
      // Reset focus when filtering
      _focusedChannelIndex = 0;
      _focusedMovieIndex = 0;
      _focusedSeriesIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = _isPhone(context);
    
    return RawKeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKey: _handleRemoteNavigation,
      child: Scaffold(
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
              _buildAnimatedBackground(),
              SafeArea(
                child: Column(
                  children: [
                    _buildAppBar(isPhone: isPhone),
                    _buildSearchBar(isPhone: isPhone),
                    _buildTabBar(isPhone: isPhone),
                    Expanded(
                      child: _isLoading ? _buildLoadingState() : _buildContent(isPhone: isPhone),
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
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(isPhone ? 8 : 10),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            child: IconButton(
              icon: Icon(
                FontAwesomeIcons.arrowLeft,
                color: Colors.white,
                size: isPhone ? 18 : 22,
              ),
              onPressed: () => Get.back(),
              padding: EdgeInsets.all(isPhone ? 8 : 12),
            ),
          ),
          SizedBox(width: isPhone ? 12 : 16),
          Expanded(
            child: Text(
              'My Favorites',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: isPhone ? 18 : 28,
                letterSpacing: 0.5,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (!isPhone) ...[
            const SizedBox(width: 16),
            Text(
              _userName,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchBar({bool isPhone = false}) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: isPhone ? 12 : 20,
        vertical: isPhone ? 8 : 12,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
            ),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocusNode,
              onChanged: _searchChannels,
              style: TextStyle(
                color: Colors.white,
                fontSize: isPhone ? 14 : 16,
              ),
              decoration: InputDecoration(
                hintText: 'Search favorites...',
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: isPhone ? 14 : 16,
                ),
                prefixIcon: Icon(
                  FontAwesomeIcons.magnifyingGlass,
                  color: _isSearchFocused 
                      ? AppTheme.primaryGreen 
                      : Colors.white.withValues(alpha: 0.6),
                  size: isPhone ? 18 : 20,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          FontAwesomeIcons.xmark,
                          color: Colors.white.withValues(alpha: 0.6),
                          size: isPhone ? 16 : 18,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          _searchChannels('');
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: isPhone ? 12 : 20,
                  vertical: isPhone ? 12 : 16,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar({bool isPhone = false}) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: isPhone ? 12 : 20,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              labelColor: AppTheme.primaryGreen,
              unselectedLabelColor: Colors.white.withValues(alpha: 0.6),
              labelStyle: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: isPhone ? 12 : 17,
              ),
              unselectedLabelStyle: TextStyle(
                fontWeight: FontWeight.normal,
                fontSize: isPhone ? 12 : 17,
              ),
              tabs: [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        FontAwesomeIcons.satelliteDish,
                        size: isPhone ? 14 : 16,
                      ),
                      SizedBox(width: isPhone ? 6 : 8),
                      Text('Live TV'),
                      if (_favoriteChannels.isNotEmpty) ...[
                        SizedBox(width: isPhone ? 4 : 8),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isPhone ? 6 : 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryGreen,
                            borderRadius: BorderRadius.circular(isPhone ? 8 : 10),
                          ),
                          child: Text(
                            '${_favoriteChannels.length}',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isPhone ? 10 : 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        FontAwesomeIcons.film,
                        size: isPhone ? 14 : 16,
                      ),
                      SizedBox(width: isPhone ? 6 : 8),
                      Text('Movies'),
                      if (_favoriteMovies.isNotEmpty) ...[
                        SizedBox(width: isPhone ? 4 : 8),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isPhone ? 6 : 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryGreen,
                            borderRadius: BorderRadius.circular(isPhone ? 8 : 10),
                          ),
                          child: Text(
                            '${_favoriteMovies.length}',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isPhone ? 10 : 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        FontAwesomeIcons.tv,
                        size: isPhone ? 14 : 16,
                      ),
                      SizedBox(width: isPhone ? 6 : 8),
                      Text('Series'),
                      if (_favoriteSeries.isNotEmpty) ...[
                        SizedBox(width: isPhone ? 4 : 8),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isPhone ? 6 : 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryGreen,
                            borderRadius: BorderRadius.circular(isPhone ? 8 : 10),
                          ),
                          child: Text(
                            '${_favoriteSeries.length}',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isPhone ? 10 : 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: CircularProgressIndicator(
        color: AppTheme.primaryGreen,
      ),
    );
  }

  Widget _buildContent({bool isPhone = false}) {
    return TabBarView(
      controller: _tabController,
      children: [
        _buildChannelsGrid(isPhone: isPhone),
        _buildMoviesGrid(isPhone: isPhone),
        _buildSeriesGrid(isPhone: isPhone),
      ],
    );
  }

  Widget _buildChannelsGrid({bool isPhone = false}) {
    if (_filteredChannels.isEmpty) {
      return _buildEmptyState(
        icon: FontAwesomeIcons.satelliteDish,
        title: 'No Favorite Channels',
        message: 'Start adding channels to your favorites to see them here.',
        isPhone: isPhone,
      );
    }
    
    final columns = _getGridColumns(context);
    final padding = ResponsiveHelper.getPadding(context);
    final spacing = ResponsiveHelper.getSpacing(context, phone: 10.0, tablet: 12.0, laptop: 16.0, tv: 20.0);
    
    return GridView.builder(
      controller: _channelsScrollController,
      padding: padding,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
        childAspectRatio: ResponsiveHelper.getValue(
          context: context,
          phone: 0.75,
          tablet: 1.2,
          laptop: 1.4,
          tv: 1.6,
        ),
      ),
      itemCount: _filteredChannels.length,
      itemBuilder: (context, index) {
        return _buildChannelCard(
          _filteredChannels[index],
          isPhone: isPhone,
          isFocused: !_isSearchFocused && !_isTabBarFocused && index == _focusedChannelIndex,
        );
      },
    );
  }

  Widget _buildMoviesGrid({bool isPhone = false}) {
    if (_filteredMovies.isEmpty) {
      return _buildEmptyState(
        icon: FontAwesomeIcons.film,
        title: 'No Favorite Movies',
        message: 'Start adding movies to your favorites to see them here.',
        isPhone: isPhone,
      );
    }
    
    final columns = _getGridColumns(context);
    final padding = ResponsiveHelper.getPadding(context);
    final spacing = ResponsiveHelper.getSpacing(context, phone: 10.0, tablet: 12.0, laptop: 16.0, tv: 20.0);
    
    return GridView.builder(
      controller: _moviesScrollController,
      padding: padding,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
        childAspectRatio: ResponsiveHelper.getValue(
          context: context,
          phone: 0.75,
          tablet: 0.7,
          laptop: 0.68,
          tv: 0.65,
        ),
      ),
      itemCount: _filteredMovies.length,
      itemBuilder: (context, index) {
        return _buildMovieCard(
          _filteredMovies[index],
          isPhone: isPhone,
          isFocused: !_isSearchFocused && !_isTabBarFocused && index == _focusedMovieIndex,
        );
      },
    );
  }

  Widget _buildSeriesGrid({bool isPhone = false}) {
    if (_filteredSeries.isEmpty) {
      return _buildEmptyState(
        icon: FontAwesomeIcons.tv,
        title: 'No Favorite Series',
        message: 'Start adding series to your favorites to see them here.',
        isPhone: isPhone,
      );
    }
    
    final columns = _getGridColumns(context);
    final padding = ResponsiveHelper.getPadding(context);
    final spacing = ResponsiveHelper.getSpacing(context, phone: 10.0, tablet: 12.0, laptop: 16.0, tv: 20.0);
    
    return GridView.builder(
      controller: _seriesScrollController,
      padding: padding,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
        childAspectRatio: ResponsiveHelper.getValue(
          context: context,
          phone: 0.75,
          tablet: 0.7,
          laptop: 0.68,
          tv: 0.65,
        ),
      ),
      itemCount: _filteredSeries.length,
      itemBuilder: (context, index) {
        return _buildSeriesCard(
          _filteredSeries[index],
          isPhone: isPhone,
          isFocused: !_isSearchFocused && !_isTabBarFocused && index == _focusedSeriesIndex,
        );
      },
    );
  }


  Widget _buildChannelCard(LiveChannelModel channel, {bool isPhone = false, bool isFocused = false}) {
    return InkWell(
      onTap: () {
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
      },
      borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
          border: Border.all(
            color: isFocused 
                ? AppTheme.primaryGreen 
                : AppTheme.primaryGreen.withValues(alpha: 0.3),
            width: isFocused ? 3.0 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: isFocused 
                  ? AppTheme.primaryGreen.withValues(alpha: 0.5)
                  : Colors.black.withValues(alpha: 0.3),
              blurRadius: isFocused ? 20 : 10,
              spreadRadius: isFocused ? 2 : 0,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Channel Logo/Image
            ClipRRect(
              borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
              child: channel.streamIcon.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: channel.streamIcon,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) => Container(
                        color: AppTheme.surfaceDark,
                        child: Icon(
                          FontAwesomeIcons.satelliteDish,
                          color: Colors.white.withValues(alpha: 0.3),
                          size: isPhone ? 30 : 40,
                        ),
                      ),
                    )
                  : Container(
                      color: AppTheme.surfaceDark,
                      child: Icon(
                        FontAwesomeIcons.satelliteDish,
                        color: Colors.white.withValues(alpha: 0.3),
                        size: isPhone ? 30 : 40,
                      ),
                    ),
            ),
            // Gradient overlay
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.7),
                  ],
                ),
              ),
            ),
            // Channel name
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.all(isPhone ? 8 : 12),
                child: Text(
                  channel.name,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isPhone ? 12 : 14,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            // Favorite icon
            Positioned(
              top: isPhone ? 6 : 8,
              right: isPhone ? 6 : 8,
              child: Container(
                padding: EdgeInsets.all(isPhone ? 5 : 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  FontAwesomeIcons.solidHeart,
                  color: AppTheme.primaryGreen,
                  size: isPhone ? 14 : 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMovieCard(VodModel movie, {bool isPhone = false, bool isFocused = false}) {
    return InkWell(
      onTap: () {
        Get.toNamed('/movie-details', arguments: movie);
      },
      borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
          border: Border.all(
            color: isFocused 
                ? AppTheme.primaryGreen 
                : AppTheme.primaryGreen.withValues(alpha: 0.3),
            width: isFocused ? 3.0 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: isFocused 
                  ? AppTheme.primaryGreen.withValues(alpha: 0.5)
                  : Colors.black.withValues(alpha: 0.3),
              blurRadius: isFocused ? 20 : 10,
              spreadRadius: isFocused ? 2 : 0,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Movie poster
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(isPhone ? 10 : 12),
                ),
                child: movie.streamIcon.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: movie.streamIcon,
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) => Container(
                          color: AppTheme.surfaceDark,
                          child: Icon(
                            FontAwesomeIcons.film,
                            color: Colors.white.withValues(alpha: 0.3),
                            size: isPhone ? 30 : 40,
                          ),
                        ),
                      )
                    : Container(
                        color: AppTheme.surfaceDark,
                        child: Icon(
                          FontAwesomeIcons.film,
                          color: Colors.white.withValues(alpha: 0.3),
                          size: isPhone ? 30 : 40,
                        ),
                      ),
              ),
            ),
            // Movie info
            Container(
              padding: EdgeInsets.all(isPhone ? 8 : 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          movie.name,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isPhone ? 12 : 14,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        FontAwesomeIcons.solidHeart,
                        color: AppTheme.primaryGreen,
                        size: isPhone ? 14 : 16,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSeriesCard(SeriesModel series, {bool isPhone = false, bool isFocused = false}) {
    return InkWell(
      onTap: () {
        Get.toNamed('/series-episodes', arguments: series);
      },
      borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(isPhone ? 10 : 12),
          border: Border.all(
            color: isFocused 
                ? AppTheme.primaryGreen 
                : AppTheme.primaryGreen.withValues(alpha: 0.3),
            width: isFocused ? 3.0 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: isFocused 
                  ? AppTheme.primaryGreen.withValues(alpha: 0.5)
                  : Colors.black.withValues(alpha: 0.3),
              blurRadius: isFocused ? 20 : 10,
              spreadRadius: isFocused ? 2 : 0,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Series poster
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(isPhone ? 10 : 12),
                ),
                child: series.cover.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: series.cover,
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) => Container(
                          color: AppTheme.surfaceDark,
                          child: Icon(
                            FontAwesomeIcons.tv,
                            color: Colors.white.withValues(alpha: 0.3),
                            size: isPhone ? 30 : 40,
                          ),
                        ),
                      )
                    : Container(
                        color: AppTheme.surfaceDark,
                        child: Icon(
                          FontAwesomeIcons.tv,
                          color: Colors.white.withValues(alpha: 0.3),
                          size: isPhone ? 30 : 40,
                        ),
                      ),
              ),
            ),
            // Series info
            Container(
              padding: EdgeInsets.all(isPhone ? 8 : 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          series.name,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isPhone ? 12 : 14,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        FontAwesomeIcons.solidHeart,
                        color: AppTheme.primaryGreen,
                        size: isPhone ? 14 : 16,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
    required bool isPhone,
  }) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(isPhone ? 20 : 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(isPhone ? 30 : 40),
              decoration: BoxDecoration(
                color: AppTheme.surfaceDark.withValues(alpha: 0.5),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                  width: 2,
                ),
              ),
              child: Icon(
                icon,
                color: AppTheme.primaryGreen,
                size: isPhone ? 50 : 80,
              ),
            ),
            SizedBox(height: isPhone ? 20 : 24),
            Text(
              title,
              style: TextStyle(
                color: Colors.white,
                fontSize: isPhone ? 18 : 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: isPhone ? 10 : 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: isPhone ? 13 : 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
