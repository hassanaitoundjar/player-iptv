class AppConstants {
  // App Info
  static const String appName = 'EvoFlix';
  static const String appVersion = '1.0.7';
  static const String appDescription = 'Premium IPTV Streaming Experience';

  // Storage Keys
  static const String keyIsLoggedIn = 'is_logged_in';
  static const String keyUserData = 'user_data';
  static const String keyServerUrl = 'server_url';
  static const String keyUsername = 'username';
  static const String keyPassword = 'password';
  static const String keyFavorites = 'favorites';
  static const String keyRecentlyWatched = 'recently_watched';
  static const String keyContinueWatching = 'continue_watching';
  static const String keyThemeMode = 'theme_mode';
  static const String keyLanguage = 'language';
  static const String keyParentalControl = 'parental_control';
  static const String keyParentalPin = 'parental_pin';
  static const String keyAutoPlay = 'auto_play';
  static const String keyVideoQuality = 'video_quality';
  static const String keySubtitleColor = 'subtitle_color';
  static const String keySubtitleSize = 'subtitle_size';
  static const String keySubtitlePosition = 'subtitle_position';
  static const String keySubtitleAlignment = 'subtitle_alignment';
  static const String keyHiddenLiveCategories = 'hidden_live_categories';
  static const String keyHiddenVodCategories = 'hidden_vod_categories';
  static const String keyHiddenSeriesCategories = 'hidden_series_categories';
  static const String keyHardwareAcceleration = 'hardware_acceleration';
  static const String keyBufferSize = 'buffer_size';
  static const String keyMinBufferDuration = 'min_buffer_duration';
  static const String keyMaxBufferDuration = 'max_buffer_duration';
  static const String keyOnboardingCompleted = 'onboarding_completed';

  // API Endpoints (Xtream Codes API)
  static const String playerApiUrl = '/player_api.php';
  static const String getLiveCategories = '/get_live_categories';
  static const String getLiveStreams = '/get_live_streams';
  static const String getVodCategories = '/get_vod_categories';
  static const String getVodStreams = '/get_vod_streams';
  static const String getSeriesCategories = '/get_series_categories';
  static const String getSeries = '/get_series';
  static const String getSeriesInfo = '/get_series_info';
  static const String getVodInfo = '/get_vod_info';
  static const String getEpg = '/xmltv.php';

  // Player Settings
  static const List<String> videoQualities = [
    'Auto',
    '1080p',
    '720p',
    '480p',
    '360p',
  ];

  // Supported Languages
  static const Map<String, String> supportedLanguages = {
    'en': 'English',
    'fr': 'Français',
    'de': 'Deutsch',
    'tr': 'Türkçe',
    'es': 'Español',
  };

  // UI Constants
  static const double cardBorderRadius = 12.0;
  static const double buttonBorderRadius = 12.0;
  static const double defaultPadding = 16.0;
  static const double defaultMargin = 8.0;

  // Animation Durations
  static const Duration shortAnimationDuration = Duration(milliseconds: 300);
  static const Duration mediumAnimationDuration = Duration(milliseconds: 500);
  static const Duration longAnimationDuration = Duration(milliseconds: 800);

  // Error Messages
  static const String errorNetwork = 'Network error. Please check your connection.';
  static const String errorServer = 'Server error. Please try again later.';
  static const String errorAuth = 'Authentication failed. Please check your credentials.';
  static const String errorUnknown = 'An unknown error occurred.';
  static const String errorNoData = 'No data available.';
  static const String errorPlayback = 'Playback error. Please try again.';

  // Success Messages
  static const String successLogin = 'Login successful!';
  static const String successLogout = 'Logged out successfully!';
  static const String successAddToFavorites = 'Added to favorites!';
  static const String successRemoveFromFavorites = 'Removed from favorites!';
}

