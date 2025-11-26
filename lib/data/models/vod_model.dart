class VodModel {
  final String num;
  final String name;
  final String streamType;
  final String streamId;
  final String streamIcon;
  final String rating;
  final String rating5based;
  final String added;
  final String categoryId;
  final String containerExtension;
  final String customSid;
  final String directSource;

  VodModel({
    required this.num,
    required this.name,
    required this.streamType,
    required this.streamId,
    required this.streamIcon,
    required this.rating,
    required this.rating5based,
    required this.added,
    required this.categoryId,
    required this.containerExtension,
    required this.customSid,
    required this.directSource,
  });

  factory VodModel.fromJson(Map<String, dynamic> json) {
    return VodModel(
      num: json['num']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unknown Movie',
      streamType: json['stream_type']?.toString() ?? 'movie',
      streamId: json['stream_id']?.toString() ?? '',
      streamIcon: json['stream_icon']?.toString() ?? '',
      rating: json['rating']?.toString() ?? '0',
      rating5based: json['rating_5based']?.toString() ?? '0',
      added: json['added']?.toString() ?? '',
      categoryId: json['category_id']?.toString() ?? '',
      containerExtension: json['container_extension']?.toString() ?? 'mp4',
      customSid: json['custom_sid']?.toString() ?? '',
      directSource: json['direct_source']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'num': num,
      'name': name,
      'stream_type': streamType,
      'stream_id': streamId,
      'stream_icon': streamIcon,
      'rating': rating,
      'rating_5based': rating5based,
      'added': added,
      'category_id': categoryId,
      'container_extension': containerExtension,
      'custom_sid': customSid,
      'direct_source': directSource,
    };
  }

  double get ratingValue {
    try {
      return double.parse(rating5based) / 2;
    } catch (e) {
      return 0.0;
    }
  }
}

