import 'package:get_storage/get_storage.dart';
import '../../data/models/user_profile_model.dart';

class UserProfileHelper {
  static final GetStorage _storage = GetStorage();
  static const String _keyUserProfiles = 'user_profiles';
  static const String _keyActiveProfileId = 'active_profile_id';

  // Get all user profiles
  static List<UserProfileModel> getAllProfiles() {
    final List<dynamic> profilesJson = _storage.read(_keyUserProfiles) ?? [];
    return profilesJson
        .map((json) => UserProfileModel.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  // Save a new profile
  static Future<void> saveProfile(UserProfileModel profile) async {
    final profiles = getAllProfiles();
    
    // Check if profile already exists
    final existingIndex = profiles.indexWhere((p) => p.id == profile.id);
    
    if (existingIndex != -1) {
      // Update existing profile
      profiles[existingIndex] = profile;
    } else {
      // Add new profile
      profiles.add(profile);
    }
    
    await _saveProfiles(profiles);
  }

  // Update profile
  static Future<void> updateProfile(UserProfileModel profile) async {
    final profiles = getAllProfiles();
    final index = profiles.indexWhere((p) => p.id == profile.id);
    
    if (index != -1) {
      profiles[index] = profile;
      await _saveProfiles(profiles);
    }
  }

  // Delete profile
  static Future<void> deleteProfile(String profileId) async {
    final profiles = getAllProfiles();
    profiles.removeWhere((p) => p.id == profileId);
    await _saveProfiles(profiles);
    
    // If deleted profile was active, clear active profile
    final activeId = getActiveProfileId();
    if (activeId == profileId) {
      await clearActiveProfile();
    }
  }

  // Set active profile
  static Future<void> setActiveProfile(String profileId) async {
    await _storage.write(_keyActiveProfileId, profileId);
    
    // Update last used timestamp
    final profiles = getAllProfiles();
    final index = profiles.indexWhere((p) => p.id == profileId);
    
    if (index != -1) {
      profiles[index] = profiles[index].copyWith(
        lastUsed: DateTime.now(),
        isActive: true,
      );
      
      // Set all other profiles as inactive
      for (int i = 0; i < profiles.length; i++) {
        if (i != index) {
          profiles[i] = profiles[i].copyWith(isActive: false);
        }
      }
      
      await _saveProfiles(profiles);
    }
  }

  // Get active profile
  static UserProfileModel? getActiveProfile() {
    final activeId = getActiveProfileId();
    if (activeId == null) return null;
    
    final profiles = getAllProfiles();
    try {
      return profiles.firstWhere((p) => p.id == activeId);
    } catch (e) {
      return null;
    }
  }

  // Get active profile ID
  static String? getActiveProfileId() {
    return _storage.read(_keyActiveProfileId);
  }

  // Clear active profile
  static Future<void> clearActiveProfile() async {
    await _storage.remove(_keyActiveProfileId);
    
    // Set all profiles as inactive
    final profiles = getAllProfiles();
    for (int i = 0; i < profiles.length; i++) {
      profiles[i] = profiles[i].copyWith(isActive: false);
    }
    await _saveProfiles(profiles);
  }

  // Get profile by ID
  static UserProfileModel? getProfileById(String id) {
    final profiles = getAllProfiles();
    try {
      return profiles.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }

  // Check if profile exists
  static bool profileExists(String id) {
    final profiles = getAllProfiles();
    return profiles.any((p) => p.id == id);
  }

  // Get profiles count
  static int getProfilesCount() {
    return getAllProfiles().length;
  }

  // Clear all profiles
  static Future<void> clearAllProfiles() async {
    await _storage.remove(_keyUserProfiles);
    await _storage.remove(_keyActiveProfileId);
  }

  // Generate unique ID
  static String generateId() {
    return DateTime.now().millisecondsSinceEpoch.toString();
  }

  // Private method to save profiles
  static Future<void> _saveProfiles(List<UserProfileModel> profiles) async {
    final profilesJson = profiles.map((p) => p.toJson()).toList();
    await _storage.write(_keyUserProfiles, profilesJson);
  }

  // Sort profiles by last used
  static List<UserProfileModel> getSortedProfiles() {
    final profiles = getAllProfiles();
    profiles.sort((a, b) => b.lastUsed.compareTo(a.lastUsed));
    return profiles;
  }

  // Search profiles
  static List<UserProfileModel> searchProfiles(String query) {
    if (query.isEmpty) return getAllProfiles();
    
    final profiles = getAllProfiles();
    return profiles.where((profile) {
      return profile.name.toLowerCase().contains(query.toLowerCase()) ||
             profile.username.toLowerCase().contains(query.toLowerCase()) ||
             profile.serverUrl.toLowerCase().contains(query.toLowerCase());
    }).toList();
  }
}

