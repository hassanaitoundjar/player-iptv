import 'dart:convert';

class EpgModel {
  final String id;
  final String epgId;
  final String title;
  final String lang;
  final String start;
  final String end;
  final String description;
  final String channelId;
  final String startTimestamp;
  final String stopTimestamp;

  EpgModel({
    required this.id,
    required this.epgId,
    required this.title,
    required this.lang,
    required this.start,
    required this.end,
    required this.description,
    required this.channelId,
    required this.startTimestamp,
    required this.stopTimestamp,
  });

  factory EpgModel.fromJson(Map<String, dynamic> json) {
    // Decode Base64 title if needed
    String decodeTitle(String? title) {
      if (title == null || title.isEmpty) return 'No Title';
      
      // Check if it looks like Base64 (alphanumeric, +, /, = padding)
      final base64Pattern = RegExp(r'^[A-Za-z0-9+/]+=*$');
      if (base64Pattern.hasMatch(title) && title.length > 10) {
        try {
          final decoded = utf8.decode(base64Decode(title));
          // Check if decoded result is readable text (not binary)
          if (decoded.contains(RegExp(r'[a-zA-Z]'))) {
            return decoded;
          }
        } catch (e) {
          // Not valid Base64, return original
        }
      }
      return title;
    }
    
    // Decode Base64 description if needed
    String decodeDescription(String? desc) {
      if (desc == null || desc.isEmpty) return '';
      
      final base64Pattern = RegExp(r'^[A-Za-z0-9+/]+=*$');
      if (base64Pattern.hasMatch(desc) && desc.length > 10) {
        try {
          final decoded = utf8.decode(base64Decode(desc));
          if (decoded.contains(RegExp(r'[a-zA-Z]'))) {
            return decoded;
          }
        } catch (e) {
          // Not valid Base64, return original
        }
      }
      return desc;
    }
    
    return EpgModel(
      id: json['id']?.toString() ?? '',
      epgId: json['epg_id']?.toString() ?? '',
      title: decodeTitle(json['title']?.toString()),
      lang: json['lang']?.toString() ?? 'en',
      start: json['start']?.toString() ?? '',
      end: json['end']?.toString() ?? '',
      description: decodeDescription(json['description']?.toString()),
      channelId: json['channel_id']?.toString() ?? '',
      startTimestamp: json['start_timestamp']?.toString() ?? '',
      stopTimestamp: json['stop_timestamp']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'epg_id': epgId,
      'title': title,
      'lang': lang,
      'start': start,
      'end': end,
      'description': description,
      'channel_id': channelId,
      'start_timestamp': startTimestamp,
      'stop_timestamp': stopTimestamp,
    };
  }

  bool get isLive {
    try {
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final start = int.parse(startTimestamp);
      final stop = int.parse(stopTimestamp);
      return now >= start && now <= stop;
    } catch (e) {
      return false;
    }
  }

  double get progress {
    try {
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final start = int.parse(startTimestamp);
      final stop = int.parse(stopTimestamp);
      
      if (now < start) return 0.0;
      if (now > stop) return 1.0;
      
      final total = stop - start;
      final elapsed = now - start;
      return elapsed / total;
    } catch (e) {
      return 0.0;
    }
  }
}

