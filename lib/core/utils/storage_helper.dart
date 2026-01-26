import 'package:get_storage/get_storage.dart';
import '../constants/app_constants.dart';
import 'user_profile_helper.dart';

class StorageHelper {
  static final GetStorage _storage = GetStorage();

  // Helper to get user-specific key
  static String _getUserKey(String baseKey) {
    final activeProfile = UserProfileHelper.getActiveProfile();
    if (activeProfile != null) {
      return '${baseKey}_${activeProfile.id}';
    }
    // Fallback to base key if no active profile
    return baseKey;
  }

  // User Authentication
  static Future<void> setLoggedIn(bool value) async {
    await _storage.write(AppConstants.keyIsLoggedIn, value);
  }

  static bool isLoggedIn() {
    return _storage.read(AppConstants.keyIsLoggedIn) ?? false;
  }

  static Future<void> saveUserCredentials({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    await _storage.write(AppConstants.keyServerUrl, serverUrl);
    await _storage.write(AppConstants.keyUsername, username);
    await _storage.write(AppConstants.keyPassword, password);
  }

  static String? getServerUrl() {
    return _storage.read(AppConstants.keyServerUrl);
  }

  static String? getUsername() {
    return _storage.read(AppConstants.keyUsername);
  }

  static String? getPassword() {
    return _storage.read(AppConstants.keyPassword);
  }

  // Favorites (user-specific)
  static Future<void> addToFavorites(String id) async {
    final key = _getUserKey(AppConstants.keyFavorites);
    List<dynamic> favorites = _storage.read(key) ?? [];
    // Normalize to string and remove duplicates
    final normalizedFavorites =
        favorites.map((e) => e.toString()).toSet().toList();
    final normalizedId = id.toString();
    if (!normalizedFavorites.contains(normalizedId)) {
      normalizedFavorites.add(normalizedId);
      await _storage.write(key, normalizedFavorites);
    }
  }

  static Future<void> removeFromFavorites(String id) async {
    final key = _getUserKey(AppConstants.keyFavorites);
    List<dynamic> favorites = _storage.read(key) ?? [];
    // Normalize to string and remove duplicates
    final normalizedFavorites =
        favorites.map((e) => e.toString()).toSet().toList();
    final normalizedId = id.toString();
    normalizedFavorites.remove(normalizedId);
    await _storage.write(key, normalizedFavorites);
  }

  static bool isFavorite(String id) {
    final key = _getUserKey(AppConstants.keyFavorites);
    List<dynamic> favorites = _storage.read(key) ?? [];
    // Normalize to string for consistent comparison
    final normalizedFavorites =
        favorites.map((e) => e.toString()).toSet().toList();
    final normalizedId = id.toString();
    return normalizedFavorites.contains(normalizedId);
  }

  static List<String> getFavorites() {
    final key = _getUserKey(AppConstants.keyFavorites);
    List<dynamic> favorites = _storage.read(key) ?? [];
    // Normalize to string and remove duplicates
    return favorites.map((e) => e.toString()).toSet().toList();
  }

  // Recently Watched
  static Future<void> addToRecentlyWatched(Map<String, dynamic> item) async {
    List<dynamic> recent = _storage.read(AppConstants.keyRecentlyWatched) ?? [];

    // Remove if already exists
    recent.removeWhere((element) => element['id'] == item['id']);

    // Add to beginning
    recent.insert(0, item);

    // Keep only last 20 items
    if (recent.length > 20) {
      recent = recent.sublist(0, 20);
    }

    await _storage.write(AppConstants.keyRecentlyWatched, recent);
  }

  static List<Map<String, dynamic>> getRecentlyWatched() {
    List<dynamic> recent = _storage.read(AppConstants.keyRecentlyWatched) ?? [];
    return recent.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  // Continue Watching (user-specific)
  static Future<void> addToContinueWatching(Map<String, dynamic> item) async {
    final key = _getUserKey(AppConstants.keyContinueWatching);
    List<dynamic> continueWatching = _storage.read(key) ?? [];

    // Remove if already exists
    continueWatching.removeWhere((element) =>
        (element['id'] ?? element['url']) == (item['id'] ?? item['url']));

    // Add to beginning
    continueWatching.insert(0, item);

    // Keep only last 50 items
    if (continueWatching.length > 50) {
      continueWatching = continueWatching.sublist(0, 50);
    }

    await _storage.write(key, continueWatching);
  }

  static Future<List<Map<String, dynamic>>> getContinueWatching() async {
    final key = _getUserKey(AppConstants.keyContinueWatching);
    List<dynamic> continueWatching = _storage.read(key) ?? [];
    return continueWatching.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<void> removeFromContinueWatching(String id) async {
    final key = _getUserKey(AppConstants.keyContinueWatching);
    List<dynamic> continueWatching = _storage.read(key) ?? [];
    continueWatching
        .removeWhere((element) => (element['id'] ?? element['url']) == id);
    await _storage.write(key, continueWatching);
  }

  static Future<void> clearContinueWatching() async {
    final key = _getUserKey(AppConstants.keyContinueWatching);
    await _storage.remove(key);
  }

  // Episode Tracking (user-specific)
  static Future<void> setCurrentEpisode({
    required String seriesId,
    required String season,
    required String episodeNum,
    required String episodeId,
  }) async {
    final key = _getUserKey('current_episode_$seriesId');
    await _storage.write(key, {
      'seriesId': seriesId,
      'season': season,
      'episodeNum': episodeNum,
      'episodeId': episodeId,
      'lastUpdated': DateTime.now().toIso8601String(),
    });
  }

  static Map<String, dynamic>? getCurrentEpisode(String seriesId) {
    final key = _getUserKey('current_episode_$seriesId');
    final data = _storage.read(key);
    if (data != null && data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return null;
  }

  static Future<void> clearCurrentEpisode(String seriesId) async {
    final key = _getUserKey('current_episode_$seriesId');
    await _storage.remove(key);
  }

  // Settings
  // Auto Play (user-specific)
  static Future<void> setAutoPlay(bool value) async {
    final key = _getUserKey(AppConstants.keyAutoPlay);
    await _storage.write(key, value);
  }

  static bool getAutoPlay() {
    final key = _getUserKey(AppConstants.keyAutoPlay);
    return _storage.read(key) ?? true;
  }

  // Video Quality (user-specific)
  static Future<void> setVideoQuality(String quality) async {
    final key = _getUserKey(AppConstants.keyVideoQuality);
    await _storage.write(key, quality);
  }

  static String getVideoQuality() {
    final key = _getUserKey(AppConstants.keyVideoQuality);
    return _storage.read(key) ?? 'Auto';
  }

  // Parental Control (user-specific)
  static Future<void> setParentalPin(String pin) async {
    final key = _getUserKey(AppConstants.keyParentalPin);
    await _storage.write(key, pin);
  }

  static String? getParentalPin() {
    final key = _getUserKey(AppConstants.keyParentalPin);
    return _storage.read(key);
  }

  static Future<void> setParentalControl(bool value) async {
    final key = _getUserKey(AppConstants.keyParentalControl);
    await _storage.write(key, value);
  }

  static bool getParentalControl() {
    final key = _getUserKey(AppConstants.keyParentalControl);
    return _storage.read(key) ?? false;
  }

  // Clear all data
  static Future<void> clearAll() async {
    await _storage.erase();
  }

  // Clear only content cache (keep login)
  static Future<void> clearContentCache() async {
    await _storage.remove('cached_live_channels');
    await _storage.remove('cached_live_channels_time');
    await _storage.remove('cached_live_categories');

    await _storage.remove('cached_movies');
    await _storage.remove('cached_movies_time');
    await _storage.remove('cached_vod_categories');

    await _storage.remove('cached_series');
    await _storage.remove('cached_series_time');
    await _storage.remove('cached_series_categories');

    // Also clear individual series info (this is a bit harder as keys are dynamic,
    // but usually handled by maxAge anyway. We can try to clear if we tracked keys,
    // but for now main lists are most important).
  }

  // Cache Content
  static Future<void> saveLiveChannels(
      List<Map<String, dynamic>> channels) async {
    await _storage.write('cached_live_channels', channels);
    await _storage.write(
        'cached_live_channels_time', DateTime.now().toIso8601String());
  }

  static List<Map<String, dynamic>>? getCachedLiveChannels() {
    final data = _storage.read('cached_live_channels');
    if (data != null && data is List) {
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return null;
  }

  static Future<void> saveMovies(List<Map<String, dynamic>> movies) async {
    await _storage.write('cached_movies', movies);
    await _storage.write(
        'cached_movies_time', DateTime.now().toIso8601String());
  }

  static List<Map<String, dynamic>>? getCachedMovies() {
    final data = _storage.read('cached_movies');
    if (data != null && data is List) {
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return null;
  }

  static Future<void> saveSeries(List<Map<String, dynamic>> series) async {
    await _storage.write('cached_series', series);
    await _storage.write(
        'cached_series_time', DateTime.now().toIso8601String());
  }

  static List<Map<String, dynamic>>? getCachedSeries() {
    final data = _storage.read('cached_series');
    if (data != null && data is List) {
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return null;
  }

  // Cache Categories
  static Future<void> saveLiveCategories(
      List<Map<String, dynamic>> categories) async {
    await _storage.write('cached_live_categories', categories);
  }

  static List<Map<String, dynamic>>? getCachedLiveCategories() {
    final data = _storage.read('cached_live_categories');
    if (data != null && data is List) {
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return null;
  }

  static Future<void> saveVodCategories(
      List<Map<String, dynamic>> categories) async {
    await _storage.write('cached_vod_categories', categories);
  }

  static List<Map<String, dynamic>>? getCachedVodCategories() {
    final data = _storage.read('cached_vod_categories');
    if (data != null && data is List) {
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return null;
  }

  static Future<void> saveSeriesCategories(
      List<Map<String, dynamic>> categories) async {
    await _storage.write('cached_series_categories', categories);
  }

  static List<Map<String, dynamic>>? getCachedSeriesCategories() {
    final data = _storage.read('cached_series_categories');
    if (data != null && data is List) {
      return data.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return null;
  }

  // Cache Series Info (per series)
  static Future<void> saveSeriesInfo(
      String seriesId, Map<String, dynamic> info) async {
    final key = 'cached_series_info_$seriesId';
    await _storage.write(key, info);
    await _storage.write('${key}_time', DateTime.now().toIso8601String());
  }

  static Map<String, dynamic>? getCachedSeriesInfo(String seriesId) {
    final key = 'cached_series_info_$seriesId';
    final data = _storage.read(key);
    if (data != null && data is Map) {
      return Map<String, dynamic>.from(data);
    }
    return null;
  }

  static bool isSeriesInfoCacheValid(String seriesId,
      {Duration maxAge = const Duration(hours: 24)}) {
    final key = 'cached_series_info_${seriesId}_time';
    final timeStr = _storage.read(key);
    if (timeStr == null) return false;

    try {
      final cachedTime = DateTime.parse(timeStr);
      final now = DateTime.now();
      return now.difference(cachedTime) < maxAge;
    } catch (e) {
      return false;
    }
  }

  static DateTime? getCacheTime(String type) {
    final timeStr = _storage.read('cached_${type}_time');
    if (timeStr != null) {
      return DateTime.parse(timeStr);
    }
    return null;
  }

  static bool isCacheValid(String type,
      {Duration maxAge = const Duration(hours: 24)}) {
    final cacheTime = getCacheTime(type);
    if (cacheTime == null) return false;

    final now = DateTime.now();
    final difference = now.difference(cacheTime);

    return difference < maxAge;
  }

  // Logout
  static Future<void> logout() async {
    await _storage.remove(AppConstants.keyIsLoggedIn);
    await _storage.remove(AppConstants.keyServerUrl);
    await _storage.remove(AppConstants.keyUsername);
    await _storage.remove(AppConstants.keyPassword);
  }

  // Premium Features (user-specific)
  static const String keyPremiumUntil = 'premium_until';

  static Future<void> savePremiumUntil(DateTime dateTime) async {
    final key = _getUserKey(keyPremiumUntil);
    await _storage.write(key, dateTime.toIso8601String());
  }

  static bool isPremium() {
    final key = _getUserKey(keyPremiumUntil);
    final premiumUntilStr = _storage.read(key);
    if (premiumUntilStr == null) return false;

    try {
      final premiumUntil = DateTime.parse(premiumUntilStr);
      return DateTime.now().isBefore(premiumUntil);
    } catch (e) {
      return false;
    }
  }

  static DateTime? getPremiumUntil() {
    final key = _getUserKey(keyPremiumUntil);
    final premiumUntilStr = _storage.read(key);
    if (premiumUntilStr == null) return null;

    try {
      return DateTime.parse(premiumUntilStr);
    } catch (e) {
      return null;
    }
  }

  // Hidden Categories (user-specific)
  static Future<void> setHiddenCategories(
      String type, List<String> categoryIds) async {
    final baseKey = type == 'live'
        ? AppConstants.keyHiddenLiveCategories
        : type == 'vod' || type == 'movie'
            ? AppConstants.keyHiddenVodCategories
            : AppConstants.keyHiddenSeriesCategories;
    // Use user-specific key
    final key = _getUserKey(baseKey);
    await _storage.write(key, categoryIds);
  }

  static List<String> getHiddenCategories(String type) {
    final baseKey = type == 'live'
        ? AppConstants.keyHiddenLiveCategories
        : type == 'vod' || type == 'movie'
            ? AppConstants.keyHiddenVodCategories
            : AppConstants.keyHiddenSeriesCategories;
    // Use user-specific key
    final key = _getUserKey(baseKey);
    final data = _storage.read(key);
    if (data != null && data is List) {
      return data.map((e) => e.toString()).toList();
    }
    return [];
  }

  static bool isCategoryHidden(String categoryId, String type) {
    final hidden = getHiddenCategories(type);
    return hidden.contains(categoryId);
  }

  static Future<void> toggleCategoryVisibility(
      String categoryId, String type, bool hide) async {
    final hidden = getHiddenCategories(type);
    if (hide) {
      if (!hidden.contains(categoryId)) {
        hidden.add(categoryId);
      }
    } else {
      hidden.remove(categoryId);
    }
    await setHiddenCategories(type, hidden);
  }

  // Subtitle Settings (user-specific)
  static Future<void> setSubtitleColor(int color) async {
    final key = _getUserKey(AppConstants.keySubtitleColor);
    await _storage.write(key, color);
  }

  static int getSubtitleColor() {
    final key = _getUserKey(AppConstants.keySubtitleColor);
    return _storage.read(key) ?? 0xFFFFFFFF; // Default: white
  }

  static Future<void> setSubtitleSize(double size) async {
    final key = _getUserKey(AppConstants.keySubtitleSize);
    await _storage.write(key, size);
  }

  static double getSubtitleSize() {
    final key = _getUserKey(AppConstants.keySubtitleSize);
    return _storage.read(key) ?? 24.0; // Default: 24
  }

  // Subtitle Position (0.0 = top, 1.0 = bottom) (user-specific)
  static Future<void> setSubtitlePosition(double position) async {
    final key = _getUserKey(AppConstants.keySubtitlePosition);
    await _storage.write(key, position);
  }

  static double getSubtitlePosition() {
    final key = _getUserKey(AppConstants.keySubtitlePosition);
    return _storage.read(key) ?? 0.85; // Default: near bottom
  }

  // Subtitle Alignment (left, center, right) (user-specific)
  static Future<void> setSubtitleAlignment(String alignment) async {
    final key = _getUserKey(AppConstants.keySubtitleAlignment);
    await _storage.write(key, alignment);
  }

  static String getSubtitleAlignment() {
    final key = _getUserKey(AppConstants.keySubtitleAlignment);
    return _storage.read(key) ?? 'center'; // Default: center
  }

  // Hardware Acceleration (user-specific)
  static Future<void> setHardwareAcceleration(bool enabled) async {
    final key = _getUserKey(AppConstants.keyHardwareAcceleration);
    await _storage.write(key, enabled);
  }

  static bool getHardwareAcceleration() {
    final key = _getUserKey(AppConstants.keyHardwareAcceleration);
    return _storage.read(key) ?? true; // Default: enabled
  }

  // Buffer Settings (user-specific)
  static Future<void> setMinBufferDuration(int seconds) async {
    final key = _getUserKey(AppConstants.keyMinBufferDuration);
    await _storage.write(key, seconds);
  }

  static int getMinBufferDuration() {
    final key = _getUserKey(AppConstants.keyMinBufferDuration);
    return _storage.read(key) ?? 3; // Default: 3 seconds
  }

  static Future<void> setMaxBufferDuration(int seconds) async {
    final key = _getUserKey(AppConstants.keyMaxBufferDuration);
    await _storage.write(key, seconds);
  }

  static int getMaxBufferDuration() {
    final key = _getUserKey(AppConstants.keyMaxBufferDuration);
    return _storage.read(key) ?? 30; // Default: 30 seconds
  }

  // Language Settings (user-specific)
  static Future<void> setLanguage(String languageCode) async {
    final key = _getUserKey(AppConstants.keyLanguage);
    await _storage.write(key, languageCode);
  }

  static String getLanguage() {
    final key = _getUserKey(AppConstants.keyLanguage);
    return _storage.read(key) ?? 'en'; // Default: English
  }

  // Onboarding
  static Future<void> setOnboardingCompleted(bool value) async {
    await _storage.write(AppConstants.keyOnboardingCompleted, value);
  }

  static bool isOnboardingCompleted() {
    return _storage.read(AppConstants.keyOnboardingCompleted) ?? false;
  }

  // First Time Setup (user-specific)
  static Future<void> setFirstTimeSetupDone(bool value) async {
    final key = _getUserKey('first_time_setup_done');
    await _storage.write(key, value);
  }

  static bool isFirstTimeSetupDone() {
    final key = _getUserKey('first_time_setup_done');
    return _storage.read(key) ?? false;
  }
}
