import 'package:audio_service/audio_service.dart';
import 'package:media_kit/media_kit.dart';
import 'package:rxdart/rxdart.dart';
import 'dart:async';

/// Background Audio Service for media notifications and lock screen controls
/// Integrates with media_kit player for background playback
class BackgroundAudioService {
  static final BackgroundAudioService _instance = BackgroundAudioService._internal();
  factory BackgroundAudioService() => _instance;
  BackgroundAudioService._internal();

  AudioHandler? _audioHandler;
  Player? _player;
  bool _isInitialized = false;
  
  StreamSubscription<bool>? _playingSubscription;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration>? _durationSubscription;

  /// Initialize the background audio service
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      _audioHandler = await AudioService.init(
        builder: () => _MediaKitAudioHandler(),
        config: AudioServiceConfig(
          androidNotificationChannelId: 'com.evoflix.audio',
          androidNotificationChannelName: 'evoFlix Audio',
          androidNotificationChannelDescription: 'Audio playback controls',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: false,
          androidShowNotificationBadge: true,
        ),
      );
      _isInitialized = true;
    } catch (e) {
    }
  }

  /// Start background playback with media info
  Future<void> startPlayback({
    required Player player,
    required String title,
    required String url,
    String? artist,
    String? artUri,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }
    
    _player = player;
    
    if (_audioHandler != null && _audioHandler is _MediaKitAudioHandler) {
      final handler = _audioHandler as _MediaKitAudioHandler;
      
      // Update media item
      handler.updateMedia(
        MediaItem(
          id: url,
          title: title,
          artist: artist ?? 'Live TV',
          artUri: artUri != null && artUri.isNotEmpty ? Uri.parse(artUri) : null,
          duration: null, // Live streams don't have duration
          playable: true,
        ),
      );
      
      // Listen to player state changes
      _playingSubscription?.cancel();
      _playingSubscription = player.stream.playing.listen((playing) {
        if (playing) {
          handler.play();
        } else {
          handler.pause();
        }
      });
      
      // Listen to position changes
      _positionSubscription?.cancel();
      _positionSubscription = player.stream.position.listen((position) {
        handler.updatePosition(position);
      });
      
      // Listen to duration changes
      _durationSubscription?.cancel();
      _durationSubscription = player.stream.duration.listen((duration) {
        if (duration > Duration.zero) {
          handler.updateMedia(
            MediaItem(
              id: url,
              title: title,
              artist: artist ?? 'Live TV',
              artUri: artUri != null && artUri.isNotEmpty ? Uri.parse(artUri) : null,
              duration: duration,
              playable: true,
            ),
          );
        }
      });
      
      // Start playback
      await handler.play();
    }
  }

  /// Update playback state
  Future<void> updatePlaybackState({
    required bool isPlaying,
    Duration? position,
  }) async {
    if (_audioHandler != null && _audioHandler is _MediaKitAudioHandler) {
      final handler = _audioHandler as _MediaKitAudioHandler;
      if (isPlaying) {
        await handler.play();
      } else {
        await handler.pause();
      }
      if (position != null) {
        handler.updatePosition(position);
      }
    }
  }

  /// Stop background playback
  Future<void> stop() async {
    _playingSubscription?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    
    if (_audioHandler != null) {
      await _audioHandler!.stop();
    }
  }

  /// Dispose resources
  Future<void> dispose() async {
    await stop();
    if (_audioHandler != null) {
      await _audioHandler!.stop();
      _audioHandler = null;
    }
    _isInitialized = false;
  }
}

/// Audio Handler implementation for media_kit integration
class _MediaKitAudioHandler extends BaseAudioHandler {
  final _playbackState = BehaviorSubject<PlaybackState>.seeded(
    PlaybackState(
      controls: [],
      systemActions: const {MediaAction.seek},
      androidCompactActionIndices: const [0, 1, 2],
      processingState: AudioProcessingState.idle,
      playing: false,
      updatePosition: Duration.zero,
      speed: 1.0,
    ),
  );
  
  final _mediaItem = BehaviorSubject<MediaItem?>.seeded(null);
  final _queue = BehaviorSubject<List<MediaItem>>.seeded([]);
  
  Duration _position = Duration.zero;
  bool _isPlaying = false;

  void updateMedia(MediaItem mediaItem) {
    _mediaItem.add(mediaItem);
    _queue.add([mediaItem]);
    _updatePlaybackState();
  }

  void updatePosition(Duration position) {
    _position = position;
    _updatePlaybackState();
  }

  @override
  Future<void> play() async {
    _isPlaying = true;
    _updatePlaybackState();
  }

  @override
  Future<void> pause() async {
    _isPlaying = false;
    _updatePlaybackState();
  }

  @override
  Future<void> stop() async {
    _isPlaying = false;
    _position = Duration.zero;
    _updatePlaybackState();
  }

  @override
  Future<void> seek(Duration position) async {
    _position = position;
    _updatePlaybackState();
  }

  void _updatePlaybackState() {
    _playbackState.add(PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (_isPlaying) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
        MediaControl.stop,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: AudioProcessingState.ready,
      playing: _isPlaying,
      updatePosition: _position,
      speed: 1.0,
      queueIndex: 0,
    ));
  }

  @override
  BehaviorSubject<PlaybackState> get playbackState => _playbackState;

  @override
  BehaviorSubject<MediaItem?> get mediaItem => _mediaItem;

  @override
  BehaviorSubject<List<MediaItem>> get queue => _queue;
}
