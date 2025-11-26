import 'package:dio/dio.dart';
import '../models/live_channel_model.dart';
import '../models/vod_model.dart';
import '../models/vod_info_model.dart';
import '../models/series_model.dart';
import '../models/series_info_model.dart';
import '../models/category_model.dart';
import '../models/epg_model.dart';
import '../../core/utils/storage_helper.dart';

class ApiService {
  late Dio _dio;
  String? _baseUrl;
  String? _username;
  String? _password;

  ApiService() {
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(minutes: 2),
        headers: {
          'Content-Type': 'application/json',
        },
      ),
    );
    
    // Add retry interceptor for failed requests
    _dio.interceptors.add(
      InterceptorsWrapper(
        onError: (error, handler) async {
          // Check if it's a connection error or server error
          final errorStr = error.toString().toLowerCase();
          final isConnectionError = errorStr.contains('connection refused') ||
              errorStr.contains('socketexception') ||
              errorStr.contains('connection error') ||
              errorStr.contains('connection timeout') ||
              errorStr.contains('network is unreachable') ||
              (error.error != null && error.error.toString().toLowerCase().contains('connection'));
          
          final isServerError = error.response?.statusCode == 502 || 
              error.response?.statusCode == 503 || 
              error.response?.statusCode == 504;
          
          // Retry on connection errors or server errors
          if (isConnectionError || isServerError) {
            
            // Retry up to 2 times with delay
            if (error.requestOptions.extra['retry_count'] == null) {
              error.requestOptions.extra['retry_count'] = 0;
            }
            
            final retryCount = error.requestOptions.extra['retry_count'] as int;
            
            if (retryCount < 2) {
              error.requestOptions.extra['retry_count'] = retryCount + 1;
              
              // Wait before retrying (2 seconds * retry count)
              await Future.delayed(Duration(seconds: (retryCount + 1) * 2));
              
              
              try {
                final response = await _dio.fetch(error.requestOptions);
                return handler.resolve(response);
              } catch (e) {
                // If retry also fails, return original error with better message
                return handler.next(error);
              }
            }
          }
          
          return handler.next(error);
        },
      ),
    );
    
    _loadCredentials();
  }

  void _loadCredentials() {
    _baseUrl = StorageHelper.getServerUrl();
    _username = StorageHelper.getUsername();
    _password = StorageHelper.getPassword();
  }

  String _buildUrl(String endpoint, {Map<String, dynamic>? queryParams}) {
    if (_baseUrl == null || _username == null || _password == null) {
      throw Exception('Credentials not found. Please login first.');
    }

    final params = {
      'username': _username,
      'password': _password,
      ...?queryParams,
    };

    final queryString = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value.toString())}')
        .join('&');

    return '$_baseUrl$endpoint?$queryString';
  }

  // Authentication
  Future<Map<String, dynamic>> authenticate({
    required String serverUrl,
    required String username,
    required String password,
  }) async {
    try {
      final url = '$serverUrl/player_api.php?username=$username&password=$password';
      final response = await _dio.get(url);
      
      if (response.statusCode == 200 && response.data is Map) {
        return response.data;
      } else {
        throw Exception('Authentication failed');
      }
    } catch (e) {
      throw Exception('Authentication error: $e');
    }
  }

  // Live TV Categories
  Future<List<CategoryModel>> getLiveCategories() async {
    try {
      final url = _buildUrl('/player_api.php', queryParams: {'action': 'get_live_categories'});
      final response = await _dio.get(url);
      
      if (response.statusCode == 200 && response.data is List) {
        return (response.data as List)
            .map((json) => CategoryModel.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // Live TV Streams
  Future<List<LiveChannelModel>> getLiveStreams({String? categoryId}) async {
    try {
      final params = {'action': 'get_live_streams'};
      if (categoryId != null) {
        params['category_id'] = categoryId;
      }
      
      final url = _buildUrl('/player_api.php', queryParams: params);
      final response = await _dio.get(url);
      
      if (response.statusCode == 200 && response.data is List) {
        return (response.data as List)
            .map((json) => LiveChannelModel.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // VOD Categories
  Future<List<CategoryModel>> getVodCategories() async {
    try {
      final url = _buildUrl('/player_api.php', queryParams: {'action': 'get_vod_categories'});
      final response = await _dio.get(url);
      
      if (response.statusCode == 200 && response.data is List) {
        return (response.data as List)
            .map((json) => CategoryModel.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // VOD Streams
  Future<List<VodModel>> getVodStreams({String? categoryId}) async {
    try {
      final params = {'action': 'get_vod_streams'};
      if (categoryId != null) {
        params['category_id'] = categoryId;
      }
      
      final url = _buildUrl('/player_api.php', queryParams: params);
      final response = await _dio.get(url);
      
      if (response.statusCode == 200 && response.data is List) {
        return (response.data as List)
            .map((json) => VodModel.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // VOD Info
  Future<VodInfoModel?> getVodInfo(String vodId) async {
    try {
      final url = _buildUrl('/player_api.php', queryParams: {
        'action': 'get_vod_info',
        'vod_id': vodId,
      });
      final response = await _dio.get(url);
      
      if (response.statusCode == 200 && response.data is Map) {
        return VodInfoModel.fromJson(response.data);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Series Categories
  Future<List<CategoryModel>> getSeriesCategories() async {
    try {
      final url = _buildUrl('/player_api.php', queryParams: {'action': 'get_series_categories'});
      final response = await _dio.get(url);
      
      if (response.statusCode == 200 && response.data is List) {
        return (response.data as List)
            .map((json) => CategoryModel.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // Series Streams
  Future<List<SeriesModel>> getSeries({String? categoryId}) async {
    try {
      // Always pass category_id (even if empty string) - matches reference app
      final params = {
        'action': 'get_series',
        'category_id': categoryId ?? '',
      };
      
      final url = _buildUrl('/player_api.php', queryParams: params);
      final response = await _dio.get(url);
      
      if (response.statusCode == 200 && response.data is List) {
        return (response.data as List)
            .map((json) => SeriesModel.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // Series Info
  Future<SeriesInfoModel?> getSeriesInfo(String seriesId) async {
    try {
      final url = _buildUrl('/player_api.php', queryParams: {
        'action': 'get_series_info',
        'series_id': seriesId,
      });
      final response = await _dio.get(url);
      
      if (response.statusCode == 200 && response.data is Map) {
        return SeriesInfoModel.fromJson(response.data);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Build Stream URL
  String buildLiveStreamUrl(String streamId, {String extension = 'ts'}) {
    if (_baseUrl == null || _username == null || _password == null) {
      throw Exception('Credentials not found');
    }
    return '$_baseUrl/live/$_username/$_password/$streamId.$extension';
  }

  String buildVodStreamUrl(String streamId, {String extension = 'mp4'}) {
    if (_baseUrl == null || _username == null || _password == null) {
      throw Exception('Credentials not found');
    }
    return '$_baseUrl/movie/$_username/$_password/$streamId.$extension';
  }

  String buildSeriesStreamUrl(String streamId, {String extension = 'mp4'}) {
    if (_baseUrl == null || _username == null || _password == null) {
      throw Exception('Credentials not found');
    }
    return '$_baseUrl/series/$_username/$_password/$streamId.$extension';
  }

  // Get EPG for channel
  String buildEpgUrl(String streamId) {
    if (_baseUrl == null || _username == null || _password == null) {
      throw Exception('Credentials not found');
    }
    return '$_baseUrl/player_api.php?username=$_username&password=$_password&action=get_simple_data_table&stream_id=$streamId';
  }

  // Get EPG data for a channel
  Future<List<EpgModel>> getEpgForChannel(String streamId) async {
    try {
      final url = _buildUrl('/player_api.php', queryParams: {
        'action': 'get_short_epg',
        'stream_id': streamId,
      });
      final response = await _dio.get(url);
      
      if (response.statusCode == 200) {
        if (response.data is List) {
          final epgList = (response.data as List)
              .map((json) => EpgModel.fromJson(json))
              .toList();
          return epgList;
        } else if (response.data is Map) {
          // Some providers return EPG in a different format
          final data = response.data as Map;
          if (data.containsKey('epg_listings') && data['epg_listings'] is List) {
            final epgList = (data['epg_listings'] as List)
                .map((json) => EpgModel.fromJson(json))
                .toList();
            return epgList;
          }
        }
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // Get EPG for multiple channels (for timeline view)
  Future<Map<String, List<EpgModel>>> getEpgForChannels(List<String> streamIds) async {
    final Map<String, List<EpgModel>> epgData = {};
    
    // Fetch EPG for all channels in parallel (limit to 10 at a time to avoid overwhelming)
    final batches = <List<String>>[];
    for (int i = 0; i < streamIds.length; i += 10) {
      batches.add(streamIds.sublist(i, i + 10 > streamIds.length ? streamIds.length : i + 10));
    }
    
    for (final batch in batches) {
      final results = await Future.wait(
        batch.map((streamId) => getEpgForChannel(streamId)),
      );
      
      for (int i = 0; i < batch.length; i++) {
        epgData[batch[i]] = results[i];
      }
    }
    
    return epgData;
  }
}

