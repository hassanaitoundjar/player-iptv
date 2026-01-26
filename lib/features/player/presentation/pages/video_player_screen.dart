import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import '../../../../core/exports/app_exports.dart';
import '../../../../core/utils/pip_helper.dart';
import '../../../../core/utils/adaptive_bitrate_helper.dart';
import '../../../../core/utils/background_audio_service.dart';
import '../../../../data/services/api_service.dart';
import 'package:volume_controller/volume_controller.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'dart:math' show pow;
import 'dart:io' show HttpClient;

class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({super.key});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final Player player;
  late final VideoController controller;

  String title = '';
  String url = '';
  String? icon;
  String type = 'live';
  String? categoryId;
  String _streamId = '';
  Duration? resumePosition;

  // Series episode tracking
  String? _seriesId;
  String? _seriesName;
  String? _currentSeason;
  String? _currentEpisodeNum;
  SeriesInfoModel? _seriesInfo;
  Episode? _nextEpisode;
  bool _isLoadingNextEpisode = false;

  bool _isPlaying = false;
  bool _showControls = true;
  bool _isLoading = true;
  bool _isFullscreen = false;
  bool _isPipMode = false;
  bool _isLandscape = false; // Track current orientation preference
  bool _isMuted = false;
  double _volume = 100.0;
  double _playbackSpeed = 1.0;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isBuffering = false;
  String? _errorMessage;

  // Track information
  List<AudioTrack> _audioTracks = [];
  List<SubtitleTrack> _subtitleTracks = [];
  AudioTrack? _selectedAudioTrack;
  SubtitleTrack? _selectedSubtitleTrack;

  // Subtitle settings
  int _subtitleColor = 0xFFFFFFFF; // Default: white
  double _subtitleSize = 24.0; // Default: 24
  double _subtitlePosition =
      0.85; // Default: near bottom (0.0 = top, 1.0 = bottom)
  String _subtitleAlignment = 'center'; // Default: center (left, center, right)

  // Player settings
  bool _hardwareAcceleration = true;
  int _minBufferDuration = 3; // seconds
  int _maxBufferDuration = 30; // seconds

  // Adaptive bitrate
  final AdaptiveBitrateHelper _adaptiveBitrate = AdaptiveBitrateHelper();

  // API service
  final ApiService _apiService = ApiService();

  // Background audio service
  final BackgroundAudioService _backgroundAudio = BackgroundAudioService();

  // Volume and brightness controllers
  final VolumeController _volumeController = VolumeController();
  double _initialBrightness = 0.5;
  double _initialVolume = 0.5;

  // Gesture state
  double _scale = 1.0;
  double _baseScale = 1.0;

  Timer? _controlsTimer;
  Timer? _positionTimer;
  Timer? _saveProgressTimer;

  // Retry logic
  int _retryCount = 0;
  static const int _maxRetries = 3;
  Timer? _retryTimer;
  bool _isRetrying = false;

  // Next episode UI
  bool _showNextEpisodeUI = false;
  Timer? _nextEpisodeUITimer;

  @override
  void initState() {
    super.initState();

    // Hide system UI for immersive experience
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);

    final args = Get.arguments as Map<String, dynamic>?;
    title = args?['title'] ?? 'Video Player';
    url = args?['url'] ?? '';
    icon = args?['icon'];
    type = args?['type'] ?? 'live';
    categoryId = args?['categoryId']?.toString();
    _streamId = args?['id']?.toString() ?? '';

    // Series episode tracking
    if (type == 'series') {
      _seriesId = args?['seriesId']?.toString();
      _seriesName = args?['seriesName']?.toString();
      _currentSeason = args?['season']?.toString();
      _currentEpisodeNum = args?['episodeNum']?.toString();
      if (args?['seriesInfo'] != null) {
        _seriesInfo = args!['seriesInfo'] as SeriesInfoModel;
        _findNextEpisode();
      } else if (_seriesId != null) {
        // Load series info if not provided
        _loadSeriesInfo();
      }
    }

    // Get resume position if provided
    if (args?['resumePosition'] != null) {
      final pos = args!['resumePosition'];
      if (pos is int) {
        resumePosition = Duration(seconds: pos);
      } else if (pos is Duration) {
        resumePosition = pos;
      }
    }

    // Load subtitle settings
    _subtitleColor = StorageHelper.getSubtitleColor();
    _subtitleSize = StorageHelper.getSubtitleSize();
    _subtitlePosition = StorageHelper.getSubtitlePosition();
    _subtitleAlignment = StorageHelper.getSubtitleAlignment();

    // Load player settings
    _hardwareAcceleration = StorageHelper.getHardwareAcceleration();
    _minBufferDuration = StorageHelper.getMinBufferDuration();
    _maxBufferDuration = StorageHelper.getMaxBufferDuration();

    // Initialize adaptive bitrate
    _adaptiveBitrate.initialize();

    // Initialize brightness and volume
    _initBrightnessAndVolume();

    // Initialize player with proper configuration
    // Note: Hardware acceleration and buffer settings are handled by media_kit automatically
    // For explicit control, we can add MPV options in the future if needed
    final playerConfig = PlayerConfiguration(
      title: title,
      logLevel: MPVLogLevel.info,
    );

    player = Player(configuration: playerConfig);

    // Note: media_kit handles hardware acceleration automatically
    // Buffer settings are managed by the player's internal buffering system
    // For advanced control, we would need to use MPV's native API which requires
    // platform-specific implementations

    controller = VideoController(player);

    // Listen for track changes
    player.stream.tracks.listen((tracks) {
      if (mounted) {
        setState(() {
          _audioTracks = tracks.audio;
          _subtitleTracks = tracks.subtitle;
        });
      }
    });

    player.stream.track.listen((track) {
      if (mounted) {
        setState(() {
          _selectedAudioTrack = track.audio;
          _selectedSubtitleTrack = track.subtitle;
        });
      }
    });

    // Setup player listeners
    player.stream.playing.listen((playing) {
      if (mounted) {
        setState(() => _isPlaying = playing);
      }
    });

    player.stream.buffering.listen((buffering) {
      if (mounted) {
        setState(() => _isBuffering = buffering);
      }
    });

    player.stream.position.listen((position) {
      if (mounted) {
        setState(() => _position = position);
      }
    });

    player.stream.duration.listen((duration) {
      if (mounted) {
        setState(() => _duration = duration);
      }
    });

    player.stream.error.listen((error) {
      if (mounted) {
        _handlePlaybackError(error);
      }
    });

    player.stream.completed.listen((completed) {
      if (completed && mounted) {
        // Don't auto-close for live TV streams - they may appear as completed
        // due to network issues, stream restarts, or end of buffer
        if (type == 'live') {
          // For live streams, try to reconnect instead of closing
          _scheduleRetry();
          return;
        }

        // Hide next episode UI if showing
        _hideNextEpisodeUI();

        // Show interstitial ad after video completes (only for VOD, not live, and if not premium)
        if (!StorageHelper.isPremium()) {
          AdMobService().showInterstitialAd().then((_) {
            Get.back();
          });
        } else {
          Get.back();
        }
      }
    });

    // Start position timer
    _positionTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted && player.state.playing) {
        setState(() {
          _position = player.state.position;
        });

        // Check if we should show next episode UI (1 minute before end)
        if (type == 'series' && _nextEpisode != null && !_showNextEpisodeUI) {
          final timeRemaining = _duration - _position;
          if (timeRemaining.inSeconds <= 60 && timeRemaining.inSeconds > 0) {
            _showNextEpisodeUI = true;
            _startNextEpisodeUICountdown();
          }
        }
      }
    });

    // Start progress saving timer (save every 1 minute)
    if (type != 'live') {
      _saveProgressTimer = Timer.periodic(const Duration(minutes: 1), (_) {
        _saveWatchingProgress();
      });
    }

    // Load video
    if (url.isNotEmpty) {
      _loadVideo();
    } else {
      setState(() {
        _errorMessage = 'No video URL provided';
        _isLoading = false;
      });
    }

    // Auto-hide controls
    _resetControlsTimer();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Don't force any orientation - let user control it manually
    _setOrientation();
    // Initialize orientation state based on current orientation
    if (mounted) {
      final mediaQuery = MediaQuery.of(context);
      _isLandscape = mediaQuery.orientation == Orientation.landscape;
    }
  }

  void _setOrientation() {
    // Don't force any orientation - let user control it manually
    // Allow all orientations
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  void _toggleOrientation() {
    setState(() {
      _isLandscape = !_isLandscape;
    });

    if (_isLandscape) {
      // Force landscape
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      // Force portrait
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    }
  }

  bool _isPortrait(BuildContext context) {
    return MediaQuery.of(context).orientation == Orientation.portrait;
  }

  bool _isPhone(BuildContext context) {
    final shortestSide = MediaQuery.of(context).size.shortestSide;
    return shortestSide < 600;
  }

  Future<bool> _validateUrl(String url) async {
    if (url.isEmpty) {
      return false;
    }

    try {
      final uri = Uri.parse(url);
      if (!uri.hasScheme || (!uri.scheme.startsWith('http'))) {
        return false;
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> _checkServerReachability(String url) async {
    try {
      final uri = Uri.parse(url);
      final baseUrl =
          '${uri.scheme}://${uri.host}${uri.port != 80 && uri.port != 443 ? ':${uri.port}' : ''}';

      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 5);

      final request = await client
          .getUrl(Uri.parse(baseUrl))
          .timeout(const Duration(seconds: 5));
      final response =
          await request.close().timeout(const Duration(seconds: 5));

      client.close();
      return response.statusCode <
          500; // Accept any response except server errors
    } catch (e) {
      return false;
    }
  }

  void _loadVideo() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isRetrying = false;
    });

    // Validate URL first
    if (!await _validateUrl(url)) {
      setState(() {
        _errorMessage = 'Invalid video URL. Please check the stream source.';
        _isLoading = false;
      });
      return;
    }

    try {
      // Check server reachability (with timeout)
      setState(() {
        _isLoading = true;
      });

      final isReachable = await _checkServerReachability(url).timeout(
        const Duration(seconds: 8),
        onTimeout: () => false,
      );

      if (!isReachable) {
        // Try to load anyway, but with better error handling
      }

      // Set volume BEFORE opening media
      await player.setVolume(_volume);

      // Open media with timeout
      await player
          .open(
        Media(url),
        play:
            false, // Don't auto-play, we'll seek first if resume position exists
      )
          .timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException(
              'Connection timeout: Server took too long to respond');
        },
      );

      // Wait for tracks and duration to be available (with timeout)
      await player.stream.tracks.first.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Timeout waiting for media tracks');
        },
      );

      await player.stream.duration.first.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Timeout waiting for media duration');
        },
      );

      // If we have a resume position, seek to it
      if (resumePosition != null && type != 'live') {
        // Make sure resume position is valid
        final duration = player.state.duration;
        if (duration > Duration.zero && resumePosition! < duration) {
          await player.seek(resumePosition!);
          await Future.delayed(
              const Duration(milliseconds: 300)); // Wait for seek to complete
        } else {
          resumePosition = null;
        }
      }

      // Now start playing
      await player.play();

      // Wait a bit for playback to stabilize
      await Future.delayed(const Duration(milliseconds: 500));

      // Ensure volume is set after playback starts
      await player.setVolume(_volume);

      // Set playback speed
      await player.setRate(_playbackSpeed);

      // Start background audio service for media notifications
      await _backgroundAudio.startPlayback(
        player: player,
        title: title,
        url: url,
        artist:
            type == 'live' ? 'Live TV' : (type == 'movie' ? 'Movie' : 'Series'),
        artUri: icon,
      );

      // Save to recently watched
      await StorageHelper.addToRecentlyWatched({
        'id': url,
        'title': title,
        'type': type,
        'icon': icon,
        'timestamp': DateTime.now().toIso8601String(),
      });

      // Reset retry count on success
      _retryCount = 0;

      setState(() {
        _isLoading = false;
        _isPlaying = true;
        _isRetrying = false;
        // Update position to resume position if available
        if (resumePosition != null) {
          _position = resumePosition!;
        }
      });
    } catch (e) {
      _handlePlaybackError(e);
    }
  }

  void _handlePlaybackError(dynamic error) {
    // Get user-friendly error message
    String errorMsg = ConnectionHelper.getErrorMessage(error);

    // If it's a URL-specific error, include the URL
    if (error.toString().contains('Failed to open') ||
        error.toString().contains(url)) {
      final uri = Uri.tryParse(url);
      if (uri != null) {
        errorMsg = 'Failed to open ${uri.path.split('/').last}\n\n$errorMsg';
      } else {
        errorMsg = 'Failed to open video stream\n\n$errorMsg';
      }
    }

    final isRetryable = ConnectionHelper.isRetryableError(error);

    if (mounted) {
      setState(() {
        _errorMessage = errorMsg;
        _isLoading = false;
        _isRetrying = false;
      });
    }

    // Auto-retry if error is retryable and we haven't exceeded max retries
    if (isRetryable && _retryCount < _maxRetries) {
      _scheduleRetry();
    }
  }

  void _scheduleRetry() {
    _retryCount++;
    final delaySeconds =
        pow(2, _retryCount - 1).toInt(); // Exponential backoff: 1s, 2s, 4s

    if (mounted) {
      setState(() {
        _isRetrying = true;
      });
    }

    _retryTimer?.cancel();
    _retryTimer = Timer(Duration(seconds: delaySeconds), () {
      if (mounted) {
        _loadVideo();
      }
    });
  }

  void _manualRetry() {
    _retryCount = 0; // Reset retry count for manual retry
    _retryTimer?.cancel();
    _loadVideo();
  }

  void _resetControlsTimer() {
    _controlsTimer?.cancel();
    _controlsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() => _showControls = false);
      }
    });
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
      if (_showControls) {
        _resetControlsTimer();
      }
    });
  }

  void _togglePlayPause() async {
    if (_isPlaying) {
      await player.pause();
      await _backgroundAudio.updatePlaybackState(
          isPlaying: false, position: _position);
    } else {
      await player.play();
      await _backgroundAudio.updatePlaybackState(
          isPlaying: true, position: _position);
    }
    _resetControlsTimer();
  }

  void _seekTo(Duration position) {
    player.seek(position);
    _resetControlsTimer();
  }

  void _toggleMute() async {
    setState(() {
      _isMuted = !_isMuted;
    });
    await player.setVolume(_isMuted ? 0.0 : _volume);
    _resetControlsTimer();
  }

  void _setVolume(double volume) async {
    setState(() {
      _volume = volume;
      _isMuted = volume == 0.0;
    });
    await player.setVolume(volume);
    _resetControlsTimer();
  }

  void _setPlaybackSpeed(double speed) {
    setState(() {
      _playbackSpeed = speed;
    });
    player.setRate(speed);
    _resetControlsTimer();
  }

  void _setAudioTrack(AudioTrack track) async {
    await player.setAudioTrack(track);
    setState(() {
      _selectedAudioTrack = track;
    });
    _resetControlsTimer();
  }

  void _setSubtitleTrack(SubtitleTrack track) async {
    await player.setSubtitleTrack(track);
    setState(() {
      _selectedSubtitleTrack = track;
    });
    _resetControlsTimer();
  }

  void _disableSubtitles() async {
    await player.setSubtitleTrack(SubtitleTrack.no());
    setState(() {
      _selectedSubtitleTrack = SubtitleTrack.no();
    });
    _resetControlsTimer();
  }

  void _applySubtitleSettings() {
    // Subtitle settings are applied via SubtitleViewConfiguration in the Video widget
    // Just trigger a rebuild to apply the new settings
    if (mounted) {
      setState(() {
        // This will rebuild the Video widget with new subtitle settings
      });
    }
  }

  Future<void> _showSubtitleSettingsDialog() async {
    final isPhone = MediaQuery.of(context).size.shortestSide < 600;
    int tempColor = _subtitleColor;
    double tempSize = _subtitleSize;
    double tempPosition = _subtitlePosition;
    String tempAlignment = _subtitleAlignment;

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
                    _buildColorOption(
                      color: 0xFFFFFFFF,
                      label: 'White',
                      isSelected: tempColor == 0xFFFFFFFF,
                      onTap: () => setDialogState(() => tempColor = 0xFFFFFFFF),
                      isPhone: isPhone,
                    ),
                    _buildColorOption(
                      color: 0xFFFF0000,
                      label: 'Red',
                      isSelected: tempColor == 0xFFFF0000,
                      onTap: () => setDialogState(() => tempColor = 0xFFFF0000),
                      isPhone: isPhone,
                    ),
                    _buildColorOption(
                      color: 0xFF00FF00,
                      label: 'Green',
                      isSelected: tempColor == 0xFF00FF00,
                      onTap: () => setDialogState(() => tempColor = 0xFF00FF00),
                      isPhone: isPhone,
                    ),
                    _buildColorOption(
                      color: 0xFF0000FF,
                      label: 'Blue',
                      isSelected: tempColor == 0xFF0000FF,
                      onTap: () => setDialogState(() => tempColor = 0xFF0000FF),
                      isPhone: isPhone,
                    ),
                    _buildColorOption(
                      color: 0xFFFFFF00,
                      label: 'Yellow',
                      isSelected: tempColor == 0xFFFFFF00,
                      onTap: () => setDialogState(() => tempColor = 0xFFFFFF00),
                      isPhone: isPhone,
                    ),
                    _buildColorOption(
                      color: 0xFFFF00FF,
                      label: 'Magenta',
                      isSelected: tempColor == 0xFFFF00FF,
                      onTap: () => setDialogState(() => tempColor = 0xFFFF00FF),
                      isPhone: isPhone,
                    ),
                    _buildColorOption(
                      color: 0xFF00FFFF,
                      label: 'Cyan',
                      isSelected: tempColor == 0xFF00FFFF,
                      onTap: () => setDialogState(() => tempColor = 0xFF00FFFF),
                      isPhone: isPhone,
                    ),
                    _buildColorOption(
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
                SizedBox(height: isPhone ? 24 : 32),

                // Subtitle Position
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Position',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isPhone ? 14 : 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${(tempPosition * 100).toInt()}%',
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
                  value: tempPosition,
                  min: 0.0,
                  max: 1.0,
                  divisions: 20,
                  activeColor: AppTheme.primaryGreen,
                  inactiveColor: Colors.white.withValues(alpha: 0.3),
                  onChanged: (value) =>
                      setDialogState(() => tempPosition = value),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Top',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: isPhone ? 11 : 12,
                      ),
                    ),
                    Text(
                      'Bottom',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: isPhone ? 11 : 12,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isPhone ? 24 : 32),

                // Subtitle Alignment
                Text(
                  'Alignment',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isPhone ? 14 : 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: isPhone ? 12 : 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildAlignmentOption(
                      alignment: 'left',
                      label: 'Left',
                      isSelected: tempAlignment == 'left',
                      onTap: () => setDialogState(() => tempAlignment = 'left'),
                      isPhone: isPhone,
                    ),
                    _buildAlignmentOption(
                      alignment: 'center',
                      label: 'Center',
                      isSelected: tempAlignment == 'center',
                      onTap: () =>
                          setDialogState(() => tempAlignment = 'center'),
                      isPhone: isPhone,
                    ),
                    _buildAlignmentOption(
                      alignment: 'right',
                      label: 'Right',
                      isSelected: tempAlignment == 'right',
                      onTap: () =>
                          setDialogState(() => tempAlignment = 'right'),
                      isPhone: isPhone,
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
                  _subtitlePosition = tempPosition;
                  _subtitleAlignment = tempAlignment;
                });
                StorageHelper.setSubtitleColor(tempColor);
                StorageHelper.setSubtitleSize(tempSize);
                StorageHelper.setSubtitlePosition(tempPosition);
                StorageHelper.setSubtitleAlignment(tempAlignment);
                // Trigger rebuild to apply new subtitle settings
                _applySubtitleSettings();
                Navigator.of(context).pop();
                _resetControlsTimer();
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

  Widget _buildColorOption({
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

  Widget _buildAlignmentOption({
    required String alignment,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isPhone,
  }) {
    IconData icon;
    switch (alignment) {
      case 'left':
        icon = FontAwesomeIcons.alignLeft;
        break;
      case 'right':
        icon = FontAwesomeIcons.alignRight;
        break;
      default:
        icon = FontAwesomeIcons.alignCenter;
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: isPhone ? 80 : 90,
        padding: EdgeInsets.symmetric(
          horizontal: isPhone ? 8 : 10,
          vertical: isPhone ? 10 : 12,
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
            Icon(
              icon,
              color: isSelected
                  ? AppTheme.primaryGreen
                  : Colors.white.withValues(alpha: 0.7),
              size: isPhone ? 20 : 24,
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

  void _toggleFullscreen() {
    setState(() {
      _isFullscreen = !_isFullscreen;
    });

    if (_isFullscreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    _resetControlsTimer();
  }

  Future<void> _togglePiP() async {
    try {
      if (_isPipMode) {
        // Exit PiP mode
        final success = await PipHelper.disable();
        if (success && mounted) {
          setState(() {
            _isPipMode = false;
          });
        }
      } else {
        // Enter PiP mode
        final isSupported = await PipHelper.isSupported();
        if (isSupported) {
          final success = await PipHelper.enable();
          if (success && mounted) {
            setState(() {
              _isPipMode = true;
            });
          } else if (mounted) {
            Get.snackbar(
              'PiP Error',
              'Failed to enable Picture-in-Picture mode.',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.red.withValues(alpha: 0.8),
              colorText: Colors.white,
              duration: const Duration(seconds: 2),
            );
          }
        } else {
          // Show error message if PiP is not supported
          if (mounted) {
            Get.snackbar(
              'PiP Not Supported',
              'Picture-in-Picture mode is not supported on this device.',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.red.withValues(alpha: 0.8),
              colorText: Colors.white,
              duration: const Duration(seconds: 2),
            );
          }
        }
      }
      _resetControlsTimer();
    } catch (e) {
      if (mounted) {
        Get.snackbar(
          'PiP Error',
          'Failed to toggle Picture-in-Picture mode: ${e.toString()}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withValues(alpha: 0.8),
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      }
    }
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String _getAudioTrackLabel(AudioTrack track) {
    if (track.title != null && track.title!.isNotEmpty) {
      return track.title!;
    }
    if (track.language != null && track.language!.isNotEmpty) {
      return track.language!;
    }
    return 'Track ${track.id}';
  }

  String _getSubtitleTrackLabel(SubtitleTrack track) {
    if (track.title != null && track.title!.isNotEmpty) {
      return track.title!;
    }
    if (track.language != null && track.language!.isNotEmpty) {
      return track.language!;
    }
    return 'Subtitle ${track.id}';
  }

  void _saveWatchingProgress() {
    // Only save for movies and series, not live TV
    if (type == 'live') return;

    // Don't save if duration is too short (less than 60 seconds)
    if (_duration.inSeconds < 60) return;

    // Don't save if position is less than 10 seconds (minimum threshold)
    if (_position.inSeconds < 10) return;

    // Don't save if position is near the end (within 30 seconds of end)
    if (_position.inSeconds > _duration.inSeconds - 30) return;

    // Calculate progress
    final progress = _duration.inSeconds > 0
        ? _position.inSeconds / _duration.inSeconds
        : 0.0;

    // Save to continue watching
    StorageHelper.addToContinueWatching({
      'id': url,
      'title': title,
      'url': url,
      'icon': icon ?? '',
      'type': type,
      'categoryId': categoryId ?? '',
      'position': _position.inSeconds,
      'duration': _duration.inSeconds,
      'progress': progress,
      'lastWatched': DateTime.now().toIso8601String(),
    });
  }

  void _startNextEpisodeUICountdown() {
    _nextEpisodeUITimer?.cancel();
    // Update countdown every second
    _nextEpisodeUITimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      final timeRemaining = _duration - _position;

      // Hide if episode ended or more than 1 minute remaining
      if (timeRemaining.inSeconds > 60 || timeRemaining.inSeconds <= 0) {
        _hideNextEpisodeUI();
        timer.cancel();
        return;
      }

      // Update UI to refresh countdown
      if (mounted) {
        setState(() {
          // Trigger rebuild to update countdown
        });
      }
    });
  }

  void _hideNextEpisodeUI() {
    if (mounted) {
      setState(() {
        _showNextEpisodeUI = false;
      });
    }
    _nextEpisodeUITimer?.cancel();
  }

  void _skipNextEpisode() {
    _hideNextEpisodeUI();
    // Just go back, don't auto-play
    if (type != 'live' && !StorageHelper.isPremium()) {
      AdMobService().showInterstitialAd().then((_) {
        Get.back();
      });
    } else {
      Get.back();
    }
  }

  Widget _buildNextEpisodeLoadingOverlay(
      {bool isPortrait = false, bool isPhone = false}) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.9),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Loading spinner with purple theme
              Container(
                padding: EdgeInsets.all(isPhone ? 20 : 24),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                child: CircularProgressIndicator(
                  strokeWidth: isPhone ? 3 : 4,
                  valueColor:
                      AlwaysStoppedAnimation<Color>(AppTheme.primaryPurple),
                ),
              ),

              SizedBox(height: isPhone ? 20 : 24),

              // Loading text
              Text(
                'Loading next episode...',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: isPhone ? 16 : 18,
                  fontWeight: FontWeight.w500,
                ),
              ),

              SizedBox(height: isPhone ? 8 : 12),

              // Episode info
              if (_nextEpisode != null && _seriesName != null)
                Text(
                  '$_seriesName - S${_nextEpisode!.season}E${_nextEpisode!.episodeNum}',
                  style: GoogleFonts.poppins(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: isPhone ? 12 : 14,
                  ),
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNextEpisodeUI({bool isPortrait = false, bool isPhone = false}) {
    if (_nextEpisode == null || _seriesName == null)
      return const SizedBox.shrink();

    final timeRemaining = _duration - _position;
    final countdownSeconds = timeRemaining.inSeconds.clamp(0, 60);

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.all(isPhone ? (isPortrait ? 16 : 20) : 24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Colors.black.withValues(alpha: 0.95),
              Colors.black.withValues(alpha: 0.85),
              Colors.transparent,
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Countdown and Skip button row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Countdown text
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isPhone ? 12 : 16,
                      vertical: isPhone ? 6 : 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          FontAwesomeIcons.clock,
                          color: Colors.white,
                          size: isPhone ? 12 : 14,
                        ),
                        SizedBox(width: isPhone ? 6 : 8),
                        Text(
                          'Next episode in ${countdownSeconds}s',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: isPhone ? 11 : 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Skip button
                  TextButton.icon(
                    onPressed: _skipNextEpisode,
                    icon: Icon(
                      FontAwesomeIcons.xmark,
                      size: isPhone ? 14 : 16,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                    label: Text(
                      'Skip',
                      style: GoogleFonts.poppins(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: isPhone ? 12 : 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.symmetric(
                        horizontal: isPhone ? 12 : 16,
                        vertical: isPhone ? 8 : 10,
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: isPhone ? 12 : 16),

              // Next Episode Card
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Episode thumbnail/icon
                  Container(
                    width: isPhone ? (isPortrait ? 100 : 120) : 140,
                    height: isPhone ? (isPortrait ? 60 : 70) : 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(isPhone ? 8 : 10),
                      color: AppTheme.surfaceDark,
                      border: Border.all(
                        color: AppTheme.primaryPurple.withValues(alpha: 0.5),
                        width: 2,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(isPhone ? 6 : 8),
                      child: icon != null && icon!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: icon!,
                              fit: BoxFit.cover,
                              errorWidget: (context, url, error) => Container(
                                color: AppTheme.surfaceDark,
                                child: Icon(
                                  FontAwesomeIcons.play,
                                  color: AppTheme.primaryPurple,
                                  size: isPhone ? 20 : 24,
                                ),
                              ),
                            )
                          : Container(
                              color: AppTheme.surfaceDark,
                              child: Icon(
                                FontAwesomeIcons.play,
                                color: AppTheme.primaryPurple,
                                size: isPhone ? 20 : 24,
                              ),
                            ),
                    ),
                  ),

                  SizedBox(width: isPhone ? 12 : 16),

                  // Episode info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Series name
                        Text(
                          _seriesName!,
                          style: GoogleFonts.poppins(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: isPhone ? 10 : 12,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),

                        SizedBox(height: isPhone ? 4 : 6),

                        // Episode title
                        Text(
                          'S${_nextEpisode!.season}E${_nextEpisode!.episodeNum}',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: isPhone ? (isPortrait ? 14 : 16) : 18,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),

                        if (_nextEpisode!.title.isNotEmpty &&
                            _nextEpisode!.title != 'Episode') ...[
                          SizedBox(height: isPhone ? 2 : 4),
                          Text(
                            _nextEpisode!.title,
                            style: GoogleFonts.poppins(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: isPhone ? 11 : 13,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),

                  SizedBox(width: isPhone ? 8 : 12),

                  // Play button
                  Container(
                    width: isPhone ? (isPortrait ? 44 : 48) : 56,
                    height: isPhone ? (isPortrait ? 44 : 48) : 56,
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryPurple.withValues(alpha: 0.5),
                          blurRadius: 12,
                          spreadRadius: 2,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          _hideNextEpisodeUI();
                          _playNextEpisode();
                        },
                        borderRadius: BorderRadius.circular(30),
                        child: Center(
                          child: Icon(
                            FontAwesomeIcons.play,
                            color: Colors.white,
                            size: isPhone ? 16 : 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controlsTimer?.cancel();
    _positionTimer?.cancel();
    _saveProgressTimer?.cancel();
    _retryTimer?.cancel();
    _nextEpisodeUITimer?.cancel();
    // Save progress one last time before disposing
    if (type != 'live') {
      _saveWatchingProgress();
    }
    // Exit PiP mode if active
    if (_isPipMode) {
      PipHelper.disable().catchError((e) {
        return false;
      });
    }
    // Stop background audio service (async, but we can't await in dispose)
    _backgroundAudio.stop();

    player.dispose();
    _adaptiveBitrate.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    // Restore all orientations - let the next screen decide its orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPortrait = _isPortrait(context);
    final isPhone = _isPhone(context);

    // Sync orientation state with current orientation
    final currentIsLandscape = !isPortrait;
    if (_isLandscape != currentIsLandscape) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _isLandscape = currentIsLandscape;
          });
        }
      });
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => _toggleControls(),
        onDoubleTapDown: _handleDoubleTap,
        onLongPress: _handleLongPress,
        onVerticalDragUpdate: _handleVerticalDrag,
        onScaleStart: _handleScaleStart,
        onScaleUpdate: _handleScaleUpdate,
        onScaleEnd: _handleScaleEnd,
        child: Stack(
          children: [
            // Video Player
            Center(
              child: _isLoading || _errorMessage != null
                  ? _buildLoadingOrError(
                      isPortrait: isPortrait, isPhone: isPhone)
                  : Video(
                      controller: controller,
                      controls: NoVideoControls,
                      subtitleViewConfiguration: SubtitleViewConfiguration(
                        style: TextStyle(
                          fontSize: _subtitleSize,
                          color: Color(_subtitleColor),
                          fontWeight: FontWeight.w500,
                          shadows: [
                            Shadow(
                              offset: Offset(1, 1),
                              blurRadius: 3,
                              color: Colors.black.withValues(alpha: 0.8),
                            ),
                            Shadow(
                              offset: Offset(-1, -1),
                              blurRadius: 3,
                              color: Colors.black.withValues(alpha: 0.8),
                            ),
                            Shadow(
                              offset: Offset(1, -1),
                              blurRadius: 3,
                              color: Colors.black.withValues(alpha: 0.8),
                            ),
                            Shadow(
                              offset: Offset(-1, 1),
                              blurRadius: 3,
                              color: Colors.black.withValues(alpha: 0.8),
                            ),
                          ],
                        ),
                        textAlign: _subtitleAlignment == 'left'
                            ? TextAlign.left
                            : _subtitleAlignment == 'right'
                                ? TextAlign.right
                                : TextAlign.center,
                        padding: EdgeInsets.only(
                          left: 16,
                          right: 16,
                          bottom: MediaQuery.of(context).size.height *
                              (1.0 - _subtitlePosition),
                        ),
                      ),
                    ),
            ),

            // Gradient Overlays
            if (_showControls) ...[
              // Top gradient
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height:
                    isPortrait ? (isPhone ? 120 : 150) : (isPhone ? 150 : 200),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.7),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom gradient
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height:
                    isPortrait ? (isPhone ? 180 : 220) : (isPhone ? 200 : 250),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.8),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ],

            // Controls Overlay
            if (_showControls)
              _buildControlsOverlay(isPortrait: isPortrait, isPhone: isPhone),

            // Next Episode UI (Netflix-style)
            if (_showNextEpisodeUI && type == 'series' && _nextEpisode != null)
              _buildNextEpisodeUI(isPortrait: isPortrait, isPhone: isPhone),

            // Loading Indicator for Next Episode
            if (_isLoadingNextEpisode)
              _buildNextEpisodeLoadingOverlay(
                  isPortrait: isPortrait, isPhone: isPhone),

            // Loading Indicator
            if (_isBuffering && !_isLoading)
              Center(
                child: Container(
                  padding: EdgeInsets.all(isPhone ? 15 : 20),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    shape: BoxShape.circle,
                  ),
                  child: CircularProgressIndicator(
                    color: AppTheme.primaryGreen,
                    strokeWidth: isPhone ? 2.5 : 3,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingOrError({bool isPortrait = false, bool isPhone = false}) {
    if (_errorMessage != null) {
      final isRetryable = ConnectionHelper.isRetryableError(_errorMessage!);
      final showRetryInfo = _retryCount > 0 && _retryCount < _maxRetries;

      return Padding(
        padding: EdgeInsets.all(isPhone ? 20 : 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              FontAwesomeIcons.circleExclamation,
              color: AppTheme.primaryPurple.withValues(alpha: 0.8),
              size: isPhone ? (isPortrait ? 48 : 56) : 64,
            ),
            SizedBox(height: isPhone ? 12 : 20),
            Text(
              'Playback Error',
              style: TextStyle(
                color: Colors.white,
                fontSize: isPhone ? (isPortrait ? 18 : 20) : 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: isPhone ? 8 : 10),
            Container(
              padding: EdgeInsets.all(isPhone ? 12 : 16),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: isPhone ? (isPortrait ? 11 : 13) : 15,
                ),
              ),
            ),
            if (showRetryInfo) ...[
              SizedBox(height: isPhone ? 12 : 16),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isPhone ? 12 : 16,
                  vertical: isPhone ? 8 : 10,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.secondaryOrange.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.secondaryOrange.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: isPhone ? 14 : 16,
                      height: isPhone ? 14 : 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppTheme.secondaryOrange,
                        ),
                      ),
                    ),
                    SizedBox(width: isPhone ? 8 : 10),
                    Text(
                      'Retrying in ${pow(2, _retryCount).toInt()}s...',
                      style: TextStyle(
                        color: AppTheme.secondaryOrange,
                        fontSize: isPhone ? 11 : 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(height: isPhone ? 20 : 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _isRetrying ? null : _manualRetry,
                  icon: Icon(
                    FontAwesomeIcons.arrowsRotate,
                    size: isPhone ? 14 : 16,
                  ),
                  label: Text(
                    'Retry',
                    style: TextStyle(fontSize: isPhone ? 14 : 16),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryPurple,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: isPhone ? 20 : 24,
                      vertical: isPhone ? 12 : 16,
                    ),
                    disabledBackgroundColor: Colors.grey,
                  ),
                ),
                if (isRetryable && _retryCount >= _maxRetries) ...[
                  SizedBox(width: isPhone ? 12 : 16),
                  OutlinedButton.icon(
                    onPressed: () => Get.back(),
                    icon: Icon(
                      FontAwesomeIcons.arrowLeft,
                      size: isPhone ? 14 : 16,
                    ),
                    label: Text(
                      'Go Back',
                      style: TextStyle(fontSize: isPhone ? 14 : 16),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.5)),
                      padding: EdgeInsets.symmetric(
                        horizontal: isPhone ? 20 : 24,
                        vertical: isPhone ? 12 : 16,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (!isRetryable) ...[
              SizedBox(height: isPhone ? 12 : 16),
              Text(
                'This error may require checking your network connection or stream source.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: isPhone ? 10 : 12,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircularProgressIndicator(
          color: AppTheme.primaryGreen,
          strokeWidth: isPhone ? 2.5 : 3,
        ),
        SizedBox(height: isPhone ? 12 : 20),
        Text(
          'Loading...',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: isPhone ? (isPortrait ? 14 : 15) : 16,
          ),
        ),
      ],
    );
  }

  Widget _buildControlsOverlay(
      {bool isPortrait = false, bool isPhone = false}) {
    return SafeArea(
      child: Column(
        children: [
          // Top Bar
          _buildTopBar(isPortrait: isPortrait, isPhone: isPhone),

          const Spacer(),

          // Center Play Button
          _buildCenterPlayButton(isPortrait: isPortrait, isPhone: isPhone),

          const Spacer(),

          // Bottom Controls
          _buildBottomControls(isPortrait: isPortrait, isPhone: isPhone),
        ],
      ),
    );
  }

  Widget _buildTopBar({bool isPortrait = false, bool isPhone = false}) {
    // Always show all controls - don't hide in portrait mode
    final showAllControls = true;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isPhone ? (isPortrait ? 12 : 16) : 20,
        vertical: isPhone ? (isPortrait ? 10 : 12) : 16,
      ),
      child: Row(
        children: [
          // Back Button
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(
                FontAwesomeIcons.xmark,
                color: Colors.white,
                size: isPhone ? (isPortrait ? 16 : 18) : 20,
              ),
              onPressed: () => Get.back(),
              padding: EdgeInsets.all(isPhone ? 8 : 12),
              constraints: BoxConstraints(
                minWidth: isPhone ? 36 : 48,
                minHeight: isPhone ? 36 : 48,
              ),
            ),
          ),

          SizedBox(width: isPhone ? 10 : 16),

          // Rotate Button
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: Icon(
                FontAwesomeIcons.arrowsRotate,
                color: Colors.white,
                size: isPhone ? (isPortrait ? 16 : 18) : 20,
              ),
              onPressed: _toggleOrientation,
              padding: EdgeInsets.all(isPhone ? 8 : 12),
              constraints: BoxConstraints(
                minWidth: isPhone ? 36 : 48,
                minHeight: isPhone ? 36 : 48,
              ),
            ),
          ),

          SizedBox(width: isPhone ? 10 : 16),

          // Title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isPhone ? (isPortrait ? 14 : 16) : 18,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: isPortrait && isPhone ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (_duration > Duration.zero && type != 'live')
                  Text(
                    _formatDuration(_position) +
                        ' / ' +
                        _formatDuration(_duration),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: isPhone ? (isPortrait ? 11 : 12) : 14,
                    ),
                  )
                else if (type == 'live')
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isPhone ? 6 : 8,
                      vertical: isPhone ? 1 : 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(isPhone ? 3 : 4),
                    ),
                    child: Text(
                      'LIVE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isPhone ? 10 : 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Audio Track Button (not for live, hide in portrait on phones)
          if (type != 'live' && _audioTracks.length > 1 && showAllControls) ...[
            _buildAudioTrackButton(isPhone: isPhone),
            SizedBox(width: isPhone ? 8 : 12),
          ],

          // Subtitle Button (not for live, hide in portrait on phones)
          if (type != 'live' &&
              _subtitleTracks.isNotEmpty &&
              showAllControls) ...[
            _buildSubtitleButton(isPhone: isPhone),
            SizedBox(width: isPhone ? 8 : 12),
          ],

          // Speed Control (not for live, hide in portrait on phones)
          if (type != 'live' && showAllControls) ...[
            _buildSpeedButton(isPhone: isPhone),
            SizedBox(width: isPhone ? 8 : 12),
          ],

          // Settings/More Options (always show)
          _buildMoreOptionsButton(isPhone: isPhone),
        ],
      ),
    );
  }

  Widget _buildCenterPlayButton(
      {bool isPortrait = false, bool isPhone = false}) {
    final iconSize = isPhone ? (isPortrait ? 20.0 : 24.0) : 32.0;
    final padding = isPhone ? (isPortrait ? 12.0 : 16.0) : 20.0;
    final borderWidth = isPhone ? 1.5 : 2.0;

    return GestureDetector(
      onTap: _togglePlayPause,
      child: Container(
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.3),
            width: borderWidth,
          ),
        ),
        child: Icon(
          _isPlaying ? FontAwesomeIcons.pause : FontAwesomeIcons.play,
          color: Colors.white,
          size: iconSize,
        ),
      ),
    );
  }

  Widget _buildBottomControls({bool isPortrait = false, bool isPhone = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isPhone ? (isPortrait ? 12 : 16) : 20,
        vertical: isPhone ? (isPortrait ? 10 : 12) : 16,
      ),
      child: Column(
        children: [
          // Progress Bar (only for non-live)
          if (type != 'live') _buildProgressBar(isPhone: isPhone),

          if (type != 'live') SizedBox(height: isPhone ? 12 : 16),

          // Controls Row
          Row(
            children: [
              // Play/Pause
              _buildControlButton(
                icon:
                    _isPlaying ? FontAwesomeIcons.pause : FontAwesomeIcons.play,
                onTap: _togglePlayPause,
                isPhone: isPhone,
              ),

              SizedBox(width: isPhone ? 8 : 12),

              // Rewind 10s (only for non-live)
              if (type != 'live')
                _buildControlButton(
                  icon: FontAwesomeIcons.rotateLeft,
                  onTap: () {
                    final newPosition = _position - const Duration(seconds: 10);
                    _seekTo(newPosition > Duration.zero
                        ? newPosition
                        : Duration.zero);
                  },
                  isPhone: isPhone,
                ),

              if (type != 'live') SizedBox(width: isPhone ? 8 : 12),

              // Forward 10s (only for non-live)
              if (type != 'live')
                _buildControlButton(
                  icon: FontAwesomeIcons.rotateRight,
                  onTap: () {
                    final newPosition = _position + const Duration(seconds: 10);
                    _seekTo(newPosition < _duration ? newPosition : _duration);
                  },
                  isPhone: isPhone,
                ),

              SizedBox(width: isPhone ? 8 : 12),

              // Volume Control
              _buildVolumeControl(isPhone: isPhone),

              const Spacer(),

              // Next Episode button (only for series with next episode available)
              if (type == 'series' && _nextEpisode != null)
                _isLoadingNextEpisode
                    ? Container(
                        padding: EdgeInsets.all(isPhone ? 10 : 12),
                        child: SizedBox(
                          width: isPhone ? 16 : 20,
                          height: isPhone ? 16 : 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                      )
                    : _buildControlButton(
                        icon: FontAwesomeIcons.forward,
                        onTap: _playNextEpisode,
                        isPhone: isPhone,
                      ),

              if (type == 'series' && _nextEpisode != null)
                SizedBox(width: isPhone ? 8 : 12),

              // Picture-in-Picture button
              _buildControlButton(
                icon: FontAwesomeIcons.windowRestore,
                onTap: _togglePiP,
                isPhone: isPhone,
              ),

              SizedBox(width: isPhone ? 8 : 12),

              // Fullscreen (hide in portrait on phones to save space)
              if (!isPortrait || !isPhone)
                _buildControlButton(
                  icon: _isFullscreen
                      ? FontAwesomeIcons.compress
                      : FontAwesomeIcons.expand,
                  onTap: _toggleFullscreen,
                  isPhone: isPhone,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar({bool isPhone = false}) {
    final progress = _duration > Duration.zero
        ? _position.inMilliseconds / _duration.inMilliseconds
        : 0.0;

    return Column(
      children: [
        SliderTheme(
          data: SliderThemeData(
            trackHeight: isPhone ? 3 : 4,
            thumbShape: RoundSliderThumbShape(
              enabledThumbRadius: isPhone ? 6 : 8,
            ),
            overlayShape: RoundSliderOverlayShape(
              overlayRadius: isPhone ? 12 : 16,
            ),
            activeTrackColor: AppTheme.primaryGreen,
            inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
            thumbColor: AppTheme.primaryGreen,
            overlayColor: AppTheme.primaryGreen.withValues(alpha: 0.2),
          ),
          child: Slider(
            value: progress.clamp(0.0, 1.0),
            onChanged: (value) {
              final newPosition = Duration(
                milliseconds: (value * _duration.inMilliseconds).round(),
              );
              _seekTo(newPosition);
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _formatDuration(_position),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: isPhone ? 10 : 12,
              ),
            ),
            Text(
              _formatDuration(_duration),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: isPhone ? 10 : 12,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback onTap,
    bool isPhone = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(isPhone ? 10 : 12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: isPhone ? 16 : 20,
        ),
      ),
    );
  }

  Widget _buildVolumeControl({bool isPhone = false}) {
    final volumeSliderWidth = isPhone ? 80 : 100;

    return Row(
      children: [
        _buildControlButton(
          icon: _isMuted
              ? FontAwesomeIcons.volumeXmark
              : FontAwesomeIcons.volumeHigh,
          onTap: _toggleMute,
          isPhone: isPhone,
        ),
        SizedBox(width: isPhone ? 6 : 8),
        SizedBox(
          width: volumeSliderWidth.toDouble(),
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: isPhone ? 2.5 : 3,
              thumbShape: RoundSliderThumbShape(
                enabledThumbRadius: isPhone ? 5 : 6,
              ),
              activeTrackColor: AppTheme.primaryGreen,
              inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
              thumbColor: AppTheme.primaryGreen,
            ),
            child: Slider(
              value: _volume / 100.0,
              onChanged: (value) => _setVolume(value * 100.0),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAudioTrackButton({bool isPhone = false}) {
    return PopupMenuButton<AudioTrack>(
      icon: Container(
        padding: EdgeInsets.all(isPhone ? 8 : 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          shape: BoxShape.circle,
        ),
        child: Icon(
          FontAwesomeIcons.music,
          color: Colors.white,
          size: isPhone ? 14 : 16,
        ),
      ),
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      itemBuilder: (context) => _audioTracks.map((track) {
        final isSelected = _selectedAudioTrack?.id == track.id;
        return PopupMenuItem<AudioTrack>(
          value: track,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _getAudioTrackLabel(track),
                  style: TextStyle(
                    color: isSelected ? AppTheme.primaryGreen : Colors.white,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
              if (isSelected)
                const Icon(
                  FontAwesomeIcons.check,
                  color: AppTheme.primaryGreen,
                  size: 16,
                ),
            ],
          ),
        );
      }).toList(),
      onSelected: _setAudioTrack,
    );
  }

  Widget _buildSubtitleButton({bool isPhone = false}) {
    return PopupMenuButton<String>(
      icon: Container(
        padding: EdgeInsets.all(isPhone ? 8 : 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          shape: BoxShape.circle,
        ),
        child: Icon(
          FontAwesomeIcons.closedCaptioning,
          color: _selectedSubtitleTrack?.id == 'no' ||
                  _selectedSubtitleTrack == null
              ? Colors.white.withValues(alpha: 0.6)
              : AppTheme.primaryGreen,
          size: isPhone ? 14 : 16,
        ),
      ),
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      itemBuilder: (context) {
        final items = <PopupMenuEntry<String>>[];

        // Add "Off" option
        items.add(
          PopupMenuItem<String>(
            value: 'off',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Off',
                  style: TextStyle(color: Colors.white),
                ),
                if (_selectedSubtitleTrack?.id == 'no' ||
                    _selectedSubtitleTrack == null)
                  const Icon(
                    FontAwesomeIcons.check,
                    color: AppTheme.primaryGreen,
                    size: 16,
                  ),
              ],
            ),
          ),
        );

        // Add subtitle tracks
        items.addAll(_subtitleTracks.map((track) {
          final isSelected = _selectedSubtitleTrack?.id == track.id;
          return PopupMenuItem<String>(
            value: track.id,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    _getSubtitleTrackLabel(track),
                    style: TextStyle(
                      color: isSelected ? AppTheme.primaryGreen : Colors.white,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
                if (isSelected)
                  const Icon(
                    FontAwesomeIcons.check,
                    color: AppTheme.primaryGreen,
                    size: 16,
                  ),
              ],
            ),
          );
        }));

        // Add divider
        items.add(const PopupMenuDivider());

        // Add Settings option
        items.add(
          PopupMenuItem<String>(
            value: 'settings',
            child: Row(
              children: [
                Icon(
                  FontAwesomeIcons.gear,
                  color: Colors.white,
                  size: 14,
                ),
                SizedBox(width: 12),
                const Text(
                  'Subtitle Settings',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        );

        return items;
      },
      onSelected: (value) {
        if (value == 'off') {
          _disableSubtitles();
        } else if (value == 'settings') {
          _showSubtitleSettingsDialog();
        } else {
          final track = _subtitleTracks.firstWhere((t) => t.id == value);
          _setSubtitleTrack(track);
        }
      },
    );
  }

  Widget _buildSpeedButton({bool isPhone = false}) {
    return PopupMenuButton<double>(
      icon: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isPhone ? 10 : 12,
          vertical: isPhone ? 6 : 8,
        ),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(isPhone ? 6 : 8),
        ),
        child: Text(
          '${_playbackSpeed}x',
          style: TextStyle(
            color: Colors.white,
            fontSize: isPhone ? 12 : 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      itemBuilder: (context) =>
          [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0].map((speed) {
        return PopupMenuItem<double>(
          value: speed,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${speed}x',
                style: TextStyle(
                  color: _playbackSpeed == speed
                      ? AppTheme.primaryGreen
                      : Colors.white,
                  fontWeight: _playbackSpeed == speed
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
              if (_playbackSpeed == speed)
                const Icon(
                  FontAwesomeIcons.check,
                  color: AppTheme.primaryGreen,
                  size: 16,
                ),
            ],
          ),
        );
      }).toList(),
      onSelected: _setPlaybackSpeed,
    );
  }

  Widget _buildMoreOptionsButton({bool isPhone = false}) {
    return PopupMenuButton<String>(
      icon: Container(
        padding: EdgeInsets.all(isPhone ? 8 : 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          shape: BoxShape.circle,
        ),
        child: Icon(
          FontAwesomeIcons.ellipsis,
          color: Colors.white,
          size: isPhone ? 16 : 18,
        ),
      ),
      color: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'info',
          child: Row(
            children: [
              Icon(FontAwesomeIcons.circleInfo, color: Colors.white, size: 16),
              SizedBox(width: 12),
              Text('Video Info', style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      ],
      onSelected: (value) {
        if (value == 'info') {
          _showVideoInfo();
        }
      },
    );
  }

  void _showVideoInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Video Information',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoRow('Title', title),
            const SizedBox(height: 12),
            _buildInfoRow('Type', type.toUpperCase()),
            if (type != 'live') ...[
              const SizedBox(height: 12),
              _buildInfoRow('Duration', _formatDuration(_duration)),
              const SizedBox(height: 12),
              _buildInfoRow('Speed', '${_playbackSpeed}x'),
            ],
            const SizedBox(height: 12),
            _buildInfoRow('Volume', '${_volume.toInt()}%'),
            if (_audioTracks.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildInfoRow('Audio Tracks', '${_audioTracks.length}'),
            ],
            if (_subtitleTracks.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildInfoRow('Subtitles', '${_subtitleTracks.length}'),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Close',
              style: TextStyle(color: AppTheme.primaryGreen),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadSeriesInfo() async {
    if (_seriesId == null) return;

    try {
      final info = await _apiService.getSeriesInfo(_seriesId!);
      if (info != null && mounted) {
        setState(() {
          _seriesInfo = info;
        });
        _findNextEpisode();
      }
    } catch (e) {}
  }

  void _findNextEpisode() {
    if (_seriesInfo == null ||
        _currentSeason == null ||
        _currentEpisodeNum == null) {
      if (mounted) {
        setState(() {
          _nextEpisode = null;
        });
      }
      return;
    }

    try {
      final currentEpisodeNum = int.parse(_currentEpisodeNum!);
      final currentSeasonStr = _currentSeason!;

      // Get episodes for current season
      final seasonEpisodes = _seriesInfo!.episodes[currentSeasonStr] ?? [];

      // Find next episode in current season
      Episode? next;
      for (var episode in seasonEpisodes) {
        final epNum = int.tryParse(episode.episodeNum);
        if (epNum != null && epNum > currentEpisodeNum) {
          next = episode;
          break;
        }
      }

      // If no next episode in current season, check next season
      if (next == null) {
        final seasons = _seriesInfo!.seasons;
        final currentSeasonStr = _currentSeason!;
        final currentSeasonIndex =
            seasons.indexWhere((s) => s.seasonNumber == currentSeasonStr);

        if (currentSeasonIndex >= 0 &&
            currentSeasonIndex < seasons.length - 1) {
          final nextSeason = seasons[currentSeasonIndex + 1];
          final nextSeasonEpisodes =
              _seriesInfo!.episodes[nextSeason.seasonNumber] ?? [];
          if (nextSeasonEpisodes.isNotEmpty) {
            next = nextSeasonEpisodes.first;
          }
        }
      }

      if (mounted) {
        setState(() {
          _nextEpisode = next;
        });
      }
    } catch (e) {
      _nextEpisode = null;
    }
  }

  Future<void> _playNextEpisode() async {
    if (_nextEpisode == null || _seriesId == null || _seriesName == null)
      return;

    if (!mounted) return;

    // Hide next episode UI
    _hideNextEpisodeUI();

    // Show loading state
    setState(() {
      _isLoadingNextEpisode = true;
      _isLoading = true;
    });

    // Update current episode tracking
    await StorageHelper.setCurrentEpisode(
      seriesId: _seriesId!,
      season: _nextEpisode!.season,
      episodeNum: _nextEpisode!.episodeNum,
      episodeId: _nextEpisode!.id,
    );

    // Build next episode URL
    final nextEpisodeUrl = _apiService.buildSeriesStreamUrl(
      _nextEpisode!.id,
      extension: _nextEpisode!.containerExtension,
    );

    // Prepare new episode title
    final nextEpisodeTitle =
        '$_seriesName - S${_nextEpisode!.season}E${_nextEpisode!.episodeNum}';

    // Background audio will continue playing during transition
    // It will be updated when the new episode starts playing

    // Update state for next episode
    setState(() {
      title = nextEpisodeTitle;
      url = nextEpisodeUrl;
      _currentSeason = _nextEpisode!.season;
      _currentEpisodeNum = _nextEpisode!.episodeNum;
      _streamId = _nextEpisode!.id;
      _position = Duration.zero;
      _duration = Duration.zero;
    });

    // Find next episode after this one
    _findNextEpisode();

    // Load and play next episode
    try {
      // Set volume before opening
      await player.setVolume(_volume);

      // Open media without auto-playing
      await player.open(
        Media(nextEpisodeUrl),
        play: false,
      );

      // Wait for tracks and duration
      await player.stream.tracks.first.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Timeout waiting for media tracks');
        },
      );

      await player.stream.duration.first.timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw TimeoutException('Timeout waiting for media duration');
        },
      );

      // Start playing
      await player.play();

      // Wait a bit for playback to stabilize
      await Future.delayed(const Duration(milliseconds: 500));

      // Ensure volume and speed are set
      await player.setVolume(_volume);
      await player.setRate(_playbackSpeed);

      // Update background audio service with new episode info
      await _backgroundAudio.startPlayback(
        player: player,
        title: nextEpisodeTitle,
        url: nextEpisodeUrl,
        artist: 'Series',
        artUri: icon,
      );

      // Save to recently watched
      await StorageHelper.addToRecentlyWatched({
        'id': nextEpisodeUrl,
        'title': nextEpisodeTitle,
        'type': type,
        'icon': icon,
        'timestamp': DateTime.now().toIso8601String(),
      });

      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingNextEpisode = false;
          _isPlaying = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingNextEpisode = false;
          _isLoading = false;
        });

        _handlePlaybackError(e);
      }
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 14,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  // Gesture Handlers
  Future<void> _initBrightnessAndVolume() async {
    try {
      final brightness = await ScreenBrightness().current;
      _initialBrightness = brightness ?? 0.5;
      final volume = await _volumeController.getVolume();
      _initialVolume = volume ?? 0.5;
    } catch (e) {}
  }

  void _handleDoubleTap(TapDownDetails details) {
    if (type == 'live') return; // Skip not available for live TV

    final screenWidth = MediaQuery.of(context).size.width;
    final tapX = details.globalPosition.dx;

    // Left side: rewind 10s, Right side: forward 10s
    if (tapX < screenWidth / 2) {
      // Left side - rewind
      final newPosition = _position - const Duration(seconds: 10);
      _seekTo(newPosition > Duration.zero ? newPosition : Duration.zero);
      _showGestureFeedback('', Colors.blue, seekSeconds: -10);
    } else {
      // Right side - forward
      final newPosition = _position + const Duration(seconds: 10);
      _seekTo(newPosition < _duration ? newPosition : _duration);
      _showGestureFeedback('', Colors.blue, seekSeconds: 10);
    }
  }

  void _handleLongPress() {
    // Show speed control menu
    _showSpeedControlDialog();
  }

  void _handleVerticalDrag(DragUpdateDetails details) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;
    final dragX = details.globalPosition.dx;
    final deltaY = details.delta.dy;

    // Left side: brightness, Right side: volume
    if (dragX < screenWidth / 2) {
      // Left side - brightness control
      _adjustBrightness(-deltaY / screenHeight);
    } else {
      // Right side - volume control
      _adjustVolume(-deltaY / screenHeight);
    }
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _baseScale = _scale;
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    // Pinch to zoom (aspect ratio adjustment)
    _scale = (_baseScale * details.scale).clamp(0.5, 2.0);
    // Note: media_kit doesn't directly support zoom, but we can show visual feedback
    _showGestureFeedback('Zoom: ${(_scale * 100).toInt()}%', Colors.orange);
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    // Reset scale after pinch ends
    _scale = 1.0;
    _baseScale = 1.0;
  }

  Future<void> _adjustBrightness(double delta) async {
    try {
      final current = await ScreenBrightness().current;
      final currentBrightness = current ?? _initialBrightness;
      final newBrightness = (currentBrightness + delta).clamp(0.0, 1.0);
      await ScreenBrightness().setScreenBrightness(newBrightness);
      _showGestureFeedback(
        'Brightness: ${(newBrightness * 100).toInt()}%',
        Colors.yellow,
        icon: FontAwesomeIcons.sun,
      );
    } catch (e) {}
  }

  Future<void> _adjustVolume(double delta) async {
    try {
      final current = await _volumeController.getVolume();
      final currentVolume = current ?? _initialVolume;
      final newVolume = (currentVolume + delta).clamp(0.0, 1.0);
      _volumeController.setVolume(newVolume);
      setState(() {
        _volume = newVolume * 100;
        _isMuted = newVolume == 0.0;
      });
      await player.setVolume(newVolume * 100);
      _showGestureFeedback(
        'Volume: ${(newVolume * 100).toInt()}%',
        Colors.green,
        icon: _isMuted
            ? FontAwesomeIcons.volumeXmark
            : FontAwesomeIcons.volumeHigh,
      );
    } catch (e) {}
  }

  void _showGestureFeedback(String message, Color color,
      {IconData? icon, int? seekSeconds}) {
    final overlay = Overlay.of(context);
    final isPhone = _isPhone(context);

    // If it's a seek feedback, show circular arrow with number
    if (seekSeconds != null) {
      final isForward = seekSeconds > 0;
      final overlayEntry = OverlayEntry(
        builder: (context) => Positioned(
          top: MediaQuery.of(context).size.height * 0.4,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              width: isPhone ? 70 : 85,
              height: isPhone ? 70 : 85,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.transparent,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Circular arrow icon (refresh/reload style) - smaller size
                  Icon(
                    isForward
                        ? FontAwesomeIcons.arrowRotateRight
                        : FontAwesomeIcons.arrowRotateLeft,
                    color: Colors.white,
                    size: isPhone ? 60 : 75,
                  ),
                  // Number text in center - white color
                  Text(
                    '${seekSeconds.abs()}',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isPhone ? 20 : 24,
                      fontWeight: FontWeight.bold,
                      height: 1.0,
                      shadows: [
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.9),
                          blurRadius: 6,
                          offset: const Offset(0, 1),
                        ),
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.6),
                          blurRadius: 12,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      overlay.insert(overlayEntry);

      Future.delayed(const Duration(milliseconds: 1500), () {
        overlayEntry.remove();
      });
    } else {
      // For other feedback (brightness, volume, zoom), use the original design
      final overlayEntry = OverlayEntry(
        builder: (context) => Positioned(
          top: MediaQuery.of(context).size.height * 0.4,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isPhone ? 20 : 24,
                vertical: isPhone ? 12 : 16,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color, width: 2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: color, size: isPhone ? 20 : 24),
                    SizedBox(width: isPhone ? 10 : 12),
                  ],
                  Text(
                    message,
                    style: TextStyle(
                      color: color,
                      fontSize: isPhone ? 16 : 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      overlay.insert(overlayEntry);

      Future.delayed(const Duration(milliseconds: 1500), () {
        overlayEntry.remove();
      });
    }
  }

  void _showSpeedControlDialog() {
    final isPhone = _isPhone(context);
    final speeds = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(isPhone ? 16 : 20),
        ),
        title: Row(
          children: [
            Icon(FontAwesomeIcons.gaugeHigh, color: AppTheme.primaryGreen),
            SizedBox(width: 12),
            Text('Playback Speed', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: speeds.map((speed) {
            final isSelected = _playbackSpeed == speed;
            return InkWell(
              onTap: () {
                _setPlaybackSpeed(speed);
                Navigator.of(context).pop();
                _showGestureFeedback('Speed: ${speed}x', AppTheme.primaryGreen);
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.primaryGreen
                      : Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected
                        ? AppTheme.primaryGreen
                        : Colors.white.withValues(alpha: 0.3),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Text(
                  '${speed}x',
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.white70,
                    fontSize: isPhone ? 14 : 16,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Close',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7))),
          ),
        ],
      ),
    );
  }
}
