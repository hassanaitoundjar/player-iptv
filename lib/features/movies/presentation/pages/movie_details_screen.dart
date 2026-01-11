import '../../../../core/exports/app_exports.dart';
import '../../../../core/utils/parental_control_helper.dart';

class MovieDetailsScreen extends StatefulWidget {
  const MovieDetailsScreen({super.key});

  @override
  State<MovieDetailsScreen> createState() => _MovieDetailsScreenState();
}

class _MovieDetailsScreenState extends State<MovieDetailsScreen> {
  final ApiService _apiService = ApiService();
  final ScrollController _scrollController = ScrollController();
  
  late VodModel movie;
  VodInfoModel? _movieInfo;
  bool _isLoading = true;
  bool _isFavorite = false;
  
  // Remote control state
  int _focusedButtonIndex = 0; // 0 = Play, 1 = Favorite, 2 = Back
  final int _totalButtons = 3;
  final FocusNode _playButtonFocus = FocusNode();
  final FocusNode _favoriteButtonFocus = FocusNode();
  final FocusNode _backButtonFocus = FocusNode();
  final FocusNode _keyboardListenerFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    
    movie = Get.arguments as VodModel;
    _isFavorite = StorageHelper.isFavorite(movie.streamId.toString());
    _loadMovieDetails();
    
    // Add focus listeners
    _playButtonFocus.addListener(_onFocusChange);
    _favoriteButtonFocus.addListener(_onFocusChange);
    _backButtonFocus.addListener(_onFocusChange);
    
