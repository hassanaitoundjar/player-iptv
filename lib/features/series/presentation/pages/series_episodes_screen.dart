import '../../../../core/exports/app_exports.dart';
import '../../../../core/utils/parental_control_helper.dart';

class SeriesEpisodesScreen extends StatefulWidget {
  const SeriesEpisodesScreen({super.key});

  @override
  State<SeriesEpisodesScreen> createState() => _SeriesEpisodesScreenState();
}

class _SeriesEpisodesScreenState extends State<SeriesEpisodesScreen> {
  final ApiService _apiService = ApiService();
  late SeriesModel series;
  SeriesInfoModel? _seriesInfo;
  bool _isLoading = true;
  bool _isFavorite = false;
  int _selectedSeasonIndex = 0;

  @override
  void initState() {
    super.initState();

    series = Get.arguments as SeriesModel;
    _isFavorite = StorageHelper.isFavorite(series.seriesId.toString());
    _loadSeriesInfo();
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

  @override
  void dispose() {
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

  Future<void> _loadSeriesInfo() async {
    final seriesId = series.seriesId.toString();

    // First, try to load from cache
    _loadFromCache(seriesId);

    // Only show loading if we don't have cached data
    final hasCachedData = _seriesInfo != null;

    // Then load fresh data from API (silently if cache exists)
    await _loadFromApi(seriesId, showLoading: !hasCachedData);
  }

  void _loadFromCache(String seriesId) {
    try {
      final cachedInfo = StorageHelper.getCachedSeriesInfo(seriesId);
      if (cachedInfo != null) {
        try {
          final info = SeriesInfoModel.fromJson(cachedInfo);
          setState(() {
            _seriesInfo = info;
            _isLoading = false;
          });
        } catch (e) {
          // Error parsing cached series info
        }
      }
    } catch (e) {
      // Error loading series info from cache
    }
  }

  Future<void> _loadFromApi(String seriesId, {bool showLoading = true}) async {
    if (showLoading && _seriesInfo == null) {
      setState(() => _isLoading = true);
    }

    try {
      final info = await _apiService.getSeriesInfo(seriesId);

      if (info != null) {
        // 1. Update UI immediately
        if (mounted) {
          setState(() {
            _seriesInfo = info;
            _isLoading = false;
          });
        }

        // 2. Save to cache in background (don't await if we want it completely non-blocking, but async await here is fine as UI is already updated)
        try {
          // Build the JSON structure that matches the API response
          final cacheData = <String, dynamic>{
            'info': {
              'name': info.info.name,
              'cover': info.info.cover,
              'plot': info.info.plot,
              'cast': info.info.cast,
              'director': info.info.director,
              'genre': info.info.genre,
              'releaseDate': info.info.releaseDate,
              'rating': info.info.rating,
              'rating_5based': info.info.rating5based,
              'backdrop_path': info.info.backdropPath,
              'youtube_trailer': info.info.youtubeTrailer,
              'episode_run_time': info.info.episodeRunTime,
              'category_id': info.info.categoryId,
            },
            'episodes': info.episodes.map((key, value) => MapEntry(
                  key,
                  value
                      .map((e) => {
                            'id': e.id,
                            'episode_num': e.episodeNum,
                            'title': e.title,
                            'container_extension': e.containerExtension,
                            'info': e.info, // This is a String, not an object
                            'custom_sid': e.customSid,
                            'added': e.added,
                            'season': e.season,
                            'direct_source': e.directSource,
                          })
                      .toList(),
                )),
            'season': info.seasons
                .map((s) => {
                      'air_date': s.airDate,
                      'episode_count': s.episodeCount,
                      'name': s.name,
                      'overview': s.overview,
                      'season_number': s.seasonNumber,
                      'cover_big': s.coverBig,
                    })
                .toList(),
          };
          StorageHelper.saveSeriesInfo(seriesId, cacheData);
        } catch (e) {
          // Error saving series info to cache
        }
      } else {
        // Handle null case
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _toggleFavorite() async {
    if (_isFavorite) {
      await StorageHelper.removeFromFavorites(series.seriesId.toString());
    } else {
      await StorageHelper.addToFavorites(series.seriesId.toString());
    }
    setState(() {
      _isFavorite = !_isFavorite;
    });
  }

  void _playEpisode(Episode episode) async {
    // Check parental controls - only block if content is adult
    if (ParentalControlHelper.shouldBlockAccess(
      contentName: series.name,
      categoryId: series.categoryId,
      type: 'series',
    )) {
      final verified = await ParentalControlHelper.verifyPin(context);
      if (!verified) {
        return; // PIN verification failed, don't play
      }
    }

    // Unlock orientation and allow landscape before navigating to player
    // The player will auto-rotate to landscape on phones
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Save current episode tracking
    await StorageHelper.setCurrentEpisode(
      seriesId: series.seriesId.toString(),
      season: episode.season,
      episodeNum: episode.episodeNum,
      episodeId: episode.id,
    );

    // Small delay to ensure orientation is unlocked before navigation
    Future.delayed(const Duration(milliseconds: 50), () {
      Get.toNamed('/player', arguments: {
        'type': 'series',
        'id': episode.id,
        'title': '${series.name} - S${episode.season}E${episode.episodeNum}',
        'url': _apiService.buildSeriesStreamUrl(episode.id,
            extension: episode.containerExtension),
        'categoryId': series.categoryId,
        'seriesId': series.seriesId.toString(),
        'seriesName': series.name,
        'season': episode.season,
        'episodeNum': episode.episodeNum,
        'seriesInfo':
            _seriesInfo, // Pass the full series info for next episode lookup
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = _isPhone(context);
    return Scaffold(
      body: Container(
        color: AppTheme.backgroundDark,
        child: Stack(
          children: [
            // Background Image with Gradient
            if (series.cover.isNotEmpty)
              Positioned.fill(
                child: Stack(
                  children: [
                    CachedNetworkImage(
                      imageUrl: series.cover,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) => Container(
                        color: AppTheme.backgroundDark,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppTheme.backgroundDark.withValues(alpha: 0.7),
                            AppTheme.backgroundDark.withValues(alpha: 0.95),
                            AppTheme.backgroundDark,
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Content
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Bar
                  _buildTopBar(isPhone: isPhone),

                  // Content
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.all(isPhone ? 12 : 30),
                      child: isPhone
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Poster
                                Center(child: _buildPoster(isPhone: isPhone)),
                                const SizedBox(height: 16),
                                // Details & Episodes
                                _buildContent(isPhone: isPhone),
                              ],
                            )
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Poster
                                _buildPoster(isPhone: isPhone),
                                SizedBox(width: isPhone ? 16 : 40),
                                // Details & Episodes
                                Expanded(
                                  child: _buildContent(isPhone: isPhone),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar({bool isPhone = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isPhone ? 10 : 20,
        vertical: isPhone ? 8 : 15,
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => Get.back(),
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
          ),
          SizedBox(width: isPhone ? 10 : 16),
          Text(
            'Series Details',
            style: TextStyle(
              color: Colors.white,
              fontSize: isPhone ? 16 : 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPoster({bool isPhone = false}) {
    return Container(
      width: isPhone ? 140 : 250,
      height: isPhone ? 200 : 360,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: isPhone ? 12 : 20,
            offset: Offset(0, isPhone ? 5 : 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
        child: series.cover.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: series.cover,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(
                  color: AppTheme.surfaceDark,
                  child: Center(
                    child: LoadingAnimationWidget.staggeredDotsWave(
                      color: AppTheme.primaryGreen,
                      size: isPhone ? 24 : 40,
                    ),
                  ),
                ),
                errorWidget: (context, url, error) => Container(
                  color: AppTheme.surfaceDark,
                  child: Center(
                    child: Icon(
                      FontAwesomeIcons.clapperboard,
                      color: Colors.white,
                      size: isPhone ? 40 : 60,
                    ),
                  ),
                ),
              )
            : Container(
                color: AppTheme.surfaceDark,
                child: Center(
                  child: Icon(
                    FontAwesomeIcons.clapperboard,
                    color: Colors.white,
                    size: isPhone ? 40 : 60,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildContent({bool isPhone = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title
        Text(
          series.name,
          style: TextStyle(
            color: Colors.white,
            fontSize: isPhone ? 20 : 36,
            fontWeight: FontWeight.bold,
            height: 1.2,
          ),
        ),

        SizedBox(height: isPhone ? 10 : 16),

        // Meta Info
        if (!_isLoading && _seriesInfo != null)
          Wrap(
            spacing: isPhone ? 8 : 20,
            runSpacing: isPhone ? 6 : 10,
            children: [
              if (_seriesInfo!.info.releaseDate.isNotEmpty)
                _buildMetaChip(
                  FontAwesomeIcons.calendar,
                  _seriesInfo!.info.releaseDate,
                  isPhone: isPhone,
                ),
              if (_seriesInfo!.info.ratingValue > 0)
                _buildMetaChip(
                  FontAwesomeIcons.star,
                  _seriesInfo!.info.ratingValue.toStringAsFixed(1),
                  color: const Color(0xFFFFD700),
                  isPhone: isPhone,
                ),
              if (_seriesInfo!.info.episodeRunTime.isNotEmpty)
                _buildMetaChip(
                  FontAwesomeIcons.clock,
                  _seriesInfo!.info.episodeRunTime,
                  isPhone: isPhone,
                ),
              if (_seriesInfo!.info.genre.isNotEmpty)
                _buildMetaChip(
                  FontAwesomeIcons.tag,
                  _seriesInfo!.info.genre,
                  isPhone: isPhone,
                ),
            ],
          ),

        SizedBox(height: isPhone ? 16 : 30),

        // Action Buttons
        Row(
          children: [
            // Favorite Button
            OutlinedButton.icon(
              onPressed: _toggleFavorite,
              icon: Icon(
                _isFavorite
                    ? FontAwesomeIcons.solidHeart
                    : FontAwesomeIcons.heart,
                size: isPhone ? 12 : 16,
                color: _isFavorite ? AppTheme.favoriteRed : Colors.white,
              ),
              label: Text(
                _isFavorite ? 'Remove from Favorites' : 'Add to Favorites',
                style: TextStyle(fontSize: isPhone ? 12 : 16),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: isPhone ? 16 : 32,
                  vertical: isPhone ? 10 : 16,
                ),
                side: const BorderSide(color: Colors.white, width: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(isPhone ? 20 : 30),
                ),
              ),
            ),
          ],
        ),

        SizedBox(height: isPhone ? 16 : 30),

        // Plot/Description
        if (_seriesInfo?.info.plot.isNotEmpty ?? false) ...[
          Text(
            'Synopsis',
            style: TextStyle(
              color: Colors.white,
              fontSize: isPhone ? 16 : 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: isPhone ? 8 : 12),
          Text(
            _seriesInfo!.info.plot,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: isPhone ? 12 : 15,
              height: 1.6,
            ),
          ),
          SizedBox(height: isPhone ? 16 : 30),
        ],

        // Loading State (only for episodes part)
        if (_isLoading)
          Center(
            child: Padding(
              padding: EdgeInsets.only(top: isPhone ? 20 : 40),
              child: LoadingAnimationWidget.staggeredDotsWave(
                color: AppTheme.primaryGreen,
                size: isPhone ? 30 : 40,
              ),
            ),
          )

        // Seasons & Episodes
        else if (_seriesInfo != null) ...[
          // Check if series has any content
          if (_seriesInfo!.seasons.isEmpty &&
              _seriesInfo!.episodes.isEmpty) ...[
            // No seasons or episodes
            _buildEmptySeriesState(isPhone: isPhone),
          ] else if (_seriesInfo!.seasons.isEmpty) ...[
            // Has episodes but no seasons (try to show episodes anyway)
            Text(
              'Episodes',
              style: TextStyle(
                color: Colors.white,
                fontSize: isPhone ? 18 : 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: isPhone ? 12 : 20),
            _buildEpisodesWithoutSeasons(isPhone: isPhone),
          ] else ...[
            // Normal case - has seasons
            Text(
              'Seasons & Episodes',
              style: TextStyle(
                color: Colors.white,
                fontSize: isPhone ? 18 : 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: isPhone ? 12 : 20),

            // Season Selector
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(
                  _seriesInfo!.seasons.length,
                  (index) => Padding(
                    padding: EdgeInsets.only(right: isPhone ? 8 : 12),
                    child: _buildSeasonChip(index, isPhone: isPhone),
                  ),
                ),
              ),
            ),

            SizedBox(height: isPhone ? 16 : 24),

            // Episodes List
            _buildEpisodesList(isPhone: isPhone),
          ],
        ] else ...[
          // No series info loaded
          _buildEmptySeriesState(isPhone: isPhone),
        ],
      ],
    );
  }

  Widget _buildMetaChip(IconData icon, String text,
      {Color? color, bool isPhone = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isPhone ? 8 : 12,
        vertical: isPhone ? 5 : 8,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(isPhone ? 12 : 20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: color ?? AppTheme.primaryGreen,
            size: isPhone ? 10 : 14,
          ),
          SizedBox(width: isPhone ? 5 : 8),
          Text(
            text,
            style: TextStyle(
              color: Colors.white,
              fontSize: isPhone ? 11 : 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeasonChip(int index, {bool isPhone = false}) {
    final season = _seriesInfo!.seasons[index];
    final isSelected = _selectedSeasonIndex == index;

    return InkWell(
      onTap: () => setState(() => _selectedSeasonIndex = index),
      borderRadius: BorderRadius.circular(isPhone ? 16 : 25),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isPhone ? 14 : 24,
          vertical: isPhone ? 8 : 12,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.primaryGreen
              : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(isPhone ? 16 : 25),
          border: Border.all(
            color: isSelected
                ? AppTheme.primaryGreen
                : Colors.white.withValues(alpha: 0.2),
            width: isPhone ? 1.5 : 2,
          ),
        ),
        child: Text(
          'Season ${season.seasonNumber}',
          style: TextStyle(
            color: Colors.white,
            fontSize: isPhone ? 12 : 15,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildEpisodesList({bool isPhone = false}) {
    if (_seriesInfo!.seasons.isEmpty) return const SizedBox.shrink();

    final selectedSeason = _seriesInfo!.seasons[_selectedSeasonIndex];
    final seasonEpisodes =
        _seriesInfo!.episodes[selectedSeason.seasonNumber] ?? [];

    if (seasonEpisodes.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(isPhone ? 20 : 40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                FontAwesomeIcons.film,
                color: Colors.white.withValues(alpha: 0.3),
                size: isPhone ? 40 : 60,
              ),
              SizedBox(height: isPhone ? 12 : 20),
              Text(
                'No episodes available for Season ${selectedSeason.seasonNumber}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: isPhone ? 12 : 16,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: seasonEpisodes
          .map((episode) => _buildEpisodeCard(episode, isPhone: isPhone))
          .toList(),
    );
  }

  Widget _buildEpisodesWithoutSeasons({bool isPhone = false}) {
    // Try to show all episodes if no seasons but episodes exist
    final allEpisodes = <Episode>[];
    _seriesInfo!.episodes.values.forEach((episodeList) {
      allEpisodes.addAll(episodeList);
    });

    if (allEpisodes.isEmpty) {
      return _buildEmptySeriesState(isPhone: isPhone);
    }

    // Sort episodes by season and episode number (numeric)
    allEpisodes.sort((a, b) {
      final seasonA = int.tryParse(a.season) ?? 0;
      final seasonB = int.tryParse(b.season) ?? 0;
      final seasonCompare = seasonA.compareTo(seasonB);
      if (seasonCompare != 0) return seasonCompare;

      final episodeA = int.tryParse(a.episodeNum) ?? 0;
      final episodeB = int.tryParse(b.episodeNum) ?? 0;
      return episodeA.compareTo(episodeB);
    });

    return Column(
      children: allEpisodes
          .map((episode) => _buildEpisodeCard(episode, isPhone: isPhone))
          .toList(),
    );
  }

  Widget _buildEmptySeriesState({bool isPhone = false}) {
    final hasInfo = _seriesInfo != null;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(isPhone ? 20 : 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasInfo
                  ? FontAwesomeIcons.film
                  : FontAwesomeIcons.triangleExclamation,
              color: Colors.white.withValues(alpha: 0.3),
              size: isPhone ? 50 : 80,
            ),
            SizedBox(height: isPhone ? 12 : 20),
            Text(
              hasInfo ? 'No Episodes Available' : 'Could Not Load Series Info',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: isPhone ? 16 : 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: isPhone ? 8 : 10),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: isPhone ? 20 : 40),
              child: Text(
                hasInfo
                    ? 'This series may not have episode data available yet.\n\nPossible reasons:\n• Server doesn\'t have episode information\n• Series is still being updated\n• Incomplete series data'
                    : 'Failed to load series details from the server.\n\nPlease check:\n• Your internet connection\n• Server is accessible\n• Series ID is correct',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: isPhone ? 11 : 14,
                  height: 1.5,
                ),
              ),
            ),
            SizedBox(height: isPhone ? 16 : 20),
            ElevatedButton.icon(
              onPressed: _loadSeriesInfo,
              icon:
                  Icon(FontAwesomeIcons.arrowsRotate, size: isPhone ? 12 : 16),
              label:
                  Text('Retry', style: TextStyle(fontSize: isPhone ? 12 : 16)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: isPhone ? 20 : 32,
                  vertical: isPhone ? 12 : 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(isPhone ? 20 : 25),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEpisodeCard(Episode episode, {bool isPhone = false}) {
    // Extract clean title - remove any JSON/serialized data
    String cleanTitle = episode.title;
    if (cleanTitle.trim().startsWith('{') ||
        cleanTitle.contains('{movie_image:') ||
        cleanTitle.contains('plot:')) {
      // If title contains JSON-like data, use a fallback
      cleanTitle = 'Episode ${episode.episodeNum}';
    }

    // Extract clean info/plot
    String cleanInfo = '';
    // Check if info is not empty and doesn't look like a raw JSON dump
    if (episode.info.isNotEmpty &&
        !episode.info.trim().startsWith('{') &&
        !episode.info.contains('{movie_image:') &&
        !episode.info.contains('plot:')) {
      cleanInfo = episode.info;
    }

    return Container(
      margin: EdgeInsets.only(bottom: isPhone ? 10 : 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(isPhone ? 8 : 12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: () => _playEpisode(episode),
        borderRadius: BorderRadius.circular(isPhone ? 8 : 12),
        child: Padding(
          padding: EdgeInsets.all(isPhone ? 10 : 16),
          child: Row(
            children: [
              // Episode Number
              Container(
                width: isPhone ? 45 : 60,
                height: isPhone ? 45 : 60,
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(isPhone ? 6 : 8),
                  border: Border.all(
                    color: AppTheme.primaryGreen,
                    width: isPhone ? 1.5 : 2,
                  ),
                ),
                child: Center(
                  child: Text(
                    episode.episodeNum,
                    style: TextStyle(
                      color: AppTheme.primaryGreen,
                      fontSize: isPhone ? 16 : 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              SizedBox(width: isPhone ? 12 : 20),

              // Episode Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cleanTitle,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isPhone ? 13 : 16,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (cleanInfo.isNotEmpty) ...[
                      SizedBox(height: isPhone ? 4 : 6),
                      Text(
                        cleanInfo,
                        maxLines: isPhone ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: isPhone ? 11 : 14,
                          height: 1.4,
                        ),
                      ),
                    ] else ...[
                      SizedBox(height: isPhone ? 4 : 6),
                      Text(
                        'Season ${episode.season} • Episode ${episode.episodeNum}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: isPhone ? 11 : 14,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              SizedBox(width: isPhone ? 10 : 16),

              // Play Button
              Container(
                padding: EdgeInsets.all(isPhone ? 8 : 12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryGreen,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  FontAwesomeIcons.play,
                  color: Colors.white,
                  size: isPhone ? 16 : 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
