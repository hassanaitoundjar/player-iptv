class LiveChannelModel {
  final String num;
  final String name;
  final String streamType;
  final String streamId;
  final String streamIcon;
  final String epgChannelId;
  final String added;
  final String categoryId;
  final String customSid;
  final String tvArchive;
  final String directSource;
  final String tvArchiveDuration;

  LiveChannelModel({
    required this.num,
    required this.name,
    required this.streamType,
    required this.streamId,
    required this.streamIcon,
    required this.epgChannelId,
    required this.added,
    required this.categoryId,
    required this.customSid,
    required this.tvArchive,
    required this.directSource,
    required this.tvArchiveDuration,
  });

  factory LiveChannelModel.fromJson(Map<String, dynamic> json) {
    return LiveChannelModel(
      num: json['num']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown Channel',
      streamType: json['stream_type']?.toString() ?? 'live',
      streamId: json['stream_id']?.toString() ?? '',
      streamIcon: json['stream_icon']?.toString() ?? '',
      epgChannelId: json['epg_channel_id']?.toString() ?? '',
      added: json['added']?.toString() ?? '',
      categoryId: json['category_id']?.toString() ?? '',
      customSid: json['custom_sid']?.toString() ?? '',
      tvArchive: json['tv_archive']?.toString() ?? '0',
      directSource: json['direct_source']?.toString() ?? '',
      tvArchiveDuration: json['tv_archive_duration']?.toString() ?? '0',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'num': num,
      'name': name,
      'stream_type': streamType,
      'stream_id': streamId,
      'stream_icon': streamIcon,
      'epg_channel_id': epgChannelId,
      'added': added,
      'category_id': categoryId,
      'custom_sid': customSid,
      'tv_archive': tvArchive,
      'direct_source': directSource,
      'tv_archive_duration': tvArchiveDuration,
    };
  }

  bool get hasCatchup => tvArchive == '1';
}