    // Request focus on play button after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _playButtonFocus.requestFocus();
      setState(() => _focusedButtonIndex = 0);
    });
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
  
  void _onFocusChange() {
    if (_playButtonFocus.hasFocus) {
      setState(() => _focusedButtonIndex = 0);
    } else if (_favoriteButtonFocus.hasFocus) {
      setState(() => _focusedButtonIndex = 1);
    } else if (_backButtonFocus.hasFocus) {
      setState(() => _focusedButtonIndex = 2);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _playButtonFocus.removeListener(_onFocusChange);
    _favoriteButtonFocus.removeListener(_onFocusChange);
    _backButtonFocus.removeListener(_onFocusChange);
    _playButtonFocus.dispose();
    _favoriteButtonFocus.dispose();
    _backButtonFocus.dispose();
    _keyboardListenerFocus.dispose();
    // Restore all orientations
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  Future<void> _loadMovieDetails() async {
    setState(() => _isLoading = true);
    
    try {
      final info = await _apiService.getVodInfo(movie.streamId.toString());
      setState(() {
        _movieInfo = info;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _toggleFavorite() async {
    if (_isFavorite) {
      await StorageHelper.removeFromFavorites(movie.streamId.toString());
    } else {
      await StorageHelper.addToFavorites(movie.streamId.toString());
    }
    setState(() {
      _isFavorite = !_isFavorite;
    });
  }

  void _playMovie() async {
    // Check parental controls - only block if content is adult
    if (ParentalControlHelper.shouldBlockAccess(
      contentName: movie.name,
      categoryId: movie.categoryId,
      type: 'movie',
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
    
    // Small delay to ensure orientation is unlocked before navigation
    Future.delayed(const Duration(milliseconds: 50), () {
      Get.toNamed('/player', arguments: {
        'type': 'movie',
        'id': movie.streamId,
        'title': movie.name,
        'url': _apiService.buildVodStreamUrl(movie.streamId.toString(), extension: movie.containerExtension),
        'icon': movie.streamIcon,
        'categoryId': movie.categoryId,
      });
    });
  }

  // Remote control navigation
  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      final key = event.logicalKey;
      
      if (key == LogicalKeyboardKey.arrowLeft) {
        _moveFocusLeft();
        return KeyEventResult.handled;
      } else if (key == LogicalKeyboardKey.arrowRight) {
        _moveFocusRight();
        return KeyEventResult.handled;
      } else if (key == LogicalKeyboardKey.select || key == LogicalKeyboardKey.enter) {
        _executeButtonAction(_focusedButtonIndex);
        return KeyEventResult.handled;
      } else if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.goBack) {
        Get.back();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }
  
  void _moveFocusLeft() {
    setState(() {
      if (_focusedButtonIndex > 0) {
        _focusedButtonIndex--;
      } else {
        _focusedButtonIndex = _totalButtons - 1; // Wrap to back button
      }
      _requestFocusForIndex(_focusedButtonIndex);
    });
  }
  
  void _moveFocusRight() {
    setState(() {
      if (_focusedButtonIndex < _totalButtons - 1) {
        _focusedButtonIndex++;
      } else {
        _focusedButtonIndex = 0; // Wrap to play button
      }
      _requestFocusForIndex(_focusedButtonIndex);
    });
  }
  
  void _requestFocusForIndex(int index) {
    switch (index) {
      case 0:
        _playButtonFocus.requestFocus();
        break;
      case 1:
        _favoriteButtonFocus.requestFocus();
        break;
      case 2:
        _backButtonFocus.requestFocus();
        break;
    }
  }
  
  void _handleKeyEventGlobal(KeyEvent event) {
    if (event is KeyDownEvent) {
      final key = event.logicalKey;
      
      if (key == LogicalKeyboardKey.arrowLeft) {
        _moveFocusLeft();
      } else if (key == LogicalKeyboardKey.arrowRight) {
        _moveFocusRight();
      } else if (key == LogicalKeyboardKey.select || key == LogicalKeyboardKey.enter) {
        _executeButtonAction(_focusedButtonIndex);
      } else if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.goBack) {
        Get.back();
      } else if (key == LogicalKeyboardKey.arrowDown) {
        // Scroll down
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            (_scrollController.offset + 100).clamp(0.0, _scrollController.position.maxScrollExtent),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        }
      } else if (key == LogicalKeyboardKey.arrowUp) {
        // Scroll up
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            (_scrollController.offset - 100).clamp(0.0, _scrollController.position.maxScrollExtent),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        }
      } else if (key == LogicalKeyboardKey.mediaPlayPause) {
        _playMovie();
      } else if (key == LogicalKeyboardKey.keyF) {
        _toggleFavorite();
      }
    }
  }

  void _executeButtonAction(int index) {
    switch (index) {
      case 0:
        _playMovie();
        break;
      case 1:
        _toggleFavorite();
        break;
      case 2:
        Get.back();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = _isPhone(context);
    return KeyboardListener(
      focusNode: _keyboardListenerFocus,
      onKeyEvent: _handleKeyEventGlobal,
      child: Scaffold(
        body: Container(
          color: AppTheme.backgroundDark,
          child: Stack(
            children: [
              // Background Image with Gradient
              if (movie.streamIcon.isNotEmpty)
                Positioned.fill(
                  child: Stack(
                    children: [
                      CachedNetworkImage(
                        imageUrl: movie.streamIcon,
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
                        controller: _scrollController,
                        padding: EdgeInsets.all(isPhone ? 12 : 30),
                        child: isPhone
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Poster
                                  Center(child: _buildPoster(isPhone: isPhone)),
                                  const SizedBox(height: 16),
                                  // Details
                                  _buildDetails(isPhone: isPhone),
                                ],
                              )
                            : Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Poster
                                  _buildPoster(isPhone: isPhone),
                                  SizedBox(width: isPhone ? 16 : 40),
                                  // Details
                                  Expanded(
                                    child: _buildDetails(isPhone: isPhone),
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
          _buildBackButton(isPhone: isPhone),
          SizedBox(width: isPhone ? 10 : 16),
          Text(
            'Movie Details',
            style: TextStyle(
              color: Colors.white,
              fontSize: isPhone ? 16 : 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (!isPhone) ...[
            const Spacer(),
            Text(
              '↑↓ Scroll • ←→ Navigate • Enter Select • ESC Back',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.5),
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBackButton({bool isPhone = false}) {
    return Focus(
      focusNode: _backButtonFocus,
      onKeyEvent: _handleKeyEvent,
      child: Builder(
        builder: (context) {
          final isFocused = Focus.of(context).hasFocus;
          
          return GestureDetector(
            onTap: () => Get.back(),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.all(isPhone ? 6 : 12),
              decoration: BoxDecoration(
                color: isFocused 
                    ? AppTheme.primaryGreen.withValues(alpha: 0.2)
                    : Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(isPhone ? 6 : 8),
                border: Border.all(
                  color: isFocused ? AppTheme.primaryGreen : Colors.transparent,
                  width: isFocused ? (isPhone ? 2 : 3) : 0,
                ),
                boxShadow: isFocused ? [
                  BoxShadow(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.4),
                    blurRadius: isPhone ? 10 : 15,
                    spreadRadius: isPhone ? 1 : 2,
                  ),
                ] : null,
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                transform: Matrix4.identity()..scale(isFocused ? (isPhone ? 1.05 : 1.1) : 1.0),
                child: Icon(
                  FontAwesomeIcons.arrowLeft,
                  color: isFocused ? AppTheme.primaryGreen : Colors.white,
                  size: isPhone ? 16 : 20,
                ),
              ),
            ),
          );
        },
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
        child: movie.streamIcon.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: movie.streamIcon,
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
                      FontAwesomeIcons.film,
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
                    FontAwesomeIcons.film,
                    color: Colors.white,
                    size: isPhone ? 40 : 60,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildDetails({bool isPhone = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title
        Text(
          movie.name,
          style: TextStyle(
            color: Colors.white,
            fontSize: isPhone ? 20 : 36,
            fontWeight: FontWeight.bold,
            height: 1.2,
          ),
        ),
        
        SizedBox(height: isPhone ? 10 : 16),
        
        // Meta Info
        Wrap(
          spacing: isPhone ? 8 : 20,
          runSpacing: isPhone ? 6 : 10,
          children: [
            if (_movieInfo?.info.releasedate.isNotEmpty ?? false)
              _buildMetaChip(
                FontAwesomeIcons.calendar,
                _movieInfo!.info.releasedate,
                isPhone: isPhone,
              ),
            if (movie.ratingValue > 0)
              _buildMetaChip(
                FontAwesomeIcons.star,
                movie.ratingValue.toStringAsFixed(1),
                color: const Color(0xFFFFD700),
                isPhone: isPhone,
              ),
            if (_movieInfo?.info.duration.isNotEmpty ?? false)
              _buildMetaChip(
                FontAwesomeIcons.clock,
                _formatRuntime(_movieInfo!.info.duration),
                isPhone: isPhone,
              ),
            if (_movieInfo?.info.genre.isNotEmpty ?? false)
              _buildMetaChip(
                FontAwesomeIcons.tag,
                _movieInfo!.info.genre,
                isPhone: isPhone,
              ),
            if (_getAgeRating().isNotEmpty)
              _buildMetaChip(
                FontAwesomeIcons.shieldHalved,
                _getAgeRating(),
                isPhone: isPhone,
              ),
          ],
        ),
        
        SizedBox(height: isPhone ? 16 : 30),
        
        // Action Buttons
        Wrap(
          spacing: isPhone ? 10 : 16,
          runSpacing: isPhone ? 10 : 0,
          children: [
            // Play Button
            Focus(
              focusNode: _playButtonFocus,
              onKeyEvent: _handleKeyEvent,
              child: Builder(
                builder: (context) {
                  final isFocused = Focus.of(context).hasFocus;
                  return _buildActionButton(
                    icon: FontAwesomeIcons.play,
                    label: 'Play Movie',
                    onPressed: _playMovie,
                    isPrimary: true,
                    isFocused: isFocused,
                    isPhone: isPhone,
                  );
                },
              ),
            ),
            
            // Favorite Button
            Focus(
              focusNode: _favoriteButtonFocus,
              onKeyEvent: _handleKeyEvent,
              child: Builder(
                builder: (context) {
                  final isFocused = Focus.of(context).hasFocus;
                  return _buildActionButton(
                    icon: _isFavorite ? FontAwesomeIcons.solidHeart : FontAwesomeIcons.heart,
                    label: _isFavorite ? 'Remove from Favorites' : 'Add to Favorites',
                    onPressed: _toggleFavorite,
                    isPrimary: false,
                    isFocused: isFocused,
                    iconColor: _isFavorite ? AppTheme.favoriteRed : null,
                    isPhone: isPhone,
                  );
                },
              ),
            ),
          ],
        ),
        
        SizedBox(height: isPhone ? 16 : 30),
        
        // Plot/Description
        if (_movieInfo?.info.plot.isNotEmpty ?? false) ...[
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
            _movieInfo!.info.plot,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: isPhone ? 12 : 15,
              height: 1.6,
            ),
          ),
          SizedBox(height: isPhone ? 16 : 30),
        ],
        
        // Additional Info
        if (_isLoading)
          Center(
            child: LoadingAnimationWidget.staggeredDotsWave(
              color: AppTheme.primaryGreen,
              size: isPhone ? 30 : 40,
            ),
          )
        else if (_movieInfo != null) ...[
          SizedBox(height: isPhone ? 12 : 20),
          Text(
            'Details',
            style: TextStyle(
              color: Colors.white,
              fontSize: isPhone ? 16 : 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: isPhone ? 12 : 16),
          if (_movieInfo!.info.director.isNotEmpty)
            _buildInfoRow('Director', _movieInfo!.info.director, isPhone: isPhone),
          if (_getCast().isNotEmpty)
            _buildInfoRow('Cast', _getCast(), isPhone: isPhone),
          if (_movieInfo!.info.country.isNotEmpty)
            _buildInfoRow('Country', _movieInfo!.info.country, isPhone: isPhone),
        ],
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required bool isPrimary,
    required bool isFocused,
    Color? iconColor,
    bool isPhone = false,
  }) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(isPhone ? 20 : 30),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: isPhone ? 16 : 32,
          vertical: isPhone ? 10 : 16,
        ),
        decoration: BoxDecoration(
          color: isPrimary 
              ? (isFocused ? AppTheme.primaryGreen.withValues(alpha: 0.9) : AppTheme.primaryGreen)
              : (isFocused ? Colors.white.withValues(alpha: 0.15) : Colors.transparent),
          borderRadius: BorderRadius.circular(isPhone ? 20 : 30),
          border: Border.all(
            color: isPrimary 
                ? (isFocused ? Colors.white.withValues(alpha: 0.5) : Colors.transparent)
                : (isFocused ? AppTheme.primaryGreen : Colors.white),
            width: isPhone ? 1.5 : 2,
          ),
          boxShadow: isFocused ? [
            BoxShadow(
              color: (isPrimary ? AppTheme.primaryGreen : Colors.white).withValues(alpha: 0.3),
              blurRadius: isPhone ? 12 : 20,
              offset: Offset(0, isPhone ? 3 : 5),
            ),
          ] : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: isPhone ? 12 : 16,
              color: iconColor ?? Colors.white,
            ),
            SizedBox(width: isPhone ? 8 : 12),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: isPhone ? 12 : 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaChip(IconData icon, String text, {Color? color, bool isPhone = false}) {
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

  Widget _buildInfoRow(String label, String value, {bool isPhone = false}) {
    if (value.isEmpty) return const SizedBox.shrink();
    
    return Padding(
      padding: EdgeInsets.only(bottom: isPhone ? 8 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: isPhone ? 80 : 120,
            child: Text(
              '$label:',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: isPhone ? 12 : 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Colors.white,
                fontSize: isPhone ? 12 : 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatRuntime(String runtime) {
    if (runtime.isEmpty) return '';
    
    // If it already contains 'h' or 'min', return as is
    if (runtime.contains('h') || runtime.contains('min')) {
      return runtime;
    }
    
    // Try to parse as minutes
    final minutes = int.tryParse(runtime);
    if (minutes == null) return runtime;
    
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    
    if (hours > 0 && mins > 0) {
      return '${hours}h ${mins}min';
    } else if (hours > 0) {
      return '${hours}h';
    } else {
      return '${mins}min';
    }
  }

  String _getCast() {
    if (_movieInfo == null) return '';
    
    // Prefer actors field, fallback to cast field
    String actors = _movieInfo!.info.actors.isNotEmpty 
        ? _movieInfo!.info.actors 
        : _movieInfo!.info.cast;
    
    if (actors.isEmpty) return '';
    
    // Clean up the cast string - remove any JSON-like formatting
    String cleaned = actors.trim();
    
    // If it contains JSON-like structures, return empty (don't show technical data)
    if (cleaned.contains('{') || cleaned.contains('[') || 
        cleaned.contains('codec') || cleaned.contains('index:') ||
        cleaned.contains('sample_rate') || cleaned.contains('channels:')) {
      return '';
    }
    
    // Remove any curly braces or brackets and their contents
    cleaned = cleaned.replaceAll(RegExp(r'\{[^}]*\}'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\[[^\]]*\]'), '');
    
    // Split by common separators and clean up
    final separators = [',', '|', ';', '\n'];
    for (var sep in separators) {
      if (cleaned.contains(sep)) {
        final parts = cleaned.split(sep)
            .map((p) => p.trim())
            .where((p) => p.isNotEmpty && 
                !p.contains('{') && 
                !p.contains('[') &&
                !p.contains('codec') &&
                !p.contains('index') &&
                p.length < 100)
            .toList();
        if (parts.isNotEmpty) {
          return parts.join(', ');
        }
      }
    }
    
    // If cleaned string is too long or looks like JSON, return empty
    if (cleaned.length > 200 || cleaned.contains('"') || cleaned.contains(':')) {
      return '';
    }
    
    return cleaned.trim();
  }

  String _getAgeRating() {
    if (_movieInfo == null) return '';
    
    // Prefer age field, fallback to mpaaRating
    String age = _movieInfo!.info.age.isNotEmpty 
        ? _movieInfo!.info.age 
        : _movieInfo!.info.mpaaRating;
    
    if (age.isEmpty) return '';
    
    // Clean up age rating - remove any JSON-like formatting
    String cleaned = age.trim();
    
    // If it contains JSON-like structures or technical data, return empty
    if (cleaned.contains('{') || cleaned.contains('[') || 
        cleaned.contains('language') || cleaned.contains('codec') ||
        cleaned.contains('index:') || cleaned.contains('sample_rate') ||
        cleaned.length > 50) {
      return '';
    }
    
    // Remove any curly braces or brackets
    cleaned = cleaned.replaceAll(RegExp(r'\{[^}]*\}'), '');
    cleaned = cleaned.replaceAll(RegExp(r'\[[^\]]*\]'), '');
    cleaned = cleaned.trim();
    
    if (cleaned.isEmpty) return '';
    
    // Format common age ratings
    final lower = cleaned.toLowerCase();
    if (lower.contains('pg-13') || lower.contains('pg13')) {
      return 'PG-13';
    } else if (lower.contains('pg') && !lower.contains('pg-13')) {
      return 'PG';
    } else if (lower == 'r' || lower.contains(' rated r')) {
      return 'R';
    } else if (lower == 'g' || lower.contains('rated g')) {
      return 'G';
    } else if (lower.contains('nc-17') || lower.contains('nc17')) {
      return 'NC-17';
    } else if (lower.contains('tv-') || lower.contains('tv ')) {
      // Extract TV rating like TV-14, TV-MA
      final tvMatch = RegExp(r'tv-?([a-z0-9]+)', caseSensitive: false).firstMatch(lower);
      if (tvMatch != null) {
        return 'TV-${tvMatch.group(1)!.toUpperCase()}';
      }
    }
    
    // If it's just a number, add "+" for age ratings
    final numericAge = int.tryParse(cleaned);
    if (numericAge != null && numericAge > 0 && numericAge < 100) {
      return '${numericAge}+';
    }
    
    // If it looks like a valid rating format, return it
    if (RegExp(r'^[A-Z0-9+\-]+$', caseSensitive: false).hasMatch(cleaned) && cleaned.length <= 10) {
      return cleaned.toUpperCase();
    }
    
    return '';
  }
}