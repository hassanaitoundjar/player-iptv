import '../constants/app_constants.dart';
import 'storage_helper.dart';
import 'network_monitor.dart';

/// Adaptive Bitrate Helper
/// Manages automatic quality switching based on network conditions
class AdaptiveBitrateHelper {
  static final AdaptiveBitrateHelper _instance = AdaptiveBitrateHelper._internal();
  factory AdaptiveBitrateHelper() => _instance;
  AdaptiveBitrateHelper._internal();

  final NetworkMonitor _networkMonitor = NetworkMonitor();
  String? _currentQuality;
  bool _isAutoMode = true;

  /// Initialize adaptive bitrate
  void initialize() {
    _currentQuality = StorageHelper.getVideoQuality();
    _isAutoMode = _currentQuality == 'Auto';
    
    if (_isAutoMode) {
      _networkMonitor.startMonitoring();
      _networkMonitor.onQualityChanged = _onNetworkQualityChanged;
    }
  }

  /// Handle network quality changes
  void _onNetworkQualityChanged(NetworkQuality quality) {
    if (_isAutoMode) {
      final recommendedQuality = _networkMonitor.getRecommendedQuality();
      if (_currentQuality != recommendedQuality) {
        _currentQuality = recommendedQuality;
        // Notify player to switch quality if needed
      }
    }
  }

  /// Get current quality setting
  String getCurrentQuality() {
    if (_isAutoMode) {
      return _networkMonitor.getRecommendedQuality();
    }
    return _currentQuality ?? 'Auto';
  }

  /// Set quality mode (Auto or manual)
  void setQualityMode(String quality) {
    _currentQuality = quality;
    _isAutoMode = quality == 'Auto';
    
    if (_isAutoMode) {
      _networkMonitor.startMonitoring();
    } else {
      _networkMonitor.stopMonitoring();
    }
    
    StorageHelper.setVideoQuality(quality);
  }

  /// Check if should switch quality based on buffering
  String? checkBufferingQuality(bool isBuffering, int bufferLevel) {
    if (!_isAutoMode) return null;
    
    // If buffering frequently, downgrade quality
    if (isBuffering && bufferLevel < 10) {
      final current = getCurrentQuality();
      final qualities = AppConstants.videoQualities;
      final currentIndex = qualities.indexOf(current);
      
      if (currentIndex > 0) {
        // Downgrade to lower quality
        final lowerQuality = qualities[currentIndex - 1];
        return lowerQuality;
      }
    }
    
    // If buffer is healthy and network is good, upgrade quality
    if (!isBuffering && bufferLevel > 80) {
      final networkQuality = _networkMonitor.getCurrentQuality();
      if (networkQuality == NetworkQuality.excellent || networkQuality == NetworkQuality.good) {
        final current = getCurrentQuality();
        final qualities = AppConstants.videoQualities;
        final currentIndex = qualities.indexOf(current);
        
        if (currentIndex < qualities.length - 1 && currentIndex > 0) {
          // Upgrade to higher quality (but not beyond recommended)
          final recommended = _networkMonitor.getRecommendedQuality();
          final recommendedIndex = qualities.indexOf(recommended);
          
          if (currentIndex < recommendedIndex) {
            final higherQuality = qualities[currentIndex + 1];
            return higherQuality;
          }
        }
      }
    }
    
    return null;
  }

  /// Get network status info
  Map<String, dynamic> getNetworkStatus() {
    return {
      'speed': _networkMonitor.getCurrentSpeed(),
      'quality': _networkMonitor.getCurrentQuality().displayName,
      'recommended': _networkMonitor.getRecommendedQuality(),
      'current': getCurrentQuality(),
      'isAuto': _isAutoMode,
    };
  }

  /// Dispose resources
  void dispose() {
    _networkMonitor.dispose();
  }
}

