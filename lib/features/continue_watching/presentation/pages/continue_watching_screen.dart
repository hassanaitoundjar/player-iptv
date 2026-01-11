import '../../../../core/exports/app_exports.dart';
import '../../../../core/utils/parental_control_helper.dart';

class ContinueWatchingScreen extends StatefulWidget {
  const ContinueWatchingScreen({super.key});

  @override
  State<ContinueWatchingScreen> createState() => _ContinueWatchingScreenState();
}

class _ContinueWatchingScreenState extends State<ContinueWatchingScreen> {
  List<Map<String, dynamic>> _continueWatchingList = [];
  bool _isLoading = true;
  String _sortBy = 'recent'; // 'recent', 'title', 'progress'
  
  // Remote control navigation
  final FocusNode _keyboardFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  int _focusedIndex = 0;
  bool _isAppBarFocused = false; // false = list items, true = app bar buttons

  @override
  void initState() {
    super.initState();
    _loadContinueWatching();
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
    
    if (_continueWatchingList.isEmpty) {
      if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.goBack) {
        Get.back();
      }
      return;
    }
    
    if (_isAppBarFocused) {
      _handleAppBarNavigation(key);
      return;
    }
    
    _handleListNavigation(key);
  }
  
  void _handleAppBarNavigation(LogicalKeyboardKey key) {
    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _isAppBarFocused = false;
        _focusedIndex = 0;
        _scrollToFocusedItem();
      });
    } else if (key == LogicalKeyboardKey.select || key == LogicalKeyboardKey.enter) {
      // Back button or other app bar actions
      Get.back();
    } else if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.goBack) {
      Get.back();
    }
  }
  
  void _handleListNavigation(LogicalKeyboardKey key) {
    if (_continueWatchingList.isEmpty) return;
    
    if (key == LogicalKeyboardKey.arrowUp) {
      if (_focusedIndex == 0) {
        setState(() {
          _isAppBarFocused = true;
        });
      } else {
        setState(() {
          _focusedIndex = (_focusedIndex - 1).clamp(0, _continueWatchingList.length - 1);
          _scrollToFocusedItem();
        });
      }
    } else if (key == LogicalKeyboardKey.arrowDown) {
      setState(() {
        _focusedIndex = (_focusedIndex + 1).clamp(0, _continueWatchingList.length - 1);
        _scrollToFocusedItem();
      });
    } else if (key == LogicalKeyboardKey.select || key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.mediaPlayPause) {
      _playVideo(_continueWatchingList[_focusedIndex]);
    } else if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.goBack) {
      Get.back();
    }
  }
  
  void _scrollToFocusedItem() {
    if (_scrollController.hasClients && _continueWatchingList.isNotEmpty) {
      final isPhone = _isPhone(context);
      final itemHeight = isPhone ? 350.0 : 250.0; // Approximate card height including spacing
      final scrollOffset = (_focusedIndex * itemHeight) - 200;
      
      _scrollController.animateTo(
        scrollOffset.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
      );
    }
  }


  Future<void> _loadContinueWatching() async {
    setState(() => _isLoading = true);
    
    try {
      final items = await StorageHelper.getContinueWatching();
      
      setState(() {
        _continueWatchingList = items;
        _sortItems();
        _isLoading = false;
        // Reset focus when list updates
        _focusedIndex = 0;
        _isAppBarFocused = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _sortItems() {
    switch (_sortBy) {
      case 'recent':
        _continueWatchingList.sort((a, b) {
          final aTime = DateTime.parse(a['lastWatched'] ?? DateTime.now().toIso8601String());
          final bTime = DateTime.parse(b['lastWatched'] ?? DateTime.now().toIso8601String());
          return bTime.compareTo(aTime);
        });
        break;
      case 'title':
        _continueWatchingList.sort((a, b) => 
          (a['title'] ?? '').toString().compareTo((b['title'] ?? '').toString())
        );
        break;
      case 'progress':
        _continueWatchingList.sort((a, b) {
          final aProgress = (a['progress'] ?? 0.0) as double;
          final bProgress = (b['progress'] ?? 0.0) as double;
          return bProgress.compareTo(aProgress);
        });
        break;
    }
  }

  Future<void> _removeItem(String id) async {
    await StorageHelper.removeFromContinueWatching(id);
    await _loadContinueWatching();
  }

  Future<void> _clearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Clear All',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Are you sure you want to clear all continue watching items?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear All', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await StorageHelper.clearContinueWatching();
      await _loadContinueWatching();
    }
  }

  void _playVideo(Map<String, dynamic> item) async {
    // Check parental controls - only block if content is adult
    if (ParentalControlHelper.shouldBlockAccess(
      contentName: item['title']?.toString(),
      categoryId: item['categoryId']?.toString(),
      type: item['type']?.toString() ?? 'vod',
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
        'title': item['title'],
        'url': item['url'],
        'icon': item['icon'],
        'type': item['type'] ?? 'vod',
        'hasCatchup': item['hasCatchup'] ?? false,
        'resumePosition': item['position'], // Pass resume position
      });
    });
  }

  String _formatDuration(int seconds) {
    final duration = Duration(seconds: seconds);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  String _getTimeAgo(String timestamp) {
    try {
      final dateTime = DateTime.parse(timestamp);
      final difference = DateTime.now().difference(dateTime);
      
      if (difference.inMinutes < 1) {
        return 'Just now';
      } else if (difference.inMinutes < 60) {
        return '${difference.inMinutes}m ago';
      } else if (difference.inHours < 24) {
        return '${difference.inHours}h ago';
      } else if (difference.inDays < 7) {
        return '${difference.inDays}d ago';
      } else {
        return '${(difference.inDays / 7).floor()}w ago';
      }
    } catch (e) {
      return '';
    }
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
                    Expanded(
                      child: _isLoading
                          ? _buildLoadingState()
                          : _continueWatchingList.isEmpty
                              ? _buildEmptyState(isPhone: isPhone)
                              : _buildContent(isPhone: isPhone),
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
              'Continue Watching',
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
          // Sort Menu
          PopupMenuButton<String>(
            icon: Container(
              padding: EdgeInsets.all(isPhone ? 8 : 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(isPhone ? 8 : 10),
              ),
              child: Icon(
                FontAwesomeIcons.arrowDownWideShort,
                color: Colors.white,
                size: isPhone ? 16 : 18,
              ),
            ),
            color: AppTheme.surfaceDark,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'recent',
                child: Row(
                  children: [
                    Icon(
                      FontAwesomeIcons.clock,
                        color: _sortBy == 'recent' ? AppTheme.primaryGreen : Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Recently Watched',
                      style: TextStyle(
                        color: _sortBy == 'recent' ? AppTheme.primaryGreen : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'title',
                child: Row(
                  children: [
                    Icon(
                      FontAwesomeIcons.textSlash,
                        color: _sortBy == 'title' ? AppTheme.primaryGreen : Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Title A-Z',
                      style: TextStyle(
                        color: _sortBy == 'title' ? AppTheme.primaryGreen : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'progress',
                child: Row(
                  children: [
                    Icon(
                      FontAwesomeIcons.chartLine,
                        color: _sortBy == 'progress' ? AppTheme.primaryGreen : Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Progress',
                      style: TextStyle(
                        color: _sortBy == 'progress' ? AppTheme.primaryGreen : Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            onSelected: (value) {
              setState(() {
                _sortBy = value;
                _sortItems();
                // Reset focus when sorting
                _focusedIndex = 0;
                _isAppBarFocused = false;
              });
            },
          ),
          if (_continueWatchingList.isNotEmpty) ...[
            SizedBox(width: isPhone ? 8 : 12),
            Container(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(isPhone ? 8 : 10),
              ),
              child: IconButton(
                icon: Icon(
                  FontAwesomeIcons.trashCan,
                  color: Colors.white70,
                  size: isPhone ? 16 : 18,
                ),
                onPressed: _clearAll,
                padding: EdgeInsets.all(isPhone ? 8 : 12),
              ),
            ),
          ],
        ],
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

  Widget _buildEmptyState({bool isPhone = false}) {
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
                FontAwesomeIcons.circlePlay,
                color: AppTheme.primaryGreen,
                size: isPhone ? 50 : 80,
              ),
            ),
            SizedBox(height: isPhone ? 20 : 24),
            Text(
              'No videos to continue',
              style: TextStyle(
                color: Colors.white,
                fontSize: isPhone ? 18 : 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: isPhone ? 10 : 12),
            Text(
              'Videos you start watching will appear here',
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

  Widget _buildContent({bool isPhone = false}) {
    return RefreshIndicator(
      color: AppTheme.primaryGreen,
      onRefresh: _loadContinueWatching,
      child: ListView.builder(
        controller: _scrollController,
        padding: EdgeInsets.all(isPhone ? 12 : 20),
        itemCount: _continueWatchingList.length,
        itemBuilder: (context, index) {
          return _buildContinueWatchingCard(
            _continueWatchingList[index],
            isPhone: isPhone,
            isFocused: !_isAppBarFocused && index == _focusedIndex,
          );
        },
      ),
    );
  }

  Widget _buildContinueWatchingCard(Map<String, dynamic> item, {bool isPhone = false, bool isFocused = false}) {
    final progress = (item['progress'] ?? 0.0) as double;
    final title = item['title'] ?? 'Unknown';
    final type = item['type'] ?? 'vod';
    final icon = item['icon'];
    final position = item['position'] ?? 0;
    final duration = item['duration'] ?? 0;
    final lastWatched = item['lastWatched'] ?? DateTime.now().toIso8601String();

    return Container(
      margin: EdgeInsets.only(bottom: isPhone ? 12 : 24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceDark,
        borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(isPhone ? 12 : 16),
        child: isPhone
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Thumbnail Section
                  GestureDetector(
                    onTap: () => _playVideo(item),
                    child: Container(
                      width: double.infinity,
                      height: 200,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppTheme.primaryGreen.withValues(alpha: 0.3),
                            AppTheme.surfaceDark,
                          ],
                        ),
                      ),
                      child: Stack(
                        children: [
                          // Thumbnail
                          if (icon != null && icon.toString().isNotEmpty)
                            CachedNetworkImage(
                              imageUrl: icon.toString(),
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.cover,
                              errorWidget: (context, url, error) => _buildDefaultThumbnail(title, isPhone),
                            )
                          else
                            _buildDefaultThumbnail(title, isPhone),
                          
                          // Gradient Overlay
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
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
                          ),
                          
                          // Play Button
                          Positioned.fill(
                            child: Center(
                              child: Container(
                                padding: EdgeInsets.all(isPhone ? 12 : 16),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryGreen.withValues(alpha: 0.9),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                                      blurRadius: 20,
                                      spreadRadius: 5,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  FontAwesomeIcons.play,
                                  color: Colors.white,
                                  size: isPhone ? 24 : 28,
                                ),
                              ),
                            ),
                          ),
                          
                          // Progress Bar
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              height: 4,
                              color: Colors.white.withValues(alpha: 0.2),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: progress.clamp(0.0, 1.0),
                                child: Container(
                                  color: AppTheme.primaryGreen,
                                ),
                              ),
                            ),
                          ),
                          
                          // Type Badge
                          Positioned(
                            top: isPhone ? 8 : 12,
                            left: isPhone ? 8 : 12,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: isPhone ? 8 : 10,
                                vertical: isPhone ? 4 : 6,
                              ),
                              decoration: BoxDecoration(
                                color: type == 'live' 
                                    ? Colors.red 
                                    : AppTheme.primaryGreen.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(isPhone ? 6 : 8),
                              ),
                              child: Text(
                                type.toUpperCase(),
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: isPhone ? 9 : 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                          
                          // Progress Percentage
                          Positioned(
                            top: isPhone ? 8 : 12,
                            right: isPhone ? 8 : 12,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: isPhone ? 8 : 10,
                                vertical: isPhone ? 4 : 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(isPhone ? 6 : 8),
                              ),
                              child: Text(
                                '${(progress * 100).toInt()}%',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: isPhone ? 10 : 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Info Section
                  Padding(
                    padding: EdgeInsets.all(isPhone ? 12 : 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: isPhone ? 15 : 20,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                FontAwesomeIcons.xmark,
                                color: Colors.white.withValues(alpha: 0.6),
                                size: isPhone ? 18 : 20,
                              ),
                              onPressed: () => _removeItem(item['id'] ?? item['url'] ?? ''),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                            ),
                          ],
                        ),
                        SizedBox(height: isPhone ? 8 : 12),
                        
                        // Time Info
                        Row(
                          children: [
                            Icon(
                              FontAwesomeIcons.clock,
                              color: Colors.white.withValues(alpha: 0.5),
                              size: isPhone ? 12 : 14,
                            ),
                            SizedBox(width: isPhone ? 6 : 8),
                            Text(
                              _getTimeAgo(lastWatched),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: isPhone ? 12 : 14,
                              ),
                            ),
                            if (duration > 0) ...[
                              SizedBox(width: isPhone ? 12 : 20),
                              Icon(
                                FontAwesomeIcons.hourglass,
                                color: Colors.white.withValues(alpha: 0.5),
                                size: isPhone ? 12 : 14,
                              ),
                              SizedBox(width: isPhone ? 6 : 8),
                              Expanded(
                                child: Text(
                                  '${_formatDuration(duration - position)} left',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.7),
                                    fontSize: isPhone ? 12 : 14,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                        
                        SizedBox(height: isPhone ? 12 : 16),
                        
                        // Action Buttons
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _playVideo(item),
                                icon: Icon(FontAwesomeIcons.play, size: isPhone ? 12 : 14),
                                label: Text('Resume', style: TextStyle(fontSize: isPhone ? 13 : 14)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryGreen,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(
                                    vertical: isPhone ? 10 : 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(isPhone ? 8 : 10),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: isPhone ? 8 : 12),
                            OutlinedButton.icon(
                              onPressed: () {
                                final restartItem = Map<String, dynamic>.from(item);
                                restartItem['position'] = 0;
                                _playVideo(restartItem);
                              },
                              icon: Icon(FontAwesomeIcons.arrowRotateLeft, size: isPhone ? 12 : 14),
                              label: Text('Restart', style: TextStyle(fontSize: isPhone ? 13 : 14)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white30),
                                padding: EdgeInsets.symmetric(
                                  vertical: isPhone ? 10 : 14,
                                  horizontal: isPhone ? 12 : 20,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(isPhone ? 8 : 10),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Thumbnail Section
                  GestureDetector(
                    onTap: () => _playVideo(item),
                    child: Container(
                      width: 300,
                      height: 180,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppTheme.primaryGreen.withValues(alpha: 0.3),
                            AppTheme.surfaceDark,
                          ],
                        ),
                      ),
                      child: Stack(
                        children: [
                          // Thumbnail
                          if (icon != null && icon.toString().isNotEmpty)
                            CachedNetworkImage(
                              imageUrl: icon.toString(),
                              width: double.infinity,
                              height: double.infinity,
                              fit: BoxFit.cover,
                              errorWidget: (context, url, error) => _buildDefaultThumbnail(title, isPhone),
                            )
                          else
                            _buildDefaultThumbnail(title, isPhone),
                          
                          // Gradient Overlay
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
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
                          ),
                          
                          // Play Button
                          Positioned.fill(
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryGreen.withValues(alpha: 0.9),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                                      blurRadius: 20,
                                      spreadRadius: 5,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  FontAwesomeIcons.play,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                            ),
                          ),
                          
                          // Progress Bar
                          Positioned(
                            bottom: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              height: 4,
                              color: Colors.white.withValues(alpha: 0.2),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: progress.clamp(0.0, 1.0),
                                child: Container(
                                  color: AppTheme.primaryGreen,
                                ),
                              ),
                            ),
                          ),
                          
                          // Type Badge
                          Positioned(
                            top: 12,
                            left: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: type == 'live' 
                                    ? Colors.red 
                                    : AppTheme.primaryGreen.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                type.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ),
                          
                          // Progress Percentage
                          Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.7),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${(progress * 100).toInt()}%',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  // Info Section
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  FontAwesomeIcons.xmark,
                                  color: Colors.white70,
                                  size: 20,
                                ),
                                onPressed: () => _removeItem(item['id'] ?? item['url'] ?? ''),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          
                          // Time Info
                          Row(
                            children: [
                              const Icon(
                                FontAwesomeIcons.clock,
                                color: Colors.white54,
                                size: 14,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _getTimeAgo(lastWatched),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                              if (duration > 0) ...[
                                const SizedBox(width: 20),
                                const Icon(
                                  FontAwesomeIcons.hourglass,
                                  color: Colors.white54,
                                  size: 14,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${_formatDuration(duration - position)} left',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // Action Buttons
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _playVideo(item),
                                  icon: const Icon(FontAwesomeIcons.play, size: 14),
                                  label: const Text('Resume'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.primaryGreen,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              OutlinedButton.icon(
                                onPressed: () {
                                  final restartItem = Map<String, dynamic>.from(item);
                                  restartItem['position'] = 0;
                                  _playVideo(restartItem);
                                },
                                icon: const Icon(FontAwesomeIcons.arrowRotateLeft, size: 14),
                                label: const Text('Restart'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white30),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                    horizontal: 20,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildDefaultThumbnail(String title, bool isPhone) {
    return Container(
      color: AppTheme.surfaceDark,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              FontAwesomeIcons.film,
              color: Colors.white.withValues(alpha: 0.3),
              size: isPhone ? 40 : 48,
            ),
            SizedBox(height: isPhone ? 8 : 12),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: isPhone ? 12 : 20),
              child: Text(
                title,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: isPhone ? 12 : 14,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

