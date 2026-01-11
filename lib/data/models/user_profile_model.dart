class UserProfileModel {
  final String id;
  final String name;
  final String serverUrl;
  final String username;
  final String password;
  final String loginType; // player_api, stream_panel, m3u_portal
  final String? m3uUrl;
  final DateTime createdAt;
  final DateTime lastUsed;
  final bool isActive;
  final DateTime? expirationDate; // Subscription expiration date

  UserProfileModel({
    required this.id,
    required this.name,
    required this.serverUrl,
    required this.username,
    required this.password,
    required this.loginType,
    this.m3uUrl,
    required this.createdAt,
    required this.lastUsed,
    this.isActive = false,
    this.expirationDate,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    DateTime? expDate;
    if (json['expiration_date'] != null) {
      expDate = DateTime.parse(json['expiration_date']);
    }

    return UserProfileModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'User',
      serverUrl: json['server_url']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      password: json['password']?.toString() ?? '',
      loginType: json['login_type']?.toString() ?? 'player_api',
      m3uUrl: json['m3u_url']?.toString(),
      createdAt: DateTime.parse(
          json['created_at'] ?? DateTime.now().toIso8601String()),
      lastUsed:
          DateTime.parse(json['last_used'] ?? DateTime.now().toIso8601String()),
      isActive: json['is_active'] ?? false,
      expirationDate: expDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'server_url': serverUrl,
      'username': username,
      'password': password,
      'login_type': loginType,
      'm3u_url': m3uUrl,
      'created_at': createdAt.toIso8601String(),
      'last_used': lastUsed.toIso8601String(),
      'is_active': isActive,
      'expiration_date': expirationDate?.toIso8601String(),
    };
  }

  UserProfileModel copyWith({
    String? id,
    String? name,
    String? serverUrl,
    String? username,
    String? password,
    String? loginType,
    String? m3uUrl,
    DateTime? createdAt,
    DateTime? lastUsed,
    bool? isActive,
    DateTime? expirationDate,
  }) {
    return UserProfileModel(
      id: id ?? this.id,
      name: name ?? this.name,
      serverUrl: serverUrl ?? this.serverUrl,
      username: username ?? this.username,
      password: password ?? this.password,
      loginType: loginType ?? this.loginType,
      m3uUrl: m3uUrl ?? this.m3uUrl,
      createdAt: createdAt ?? this.createdAt,
      lastUsed: lastUsed ?? this.lastUsed,
      isActive: isActive ?? this.isActive,
      expirationDate: expirationDate ?? this.expirationDate,
    );
  }

  /// Check if the subscription has expired
  bool get isExpired {
    if (expirationDate == null) return false;
    return DateTime.now().isAfter(expirationDate!);
  }

  /// Get days until expiration (negative if expired)
  int get daysUntilExpiration {
    if (expirationDate == null) return 0;
    return expirationDate!.difference(DateTime.now()).inDays;
  }

  String get displayName => name.isNotEmpty ? name : username;

  String get loginTypeDisplay {
    switch (loginType) {
      case 'stream_panel':
        return 'Stream Panel';
      case 'm3u_portal':
        return 'M3U Portal';
      case 'player_api':
      default:
        return 'Player API';
    }
  }
}
