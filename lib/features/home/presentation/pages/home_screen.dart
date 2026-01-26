import 'dart:math';
import '../../../../core/exports/app_exports.dart';
import '../../../../core/utils/parental_control_helper.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedNavIndex = 0;
  String _userName = 'User';
  bool _isLoading = true;

  final ApiService _apiService = ApiService();

  List<LiveChannelModel> _liveChannels = [];
  List<VodModel> _movies = [];
  List<SeriesModel> _series = [];
  List<VodModel> _recentMovies = [];
  List<SeriesModel> _trendingSeries = [];
  List<dynamic> _continueWatching = []; // Can involve movies or series

  // Featured content (random movie or series)
  dynamic _featuredContent; // Can be VodModel or SeriesModel
  String _featuredType = 'movie'; // 'movie' or 'series'
  Timer? _featuredRotationTimer;

  // Focus nodes for TV remote navigation
  final FocusNode _watchNowFocus = FocusNode();
  final FocusNode _moreInfoFocus = FocusNode();
  final Map<String, Map<int, FocusNode>> _contentCardFocusNodes =
      {}; // rowTitle -> index -> FocusNode
  final FocusNode _keyboardListenerFocus = FocusNode();
  final ScrollController _contentScrollController = ScrollController();
  final Map<String, GlobalKey> _rowKeys =
      {}; // rowTitle -> GlobalKey for scrolling
  final Map<String, ScrollController> _rowScrollControllers =
      {}; // rowTitle -> ScrollController for horizontal scrolling

  // Current focus position (row index, column index)
  int _focusedRowIndex = -1; // -1 = hero banner, 0+ = content rows
  int _focusedColumnIndex = 0;
  String? _focusedRowTitle; // Track which row is focused

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
    _loadContent();

    // Add focus listeners
    _watchNowFocus.addListener(_onFocusChange);
    _moreInfoFocus.addListener(_onFocusChange);

    // Start featured content rotation timer (every 30 seconds)
    _startFeaturedRotation();

    // Request focus on hero banner after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _watchNowFocus.requestFocus();
      setState(() {
        _focusedRowIndex = -1;
        _focusedColumnIndex = 0;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Set orientation after dependencies are available
    _setOrientation();
  }

  void _onFocusChange() {
    if (_watchNowFocus.hasFocus) {
      setState(() {
        _focusedRowIndex = -1;
        _focusedColumnIndex = 0;
        _focusedRowTitle = null;
      });
    } else if (_moreInfoFocus.hasFocus) {
      setState(() {
        _focusedRowIndex = -1;
        _focusedColumnIndex = 1;
        _focusedRowTitle = null;
      });
    } else {
      // Check content card focus nodes
      for (var rowEntry in _contentCardFocusNodes.entries) {
        for (var colEntry in rowEntry.value.entries) {
          if (colEntry.value.hasFocus) {
            setState(() {
              _focusedRowTitle = rowEntry.key;
              _focusedColumnIndex = colEntry.key;
              // Find row index
              _focusedRowIndex = _getRowIndex(rowEntry.key);
            });
            break;
          }
        }
      }
    }
  }

  int _getRowIndex(String rowTitle) {
    int index = 0;

    // Continue Watching first
    if (_continueWatching.isNotEmpty && rowTitle == 'Continue Watching')
      return index;
    if (_continueWatching.isNotEmpty) index++;

    if (_liveChannels.isNotEmpty && rowTitle == 'Live TV Channels')
      return index;
    if (_liveChannels.isNotEmpty) index++;
    if (_movies.isNotEmpty && rowTitle == 'Popular Movies') return index;
    if (_movies.isNotEmpty) index++;
    if (_trendingSeries.isNotEmpty && rowTitle == 'Trending Series')
      return index;
    if (_trendingSeries.isNotEmpty) index++;
    if (_recentMovies.isNotEmpty && rowTitle == 'Recently Added') return index;
    if (_recentMovies.isNotEmpty) index++;
    if (_series.isNotEmpty && rowTitle == 'All Series') return index;
    return index;
  }

  List<String> _getRowTitles() {
    final titles = <String>[];
    if (_continueWatching.isNotEmpty) titles.add('Continue Watching');
    if (_liveChannels.isNotEmpty) titles.add('Live TV Channels');
    if (_movies.isNotEmpty) titles.add('Popular Movies');
    if (_trendingSeries.isNotEmpty) titles.add('Trending Series');
    if (_recentMovies.isNotEmpty) titles.add('Recently Added');
    if (_series.isNotEmpty && _series.length > _trendingSeries.length)
      titles.add('All Series');
    return titles;
  }

  FocusNode _getContentCardFocusNode(String rowTitle, int index) {
    if (!_contentCardFocusNodes.containsKey(rowTitle)) {
      _contentCardFocusNodes[rowTitle] = {};
    }
    if (!_contentCardFocusNodes[rowTitle]!.containsKey(index)) {
      _contentCardFocusNodes[rowTitle]![index] = FocusNode();
      _contentCardFocusNodes[rowTitle]![index]!.addListener(() {
        _onFocusChange();
        // Scroll horizontally to show focused card
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToCard(rowTitle, index);
        });
      });
    }
    return _contentCardFocusNodes[rowTitle]![index]!;
  }

  ScrollController _getRowScrollController(String rowTitle) {
    if (!_rowScrollControllers.containsKey(rowTitle)) {
      _rowScrollControllers[rowTitle] = ScrollController();
    }
    return _rowScrollControllers[rowTitle]!;
  }

  void _scrollToCard(String rowTitle, int index) {
    final scrollController = _rowScrollControllers[rowTitle];
    if (scrollController == null || !scrollController.hasClients) return;

    // Calculate card width and spacing
    final cardWidth = ResponsiveHelper.getCardWidth(context,
        phone: 120.0, tablet: 130.0, laptop: 140.0, tv: 160.0);
    final cardSpacing = ResponsiveHelper.getSpacing(context,
        phone: 12.0, tablet: 14.0, laptop: 16.0, tv: 20.0);
    final padding = ResponsiveHelper.getHorizontalPadding(context);

    // Calculate position
    final position = (index * (cardWidth + cardSpacing)) - padding;

    // Use remote control helper for smooth scrolling
    RemoteControlHelper.smoothScrollTo(
      controller: scrollController,
      position: position,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _setOrientation() {
    // Determine device type based on screen diagonal
    final isPhone = ResponsiveHelper.isPhone(context);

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

  @override
  void dispose() {
    _featuredRotationTimer?.cancel();

    // Remove focus listeners
    _watchNowFocus.removeListener(_onFocusChange);
    _moreInfoFocus.removeListener(_onFocusChange);
    for (var rowMap in _contentCardFocusNodes.values) {
      for (var node in rowMap.values) {
        node.removeListener(_onFocusChange);
        node.dispose();
      }
    }

    // Dispose focus nodes and scroll controllers
    _watchNowFocus.dispose();
    _moreInfoFocus.dispose();
    _keyboardListenerFocus.dispose();
    _contentScrollController.dispose();
    for (var controller in _rowScrollControllers.values) {
      controller.dispose();
    }

    // Restore all orientations
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    RemoteControlHelper.dispose();
    super.dispose();
  }

  GlobalKey _getRowKey(String rowTitle) {
    if (!_rowKeys.containsKey(rowTitle)) {
      _rowKeys[rowTitle] = GlobalKey();
    }
    return _rowKeys[rowTitle]!;
  }

  void _scrollToRow(String? rowTitle) {
    if (rowTitle == null) {
      // Scroll to top (hero banner)
      RemoteControlHelper.smoothScrollTo(
        controller: _contentScrollController,
        position: 0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
      return;
    }

    final rowKey = _rowKeys[rowTitle];
    if (rowKey?.currentContext == null) return;

    // Use Scrollable.ensureVisible to scroll to the row
    Scrollable.ensureVisible(
      rowKey!.currentContext!,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      alignment: 0.1, // Position row 10% from top of viewport
    );
  }

  // Handle TV remote key events
  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      final key = event.logicalKey;

      // Handle navigation keys with throttling (smooth TV behavior)
      if (RemoteControlHelper.isNavigationKey(key) ||
          RemoteControlHelper.isSelectionKey(key)) {
        RemoteControlHelper.throttle(() {
          if (!mounted) return;

          // Handle D-Pad navigation
          if (key == LogicalKeyboardKey.arrowDown) {
            _moveFocusDown();
          } else if (key == LogicalKeyboardKey.arrowUp) {
            _moveFocusUp();
          } else if (key == LogicalKeyboardKey.arrowLeft) {
            _moveFocusLeft();
          } else if (key == LogicalKeyboardKey.arrowRight) {
            _moveFocusRight();
          } else if (RemoteControlHelper.isSelectionKey(key)) {
            _handleSelection();
          }
        });

        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _moveFocusDown() {
    setState(() {
      if (_focusedRowIndex == -1) {
        // From hero banner, go to first content row
        final rowTitles = _getRowTitles();
        if (rowTitles.isNotEmpty) {
          _focusedRowIndex = 0;
          _focusedRowTitle = rowTitles[0];
          _focusedColumnIndex = 0;
          // Scroll to row first, then focus
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _scrollToRow(_focusedRowTitle);
            _getContentCardFocusNode(_focusedRowTitle!, _focusedColumnIndex)
                .requestFocus();
          });
        }
      } else {
        // Move to next row
        final rowTitles = _getRowTitles();
        if (_focusedRowIndex < rowTitles.length - 1) {
          _focusedRowIndex++;
          _focusedRowTitle = rowTitles[_focusedRowIndex];
          // Keep same column index if possible, otherwise use 0
          _focusedColumnIndex = 0;
          // Scroll to row first, then focus
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _scrollToRow(_focusedRowTitle);
            _getContentCardFocusNode(_focusedRowTitle!, _focusedColumnIndex)
                .requestFocus();
          });
        }
      }
    });
  }

  void _moveFocusUp() {
    setState(() {
      if (_focusedRowIndex > 0) {
        // Move to previous row
        final rowTitles = _getRowTitles();
        _focusedRowIndex--;
        _focusedRowTitle = rowTitles[_focusedRowIndex];
        _focusedColumnIndex = 0;
        // Scroll to row first, then focus
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToRow(_focusedRowTitle);
          _getContentCardFocusNode(_focusedRowTitle!, _focusedColumnIndex)
              .requestFocus();
        });
      } else if (_focusedRowIndex == 0) {
        // From first row, go to hero banner
        _focusedRowIndex = -1;
        _focusedRowTitle = null;
        _focusedColumnIndex = 0;
        // Scroll to top first, then focus
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToRow(null);
          _watchNowFocus.requestFocus();
        });
      }
    });
  }

  void _moveFocusLeft() {
    setState(() {
      if (_focusedRowIndex == -1) {
        // In hero banner, switch between buttons or go to sidebar
        if (_focusedColumnIndex == 1) {
          _focusedColumnIndex = 0;
          _watchNowFocus.requestFocus();
        } else if (_focusedColumnIndex == 0) {
          // From hero banner, stay there or do nothing as sidebar is removed
        }
      } else if (_focusedRowTitle != null) {
        // In content row
        if (_focusedColumnIndex > 0) {
          // Move to previous card in row
          _focusedColumnIndex--;
          _getContentCardFocusNode(_focusedRowTitle!, _focusedColumnIndex)
              .requestFocus();
        } else if (_focusedColumnIndex == 0) {
          // From first card in row, stay there or do nothing as sidebar is removed
        }
      }
    });
  }

  void _moveFocusRight() {
    setState(() {
      if (_focusedRowIndex == -1) {
        // In hero banner, switch between buttons
        if (_focusedColumnIndex == 0) {
          _focusedColumnIndex = 1;
          _moreInfoFocus.requestFocus();
        }
      } else if (_focusedRowTitle != null) {
        // Move to next card in row
        final maxIndex = _getMaxColumnIndex(_focusedRowTitle!);
        if (_focusedColumnIndex < maxIndex) {
          _focusedColumnIndex++;
          _getContentCardFocusNode(_focusedRowTitle!, _focusedColumnIndex)
              .requestFocus();
        }
      }
    });
  }

  int _getMaxColumnIndex(String rowTitle) {
    if (rowTitle == 'Live TV Channels') return _liveChannels.length - 1;
    if (rowTitle == 'Popular Movies')
      return _movies.length > 15 ? 14 : _movies.length - 1;
    if (rowTitle == 'Trending Series') return _trendingSeries.length - 1;
    if (rowTitle == 'Recently Added') return _recentMovies.length - 1;
    if (rowTitle == 'All Series') {
      final remaining = _series.length - _trendingSeries.length;
      return remaining > 15 ? 14 : remaining - 1;
    }
    return 0;
  }

  void _handleSelection() {
    if (_focusedRowIndex == -1) {
      // Hero banner buttons
      if (_focusedColumnIndex == 0) {
        // Watch Now button
        if (_featuredContent != null) {
          if (_featuredType == 'movie' && _featuredContent is VodModel) {
            final movie = _featuredContent as VodModel;
            Get.toNamed('/movie-details', arguments: movie);
          } else if (_featuredType == 'series' &&
              _featuredContent is SeriesModel) {
            final series = _featuredContent as SeriesModel;
            Get.toNamed('/series-episodes', arguments: series);
          }
        }
      } else if (_focusedColumnIndex == 1) {
        // More Info button
        if (_featuredContent != null) {
          if (_featuredType == 'movie' && _featuredContent is VodModel) {
            final movie = _featuredContent as VodModel;
            Get.toNamed('/movie-details', arguments: movie);
          } else if (_featuredType == 'series' &&
              _featuredContent is SeriesModel) {
            final series = _featuredContent as SeriesModel;
            Get.toNamed('/series-episodes', arguments: series);
          }
        } else {
          Get.toNamed('/movies');
        }
      }
    } else if (_focusedRowTitle != null) {
      // Content card selected
      _handleContentCardSelection(_focusedRowTitle!, _focusedColumnIndex);
    }
  }

  void _navigateToPlayer(Map<String, dynamic> arguments) async {
    // Check parental controls - only block if content is adult
    if (ParentalControlHelper.shouldBlockAccess(
      contentName: arguments['title']?.toString(),
      categoryId: arguments['categoryId']?.toString(),
      type: arguments['type']?.toString() ?? 'live',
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
      Get.toNamed('/player', arguments: arguments);
    });
  }

  void _handleContentCardSelection(String rowTitle, int index) {
    if (rowTitle == 'Live TV Channels' && index < _liveChannels.length) {
      final channel = _liveChannels[index];
      _navigateToPlayer({
        'type': 'live',
        'id': channel.streamId,
        'title': channel.name,
        'url': _apiService.buildLiveStreamUrl(channel.streamId),
        'icon': channel.streamIcon,
        'hasCatchup': channel.hasCatchup,
        'categoryId': channel.categoryId,
      });
    } else if (rowTitle == 'Popular Movies' && index < _movies.length) {
      final movie = _movies[index];
      Get.toNamed('/movie-details', arguments: movie);
    } else if (rowTitle == 'Trending Series' &&
        index < _trendingSeries.length) {
      final series = _trendingSeries[index];
      Get.toNamed('/series-episodes', arguments: series);
    } else if (rowTitle == 'Recently Added' && index < _recentMovies.length) {
      final movie = _recentMovies[index];
      Get.toNamed('/movie-details', arguments: movie);
    } else if (rowTitle == 'All Series' &&
        index < _series.length - _trendingSeries.length) {
      final series = _series.skip(_trendingSeries.length).elementAt(index);
      Get.toNamed('/series-episodes', arguments: series);
    }
  }

  void _startFeaturedRotation() {
    // Rotate featured content every 30 seconds
    _featuredRotationTimer =
        Timer.periodic(const Duration(seconds: 10), (timer) {
      if (mounted && (_movies.isNotEmpty || _series.isNotEmpty)) {
        setState(() {
          _selectRandomFeatured();
        });
      }
    });
  }

  void _loadUserInfo() {
    final profile = UserProfileHelper.getActiveProfile();
    if (profile != null) {
      setState(() {
        // Format expiration date as DD/MM/YYYY
        if (profile.expirationDate != null) {
          final exp = profile.expirationDate!;
          _userName =
              '${exp.day.toString().padLeft(2, '0')}:${exp.month.toString().padLeft(2, '0')}:${exp.year}';
        } else {
          _userName = profile.displayName;
        }
      });

      // Check expiration from stored profile first
      if (profile.isExpired) {
        _handleExpiredSubscription();
        return;
      }

      // Also verify with API to get the latest expiration status
      _checkSubscriptionExpiration(profile);
    } else {
      // No active profile, redirect to login
      _handleNoActiveProfile();
    }
  }

  Future<void> _checkSubscriptionExpiration(UserProfileModel profile) async {
    try {
      final accountInfo = await _apiService.authenticate(
        serverUrl: profile.serverUrl,
        username: profile.username,
        password: profile.password,
      );

      // Extract expiration date from API response
      DateTime? expirationDate;
      String? expDateStr = _extractExpirationField(accountInfo);

      if (expDateStr != null) {
        expirationDate = _parseExpirationDate(expDateStr);
      }

      if (expirationDate != null) {
        // Update profile with new expiration date
        final updatedProfile = profile.copyWith(expirationDate: expirationDate);
        await UserProfileHelper.updateProfile(updatedProfile);

        // Check if expired
        if (DateTime.now().isAfter(expirationDate)) {
          _handleExpiredSubscription();
        }
      }
    } catch (e) {
      // If API call fails, rely on stored expiration date (if any)
      if (profile.isExpired) {
        _handleExpiredSubscription();
      }
    }
  }

  String? _extractExpirationField(Map<String, dynamic> accountInfo) {
    // Check top-level fields first
    final fieldNames = [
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
    ];

    for (var fieldName in fieldNames) {
      if (accountInfo[fieldName] != null) {
        final value = accountInfo[fieldName];
        if (value != null &&
            value.toString().isNotEmpty &&
            value.toString() != 'null' &&
            value.toString() != '0') {
          return value.toString();
        }
      }
    }

    // Check nested user_info if available
    if (accountInfo['user_info'] != null) {
      final userInfo = accountInfo['user_info'] as Map<String, dynamic>?;
      if (userInfo != null) {
        for (var fieldName in fieldNames) {
          if (userInfo[fieldName] != null) {
            final value = userInfo[fieldName];
            if (value != null &&
                value.toString().isNotEmpty &&
                value.toString() != 'null' &&
                value.toString() != '0') {
              return value.toString();
            }
          }
        }
      }
    }

    return null;
  }

  DateTime? _parseExpirationDate(String dateStr) {
    try {
      // Try parsing as ISO date string (YYYY-MM-DD or similar)
      if (dateStr.contains('-') || dateStr.contains('/')) {
        return DateTime.parse(dateStr);
      }
    } catch (e) {
      // Parsing failed
    }
    return null;
  }

  void _handleExpiredSubscription() {
    // Clear active profile
    UserProfileHelper.clearActiveProfile();
    StorageHelper.logout();

    // Show popup message and redirect to login
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.dialog(
        AlertDialog(
          backgroundColor: AppTheme.surfaceDark,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(
                FontAwesomeIcons.circleExclamation,
                color: Colors.orange,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                'Subscription Expired',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          content: Text(
            'Your subscription has expired. Please renew your subscription or contact your provider to continue using the service.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 14,
              height: 1.5,
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Get.back(); // Close dialog
                Get.offAllNamed('/login'); // Redirect to login
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryGreen,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Go to Login',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        barrierDismissible: false,
      );
    });
  }

  void _handleNoActiveProfile() {
    // No active profile, redirect to menu/login
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Get.offAllNamed('/menu');
    });
  }

  Future<void> _loadContent() async {
    // First, try to load from cache
    _loadFromCache();

    // Then load fresh data from API
    await _loadFromApi();
  }

  void _loadFromCache() {
    try {
      final cachedChannels = StorageHelper.getCachedLiveChannels();
      final cachedMovies = StorageHelper.getCachedMovies();
      final cachedSeries = StorageHelper.getCachedSeries();

      if (cachedChannels != null ||
          cachedMovies != null ||
          cachedSeries != null) {
        if (!mounted) return;
        setState(() {
          if (cachedChannels != null) {
            _liveChannels = cachedChannels
                .map((json) => LiveChannelModel.fromJson(json))
                .where((channel) => !ParentalControlHelper.isAdultContent(
                      contentName: channel.name,
                      categoryId: channel.categoryId,
                      type: 'live',
                    ))
                .take(20)
                .toList();
          }

          if (cachedMovies != null) {
            _movies = cachedMovies
                .map((json) => VodModel.fromJson(json))
                .where((movie) => !ParentalControlHelper.isAdultContent(
                      contentName: movie.name,
                      categoryId: movie.categoryId,
                      type: 'movie',
                    ))
                .take(30)
                .toList();

            _recentMovies = List.from(_movies)..shuffle();
            _recentMovies = _recentMovies.take(15).toList();
          }

          if (cachedSeries != null) {
            _series = cachedSeries
                .map((json) => SeriesModel.fromJson(json))
                .where((series) => !ParentalControlHelper.isAdultContent(
                      contentName: series.name,
                      categoryId: series.categoryId,
                      type: 'series',
                    ))
                .take(30)
                .toList();

            _trendingSeries = List.from(_series)..shuffle();
            _trendingSeries = _trendingSeries.take(15).toList();

            // Select random featured content
            _selectRandomFeatured();
          }

          // Load Continue Watching
          StorageHelper.getContinueWatching().then((list) {
            if (mounted) {
              setState(() {
                _continueWatching = list;
              });
            }
          });

          _isLoading = false;
        });
      }
    } catch (e) {}
  }

  void _selectRandomFeatured() {
    final random = Random();
    final hasMovies = _movies.isNotEmpty;
    final hasSeries = _series.isNotEmpty;

    if (hasMovies && hasSeries) {
      // Randomly choose between movie and series (50/50 chance)
      if (random.nextBool()) {
        // Select a random movie
        _featuredContent = _movies[random.nextInt(_movies.length)];
        _featuredType = 'movie';
      } else {
        // Select a random series
        _featuredContent = _series[random.nextInt(_series.length)];
        _featuredType = 'series';
      }
    } else if (hasMovies) {
      // Only movies available
      _featuredContent = _movies[random.nextInt(_movies.length)];
      _featuredType = 'movie';
    } else if (hasSeries) {
      // Only series available
      _featuredContent = _series[random.nextInt(_series.length)];
      _featuredType = 'series';
    } else {
      // No content available
      _featuredContent = null;
      _featuredType = 'movie';
    }
  }

  Future<void> _loadFromApi() async {
    if (_liveChannels.isEmpty && _movies.isEmpty && _series.isEmpty) {
      setState(() => _isLoading = true);
    }

    try {
      // Load all content in parallel
      final results = await Future.wait([
        _apiService.getLiveStreams(),
        _apiService.getVodStreams(),
        _apiService.getSeries(),
      ]);

      final liveChannels = results[0] as List<LiveChannelModel>;
      final movies = results[1] as List<VodModel>;
      final series = results[2] as List<SeriesModel>;

      // Save to cache
      await StorageHelper.saveLiveChannels(
        liveChannels.map((e) => e.toJson()).toList(),
      );
      await StorageHelper.saveMovies(
        movies.map((e) => e.toJson()).toList(),
      );
      await StorageHelper.saveSeries(
        series.map((e) => e.toJson()).toList(),
      );

      // Filter out hidden categories
      final hiddenLiveCategoryIds =
          StorageHelper.getHiddenCategories('live').toSet();
      final hiddenVodCategoryIds =
          StorageHelper.getHiddenCategories('vod').toSet();
      final hiddenSeriesCategoryIds =
          StorageHelper.getHiddenCategories('series').toSet();

      final visibleLiveChannels = liveChannels
          .where((channel) =>
              !hiddenLiveCategoryIds.contains(channel.categoryId) &&
              !ParentalControlHelper.isAdultContent(
                contentName: channel.name,
                categoryId: channel.categoryId,
                type: 'live',
              ))
          .take(20)
          .toList();
      final visibleMovies = movies
          .where((movie) =>
              !hiddenVodCategoryIds.contains(movie.categoryId) &&
              !ParentalControlHelper.isAdultContent(
                contentName: movie.name,
                categoryId: movie.categoryId,
                type: 'movie',
              ))
          .take(30)
          .toList();
      final visibleSeries = series
          .where((s) =>
              !hiddenSeriesCategoryIds.contains(s.categoryId) &&
              !ParentalControlHelper.isAdultContent(
                contentName: s.name,
                categoryId: s.categoryId,
                type: 'series',
              ))
          .take(30)
          .toList();

      setState(() {
        _liveChannels = visibleLiveChannels;
        _movies = visibleMovies;
        _series = visibleSeries;

        // Create recent and trending lists
        _recentMovies = List.from(_movies)..shuffle();
        _recentMovies = _recentMovies.take(15).toList();

        _trendingSeries = List.from(_series)..shuffle();
        _trendingSeries = _trendingSeries.take(15).toList();

        // Select random featured content
        _selectRandomFeatured();

        _isLoading = false;
      });
    } catch (e) {
      // Check if it's a connection error
      final errorStr = e.toString().toLowerCase();
      final isConnectionError = errorStr.contains('connection refused') ||
          errorStr.contains('socketexception') ||
          errorStr.contains('connection error');

      if (isConnectionError &&
          _liveChannels.isEmpty &&
          _movies.isEmpty &&
          _series.isEmpty) {
        // Only show error if we have no cached data
        setState(() {
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final shortestSide = constraints.maxWidth < constraints.maxHeight
            ? constraints.maxWidth
            : constraints.maxHeight;
        final isPhone = shortestSide < 600;

        return KeyboardListener(
          focusNode: _keyboardListenerFocus,
          onKeyEvent: (event) {
            if (event is KeyDownEvent) {
              if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                _moveFocusDown();
              } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                _moveFocusUp();
              } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
                _moveFocusLeft();
              } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
                _moveFocusRight();
              } else if (event.logicalKey == LogicalKeyboardKey.select ||
                  event.logicalKey == LogicalKeyboardKey.enter) {
                _handleSelection();
              }
            }
          },
          child: Scaffold(
            body: Container(
              color: AppTheme.backgroundDark,
              child: isPhone ? _buildPhoneLayout() : _buildLargeScreenLayout(),
            ),
            drawer: isPhone ? _buildDrawer() : null,
          ),
        );
      },
    );
  }

  Widget _buildPhoneLayout() {
    return Column(
      children: [
        // Top Bar
        _buildTopBar(isPhone: true),

        // Scrollable Content
        Expanded(
          child:
              _isLoading ? _buildLoadingState() : _buildContent(isPhone: true),
        ),
      ],
    );
  }

  Widget _buildLargeScreenLayout() {
    return Stack(
      children: [
        // Scrollable Content
        Positioned.fill(
          child:
              _isLoading ? _buildLoadingState() : _buildContent(isPhone: false),
        ),

        // Top Bar (Overlay)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _buildTopBar(isPhone: false),
        ),
      ],
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: AppTheme.surfaceDark,
      width: 280,
      child: SafeArea(
        child: Column(
          children: [
            // Drawer Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.backgroundDark,
                border: Border(
                  bottom: BorderSide(
                    color: Colors.white.withValues(alpha: 0.1),
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.play_circle_filled,
                      color: AppTheme.primaryGreen,
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppConstants.appName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _userName,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Navigation Items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _buildDrawerItem(
                    FontAwesomeIcons.house,
                    'Home',
                    0,
                  ),
                  _buildDrawerItem(
                    FontAwesomeIcons.tv,
                    'Live TV',
                    1,
                  ),
                  _buildDrawerItem(
                    FontAwesomeIcons.film,
                    'Movies',
                    2,
                  ),
                  _buildDrawerItem(
                    FontAwesomeIcons.clapperboard,
                    'Series',
                    3,
                  ),
                  _buildDrawerItem(
                    FontAwesomeIcons.circlePlay,
                    'Continue Watching',
                    4,
                  ),
                  _buildDrawerItem(
                    FontAwesomeIcons.heart,
                    'Favorites',
                    5,
                  ),
                  const Divider(
                    color: Colors.white24,
                    height: 32,
                    indent: 20,
                    endIndent: 20,
                  ),
                  _buildDrawerItem(
                    FontAwesomeIcons.gear,
                    'Settings',
                    6,
                  ),
                  _buildDrawerItem(
                    FontAwesomeIcons.user,
                    'User Profiles',
                    7,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String label, int index) {
    final isSelected = _selectedNavIndex == index;

    return ListTile(
      leading: Icon(
        icon,
        color: isSelected
            ? AppTheme.primaryGreen
            : Colors.white.withValues(alpha: 0.7),
        size: 22,
      ),
      title: Text(
        label,
        style: TextStyle(
          color: isSelected
              ? AppTheme.primaryGreen
              : Colors.white.withValues(alpha: 0.9),
          fontSize: 16,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      selected: isSelected,
      selectedTileColor: AppTheme.primaryGreen.withValues(alpha: 0.1),
      onTap: () {
        Navigator.pop(context); // Close drawer
        setState(() => _selectedNavIndex = index);
        _handleDrawerNavigation(index);
      },
    );
  }

  void _handleDrawerNavigation(int index) {
    switch (index) {
      case 0:
        if (Get.currentRoute != '/home') {
          Get.offAllNamed('/home');
        }
        break;
      case 1:
        if (Get.currentRoute != '/live-tv') {
          Get.toNamed('/live-tv');
        }
        break;
      case 2:
        if (Get.currentRoute != '/movies') {
          Get.toNamed('/movies');
        }
        break;
      case 3:
        if (Get.currentRoute != '/series') {
          Get.toNamed('/series');
        }
        break;
      case 4:
        if (Get.currentRoute != '/continue-watching') {
          Get.toNamed('/continue-watching');
        }
        break;
      case 5:
        if (Get.currentRoute != '/favorites') {
          Get.toNamed('/favorites');
        }
        break;
      case 6:
        if (Get.currentRoute != '/settings') {
          Get.toNamed('/settings');
        }
        break;
      case 7:
        if (Get.currentRoute != '/user-list') {
          Get.toNamed('/user-list');
        }
        break;
    }
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LoadingAnimationWidget.threeArchedCircle(
            color: AppTheme.primaryGreen,
            size: 60,
          ),
          const SizedBox(height: 20),
          const Text(
            'Loading content...',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar({required bool isPhone}) {
    // For large screens, use a gradient overlay top bar
    // For phones, stick to a solid/semi-transparent one but cleaner
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isPhone ? 16 : 40,
        vertical: isPhone ? 12 : 20,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.9),
            Colors.black.withValues(alpha: 0.5),
            Colors.transparent,
          ],
        ),
      ),
      child: Row(
        children: [
          // Logo / App Name
          if (!isPhone)
            Padding(
              padding: const EdgeInsets.only(right: 40),
              child: Text(
                AppConstants.appName.toUpperCase(),
                style: const TextStyle(
                  color: AppTheme.primaryGreen,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                ),
              ),
            ),

          // Hamburger Menu Button (only on phone)
          if (isPhone)
            Builder(
              builder: (context) => IconButton(
                onPressed: () {
                  Scaffold.of(context).openDrawer();
                },
                icon: const Icon(
                  FontAwesomeIcons.bars,
                  color: Colors.white,
                  size: 20,
                ),
                tooltip: 'Menu',
              ),
            ),

          // Title (Only show on phone - centered or next to burger)
          if (isPhone)
            Text(
              'Home',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),

          // Navigation Links (Large Screen Only)
          if (!isPhone)
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildNavItem('Home', 0),
                    const SizedBox(width: 24),
                    _buildNavItem('Live TV', 1),
                    const SizedBox(width: 24),
                    _buildNavItem('Movies', 2),
                    const SizedBox(width: 24),
                    _buildNavItem('Series', 3),
                    const SizedBox(width: 24),
                    _buildNavItem('Favorites', 5),
                  ],
                ),
              ),
            ),

          if (isPhone) const Spacer(),

          // Search Button (New)
          IconButton(
            onPressed: () => Get.toNamed('/search'),
            icon: Icon(
              FontAwesomeIcons.magnifyingGlass,
              color: Colors.white,
              size: isPhone ? 18 : 20,
            ),
            tooltip: 'Search',
          ),

          const SizedBox(width: 8),

          // Refresh Button
          IconButton(
            onPressed: _loadContent,
            icon: Icon(
              FontAwesomeIcons.arrowsRotate,
              color: Colors.white,
              size: isPhone ? 18 : 20,
            ),
            tooltip: 'Refresh',
          ),

          const SizedBox(width: 8),

          // Settings Button (New)
          IconButton(
            onPressed: () => Get.toNamed('/settings'),
            icon: Icon(
              FontAwesomeIcons.gear,
              color: Colors.white,
              size: isPhone ? 18 : 20,
            ),
            tooltip: 'Settings',
          ),

          SizedBox(width: isPhone ? 8 : 20),

          // User Profile
          InkWell(
            onTap: () => Get.toNamed('/user-list'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: isPhone ? 14 : 16,
                    backgroundColor: AppTheme.primaryGreen,
                    child: Text(
                      _userName.isNotEmpty ? _userName[0].toUpperCase() : 'U',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: isPhone ? 12 : 14,
                      ),
                    ),
                  ),
                  if (!isPhone) ...[
                    const SizedBox(width: 8),
                    const Icon(
                      FontAwesomeIcons.chevronDown,
                      color: Colors.white,
                      size: 10,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(String title, int index) {
    bool isSelected = _selectedNavIndex == index;
    return InkWell(
      onTap: () {
        setState(() => _selectedNavIndex = index);
        _handleDrawerNavigation(index);
      },
      child: Text(
        title,
        style: TextStyle(
          color:
              isSelected ? Colors.white : Colors.white.withValues(alpha: 0.7),
          fontSize: 16,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }

  Widget _buildContent({required bool isPhone}) {
    if (_liveChannels.isEmpty && _movies.isEmpty && _series.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              FontAwesomeIcons.circleExclamation,
              color: Colors.white.withValues(alpha: 0.5),
              size: isPhone ? 50 : 60,
            ),
            const SizedBox(height: 20),
            Text(
              'No content available',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: isPhone ? 16 : 18,
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: _loadContent,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      controller: _contentScrollController,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero Banner
          _buildHeroBanner(isPhone: isPhone),

          SizedBox(height: isPhone ? 24 : 40),

          // Continue Watching Row (First)
          if (_continueWatching.isNotEmpty) ...[
            _buildContentRow(
              'Continue Watching',
              _continueWatching,
              isPhone: isPhone,
              isSeries: false, // Mixed content
              isContinueWatching: true,
              rowKey: _getRowKey('Continue Watching'),
            ),
            SizedBox(height: isPhone ? 24 : 40),
          ],

          // Live TV Channels
          if (_liveChannels.isNotEmpty)
            _buildContentRow(
              'Live TV Channels',
              _liveChannels
                  .map((channel) => {
                        'id': channel.streamId.toString(),
                        'title': channel.name,
                        'image': channel.streamIcon,
                        'type': 'channel',
                        'categoryId': channel.categoryId,
                      })
                  .toList(),
              isPhone: isPhone,
              rowKey: _getRowKey('Live TV Channels'),
            ),

          SizedBox(height: isPhone ? 24 : 40),

          // Banner Ad (after Live TV Channels)
          if (!StorageHelper.isPremium())
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isPhone ? 12 : 20,
                vertical: isPhone ? 12 : 16,
              ),
              child: const AppBannerAd(),
            ),

          if (!StorageHelper.isPremium()) SizedBox(height: isPhone ? 24 : 40),

          // Popular Movies
          if (_movies.isNotEmpty)
            _buildContentRow(
              'Popular Movies',
              _movies
                  .take(10)
                  .map((movie) => {
                        'id': movie.streamId.toString(),
                        'title': movie.name,
                        'image': movie.streamIcon,
                        'type': 'movie',
                        'categoryId': movie.categoryId,
                      })
                  .toList(),
              isPhone: isPhone,
              rowKey: _getRowKey('Popular Movies'),
            ),

          SizedBox(height: isPhone ? 24 : 40),

          // Trending Series
          if (_trendingSeries.isNotEmpty)
            _buildContentRow(
              'Trending Series',
              _trendingSeries
                  .map((series) => {
                        'id': series.seriesId.toString(),
                        'title': series.name,
                        'image': series.cover,
                        'type': 'series',
                        'categoryId': series.categoryId,
                      })
                  .toList(),
              isPhone: isPhone,
              rowKey: _getRowKey('Trending Series'),
            ),

          SizedBox(height: isPhone ? 24 : 40),

          // Banner Ad (after Trending Series)
          if (!StorageHelper.isPremium())
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isPhone ? 12 : 20,
                vertical: isPhone ? 12 : 16,
              ),
              child: const AppBannerAd(),
            ),

          if (!StorageHelper.isPremium()) SizedBox(height: isPhone ? 24 : 40),

          // Recently Added Movies
          if (_recentMovies.isNotEmpty)
            _buildContentRow(
              'Recently Added',
              _recentMovies
                  .map((movie) => {
                        'id': movie.streamId.toString(),
                        'title': movie.name,
                        'image': movie.streamIcon,
                        'type': 'movie',
                        'categoryId': movie.categoryId,
                      })
                  .toList(),
              isPhone: isPhone,
              rowKey: _getRowKey('Recently Added'),
            ),

          SizedBox(height: isPhone ? 24 : 40),

          // All Series
          if (_series.isNotEmpty && _series.length > _trendingSeries.length)
            _buildContentRow(
              'All Series',
              _series
                  .skip(_trendingSeries.length)
                  .take(15)
                  .map((series) => {
                        'id': series.seriesId.toString(),
                        'title': series.name,
                        'image': series.cover,
                        'type': 'series',
                        'categoryId': series.categoryId,
                      })
                  .toList(),
              isPhone: isPhone,
              rowKey: _getRowKey('All Series'),
            ),

          SizedBox(height: isPhone ? 24 : 40),
        ],
      ),
    );
  }

  Widget _buildHeroBanner({required bool isPhone}) {
    // Get featured content (random movie or series)
    String featuredImage = '';
    String featuredTitle = 'Welcome to ${AppConstants.appName}';
    String featuredDescription =
        'Stream thousands of movies, TV shows, and live channels. Your ultimate IPTV streaming experience.';

    if (_featuredContent != null) {
      if (_featuredType == 'movie' && _featuredContent is VodModel) {
        final movie = _featuredContent as VodModel;
        featuredImage = movie.streamIcon;
        featuredTitle = movie.name;
        featuredDescription =
            'Watch this amazing movie and discover more content in our extensive library.';
      } else if (_featuredType == 'series' && _featuredContent is SeriesModel) {
        final series = _featuredContent as SeriesModel;
        featuredImage = series.cover;
        featuredTitle = series.name;
        featuredDescription = series.plot.isNotEmpty
            ? series.plot
            : 'Binge-watch this incredible series and explore more shows.';
      }
    }

    return Container(
      // Full height on phone, 65% of screen height on large screens
      height: isPhone ? 400 : MediaQuery.of(context).size.height * 0.65,
      width: double.infinity,
      // No margin on large screens for immersive look
      margin: isPhone ? const EdgeInsets.all(16) : EdgeInsets.zero,
      decoration: BoxDecoration(
        borderRadius: isPhone ? BorderRadius.circular(16) : BorderRadius.zero,
        color: const Color(0xFF1A1D29),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background Image
          if (featuredImage.isNotEmpty)
            ClipRRect(
              borderRadius:
                  isPhone ? BorderRadius.circular(16) : BorderRadius.zero,
              child: CachedNetworkImage(
                imageUrl: featuredImage,
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                errorWidget: (context, url, error) => Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        const Color(0xFF6C63FF).withValues(alpha: 0.3),
                        AppTheme.primaryGreen.withValues(alpha: 0.2),
                      ],
                    ),
                  ),
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                borderRadius:
                    isPhone ? BorderRadius.circular(16) : BorderRadius.zero,
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    const Color(0xFF6C63FF).withValues(alpha: 0.3),
                    const Color(0xFF3BDE7C).withValues(alpha: 0.2),
                  ],
                ),
              ),
            ),

          // Gradient Overlay - Bottom (Fade into content)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius:
                    isPhone ? BorderRadius.circular(16) : BorderRadius.zero,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.4, 0.8, 1.0],
                  colors: [
                    Colors.black.withValues(alpha: 0.2),
                    Colors.transparent,
                    AppTheme.backgroundDark.withValues(alpha: 0.8),
                    AppTheme.backgroundDark,
                  ],
                ),
              ),
            ),
          ),

          // Gradient Overlay - Left (For text readability)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius:
                    isPhone ? BorderRadius.circular(16) : BorderRadius.zero,
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  stops: const [0.0, 0.6],
                  colors: [
                    Colors.black.withValues(alpha: 0.8),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Content
          Padding(
            padding: EdgeInsets.all(isPhone ? 20 : 60),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Badge
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isPhone ? 8 : 12,
                    vertical: isPhone ? 4 : 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen,
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.4),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    'FEATURED',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isPhone ? 10 : 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),

                SizedBox(height: isPhone ? 12 : 24),

                // Title
                SizedBox(
                  width: isPhone ? double.infinity : 600,
                  child: Text(
                    featuredTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isPhone ? 32 : 56,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                      letterSpacing: -0.5,
                      shadows: [
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          offset: const Offset(0, 4),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: isPhone ? 8 : 16),

                // Description
                SizedBox(
                  width: isPhone ? double.infinity : 600,
                  child: Text(
                    featuredDescription,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: isPhone ? 14 : 18,
                      height: 1.5,
                      fontWeight: FontWeight.normal,
                    ),
                    maxLines: isPhone ? 2 : 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

                SizedBox(height: isPhone ? 20 : 32),

                // Action Buttons
                Row(
                  children: [
                    Focus(
                      focusNode: _watchNowFocus,
                      onKeyEvent: _handleKeyEvent,
                      child: Builder(
                        builder: (context) {
                          final hasFocus = Focus.of(context).hasFocus;

                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            transform: hasFocus
                                ? Matrix4.diagonal3Values(1.05, 1.05, 1.0)
                                : Matrix4.identity(),
                            decoration: hasFocus
                                ? BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.primaryGreen
                                            .withValues(alpha: 0.6),
                                        blurRadius: 25,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  )
                                : null,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                if (_featuredContent != null) {
                                  if (_featuredType == 'movie' &&
                                      _featuredContent is VodModel) {
                                    final movie = _featuredContent as VodModel;
                                    Get.toNamed('/movie-details',
                                        arguments: movie);
                                  } else if (_featuredType == 'series' &&
                                      _featuredContent is SeriesModel) {
                                    final series =
                                        _featuredContent as SeriesModel;
                                    Get.toNamed('/series-episodes',
                                        arguments: series);
                                  }
                                }
                              },
                              icon: Icon(FontAwesomeIcons.play,
                                  size: isPhone ? 16 : 20),
                              label: Text('Watch Now',
                                  style: TextStyle(
                                      fontSize: isPhone ? 14 : 16,
                                      fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryGreen,
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(
                                  horizontal: isPhone ? 24 : 32,
                                  vertical: isPhone ? 12 : 18,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: hasFocus ? 0 : 4,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(width: isPhone ? 12 : 20),
                    Focus(
                      focusNode: _moreInfoFocus,
                      onKeyEvent: _handleKeyEvent,
                      child: Builder(
                        builder: (context) {
                          final hasFocus = Focus.of(context).hasFocus;

                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            transform: hasFocus
                                ? Matrix4.diagonal3Values(1.05, 1.05, 1.0)
                                : Matrix4.identity(),
                            decoration: hasFocus
                                ? BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color:
                                            Colors.white.withValues(alpha: 0.3),
                                        blurRadius: 20,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  )
                                : null,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                if (_featuredContent != null) {
                                  if (_featuredType == 'movie' &&
                                      _featuredContent is VodModel) {
                                    final movie = _featuredContent as VodModel;
                                    Get.toNamed('/movie-details',
                                        arguments: movie);
                                  } else if (_featuredType == 'series' &&
                                      _featuredContent is SeriesModel) {
                                    final series =
                                        _featuredContent as SeriesModel;
                                    Get.toNamed('/series-episodes',
                                        arguments: series);
                                  }
                                } else {
                                  // Fallback to movies screen
                                  Get.toNamed('/movies');
                                }
                              },
                              icon: Icon(FontAwesomeIcons.circleInfo,
                                  size: isPhone ? 16 : 20),
                              label: Text('More Info',
                                  style: TextStyle(
                                      fontSize: isPhone ? 14 : 16,
                                      fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.1),
                                foregroundColor: Colors.white,
                                padding: EdgeInsets.symmetric(
                                  horizontal: isPhone ? 24 : 32,
                                  vertical: isPhone ? 12 : 18,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                elevation: 0,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),

                // Extra padding at bottom for immersive feel
                SizedBox(height: isPhone ? 20 : 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContentRow(
    String title,
    List<dynamic> items, {
    required bool isPhone,
    bool isSeries = false,
    bool isContinueWatching = false,
    GlobalKey? rowKey,
  }) {
    return Column(
      key: rowKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: isPhone ? 16 : 30),
          child: Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isPhone ? 18 : 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              if (!isContinueWatching)
                TextButton.icon(
                  onPressed: () {
                    // Navigate to appropriate section
                    if (title.toLowerCase().contains('live')) {
                      Get.toNamed('/live-tv');
                    } else if (title.toLowerCase().contains('movie')) {
                      Get.toNamed('/movies');
                    } else if (title.toLowerCase().contains('series')) {
                      Get.toNamed('/series');
                    }
                  },
                  icon: Text('See All',
                      style: TextStyle(fontSize: isPhone ? 12 : 14)),
                  label: Icon(
                    FontAwesomeIcons.chevronRight,
                    size: isPhone ? 10 : 12,
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.primaryGreen,
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: isPhone ? 12 : 16),
        SizedBox(
          height: isPhone ? 180 : 230,
          child: ListView.builder(
            controller: _getRowScrollController(title),
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: isPhone ? 16 : 30),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return _buildContentCard(item, title, index, isPhone: isPhone);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildContentCard(
      Map<String, dynamic> item, String rowTitle, int index,
      {required bool isPhone}) {
    final title = item['title'] as String;
    final imageUrl = item['image'] as String?;
    final type = item['type'] as String;
    final itemId = item['id'] as String;
    final categoryId = item['categoryId'] as String?;
    final isFavorite = StorageHelper.isFavorite(itemId);
    final isAdultContent = ParentalControlHelper.isParentalControlEnabled() &&
        ParentalControlHelper.isAdultContent(
          contentName: title,
          categoryId: categoryId,
          type: type,
        );
    final focusNode = _getContentCardFocusNode(rowTitle, index);

    return Focus(
      focusNode: focusNode,
      onKeyEvent: _handleKeyEvent,
      child: Builder(
        builder: (context) {
          final hasFocus = Focus.of(context).hasFocus;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: isPhone ? 120 : 140,
            margin: EdgeInsets.only(right: isPhone ? 12 : 16),
            decoration: hasFocus
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryGreen.withValues(alpha: 0.5),
                        blurRadius: 20,
                        spreadRadius: 3,
                      ),
                    ],
                  )
                : null,
            child: InkWell(
              onTap: () {
                // Navigate to player or detail page
                if (type == 'channel') {
                  if (_liveChannels.isNotEmpty) {
                    try {
                      final channel = _liveChannels.firstWhere(
                        (ch) => ch.streamId == itemId,
                      );

                      _navigateToPlayer({
                        'type': 'live',
                        'id': channel.streamId,
                        'title': channel.name,
                        'url': _apiService.buildLiveStreamUrl(channel.streamId),
                        'icon': channel.streamIcon,
                        'hasCatchup': channel.hasCatchup,
                      });
                    } catch (e) {
                      final channel = _liveChannels.first;
                      _navigateToPlayer({
                        'type': 'live',
                        'id': channel.streamId,
                        'title': channel.name,
                        'url': _apiService.buildLiveStreamUrl(channel.streamId),
                        'icon': channel.streamIcon,
                        'hasCatchup': channel.hasCatchup,
                      });
                    }
                  }
                } else if (type == 'movie') {
                  if (_movies.isNotEmpty) {
                    try {
                      final movie = _movies.firstWhere(
                        (m) => m.streamId.toString() == itemId,
                      );
                      Get.toNamed('/movie-details', arguments: movie);
                    } catch (e) {
                      final movie = _movies.first;
                      Get.toNamed('/movie-details', arguments: movie);
                    }
                  }
                } else if (type == 'series') {
                  if (_series.isNotEmpty) {
                    try {
                      final series = _series.firstWhere(
                        (s) => s.seriesId.toString() == itemId,
                      );
                      Get.toNamed('/series-episodes', arguments: series);
                    } catch (e) {
                      Get.toNamed('/series');
                    }
                  } else {
                    Get.toNamed('/series');
                  }
                }
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize:
                    MainAxisSize.min, // FIXED: Prevent column from expanding
                children: [
                  // Thumbnail
                  Container(
                    height: isPhone ? 130 : 160,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1E22),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        // Image
                        if (imageUrl != null && imageUrl.isNotEmpty)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: CachedNetworkImage(
                              imageUrl: imageUrl,
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Center(
                                child: LoadingAnimationWidget.staggeredDotsWave(
                                  color: AppTheme.primaryGreen,
                                  size: 30,
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      const Color(0xFF6C63FF)
                                          .withValues(alpha: 0.3),
                                      AppTheme.primaryGreen
                                          .withValues(alpha: 0.2),
                                    ],
                                  ),
                                ),
                                child: Center(
                                  child: Icon(
                                    type == 'channel'
                                        ? FontAwesomeIcons.tv
                                        : type == 'movie'
                                            ? FontAwesomeIcons.film
                                            : FontAwesomeIcons.clapperboard,
                                    color: Colors.white.withValues(alpha: 0.5),
                                    size: 30,
                                  ),
                                ),
                              ),
                            ),
                          )
                        else
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  const Color(0xFF6C63FF)
                                      .withValues(alpha: 0.3),
                                  AppTheme.primaryGreen.withValues(alpha: 0.2),
                                ],
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                type == 'channel'
                                    ? FontAwesomeIcons.tv
                                    : type == 'movie'
                                        ? FontAwesomeIcons.film
                                        : FontAwesomeIcons.clapperboard,
                                color: Colors.white.withValues(alpha: 0.5),
                                size: 30,
                              ),
                            ),
                          ),

                        // Play overlay
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),

                        // Favorite Button
                        Positioned(
                          top: 8,
                          right: 8,
                          child: InkWell(
                            onTap: () async {
                              if (isFavorite) {
                                await StorageHelper.removeFromFavorites(itemId);
                              } else {
                                await StorageHelper.addToFavorites(itemId);
                              }
                              setState(() {}); // Refresh UI
                            },
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: isFavorite
                                    ? const Color(0xFFFF6B6B)
                                    : Colors.black.withValues(alpha: 0.5),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isFavorite
                                    ? FontAwesomeIcons.solidHeart
                                    : FontAwesomeIcons.heart,
                                color: Colors.white,
                                size: 12,
                              ),
                            ),
                          ),
                        ),

                        // Parental Control Icon (PIN Lock) - Bottom Right
                        if (isAdultContent)
                          Positioned(
                            bottom: 8,
                            right: 8,
                            child: Container(
                              padding: EdgeInsets.all(isPhone ? 5 : 6),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.9),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.4),
                                    blurRadius: 4,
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

                  SizedBox(height: isPhone ? 6 : 8),

                  // Title - FIXED: Constrained with SizedBox
                  SizedBox(
                    height: isPhone
                        ? 32
                        : 36, // Fixed height for title (accommodates 2 lines max)
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isPhone ? 12 : 13,
                        fontWeight: FontWeight.w500,
                        height: 1.3, // FIXED: Reduced line height
                      ),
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
}
