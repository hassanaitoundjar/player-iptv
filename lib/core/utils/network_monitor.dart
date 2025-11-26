import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

/// Network Monitor for adaptive bitrate streaming
/// Monitors network speed and quality to recommend optimal video quality
class NetworkMonitor {
  static final NetworkMonitor _instance = NetworkMonitor._internal();
  factory NetworkMonitor() => _instance;
  NetworkMonitor._internal();

  final Connectivity _connectivity = Connectivity();
  final Dio _dio = Dio();
  
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _speedTestTimer;
  
  double _currentSpeedMbps = 0.0;
  NetworkQuality _currentQuality = NetworkQuality.unknown;
  
  // Callbacks
  Function(NetworkQuality)? onQualityChanged;
  Function(double)? onSpeedChanged;

  /// Start monitoring network speed and quality
  void startMonitoring({Duration interval = const Duration(seconds: 10)}) {
    _speedTestTimer?.cancel();
    _speedTestTimer = Timer.periodic(interval, (_) => _testNetworkSpeed());
    
    _connectivitySubscription?.cancel();
    _connectivitySubscription = _connectivity.onConnectivityChanged.listen(
      (List<ConnectivityResult> results) {
        _updateNetworkQuality();
      },
    );
    
    // Initial test
    _testNetworkSpeed();
  }

  /// Stop monitoring
  void stopMonitoring() {
    _speedTestTimer?.cancel();
    _connectivitySubscription?.cancel();
  }

  /// Test network speed by downloading a test file
  Future<void> _testNetworkSpeed() async {
    try {
      // Use a larger test file for more accurate speed measurement
      // Using a 1MB test file from a reliable CDN
      final testUrl = 'https://speed.cloudflare.com/__down?bytes=1000000'; // 1MB file
      final stopwatch = Stopwatch()..start();
      
      // Download test file to measure actual speed
      final response = await _dio.get(
        testUrl,
        options: Options(
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 5),
          responseType: ResponseType.bytes,
          followRedirects: true,
        ),
      ).timeout(const Duration(seconds: 15));
      
      stopwatch.stop();
      
      if (response.data != null && stopwatch.elapsedMilliseconds > 0) {
        // Calculate actual speed: (bytes downloaded * 8) / time in seconds / 1,000,000 = Mbps
        final bytesDownloaded = (response.data as List<int>).length;
        final timeInSeconds = stopwatch.elapsedMilliseconds / 1000.0;
        
        // Only calculate if we got meaningful data (at least 100KB)
        if (bytesDownloaded > 100000 && timeInSeconds > 0.1) {
          final speedMbps = (bytesDownloaded * 8) / (timeInSeconds * 1000000);
          _currentSpeedMbps = speedMbps;
        } else {
          // Fallback: estimate based on response time
          _estimateSpeedFromResponseTime(stopwatch.elapsedMilliseconds);
        }
      } else {
        // Fallback: estimate based on response time
        _estimateSpeedFromResponseTime(stopwatch.elapsedMilliseconds);
      }
      
      _updateNetworkQuality();
      onSpeedChanged?.call(_currentSpeedMbps);
    } catch (e) {
      // Try alternative method on error
      await _testNetworkSpeedAlternative();
    }
  }

  /// Estimate speed from response time (fallback method)
  void _estimateSpeedFromResponseTime(int responseTimeMs) {
    // This is a rough estimation - not as accurate as actual download
    if (responseTimeMs < 50) {
      _currentSpeedMbps = 20.0; // Very fast
    } else if (responseTimeMs < 100) {
      _currentSpeedMbps = 10.0; // Fast
    } else if (responseTimeMs < 200) {
      _currentSpeedMbps = 5.0; // Medium
    } else if (responseTimeMs < 500) {
      _currentSpeedMbps = 2.0; // Slow
    } else if (responseTimeMs < 1000) {
      _currentSpeedMbps = 1.0; // Very slow
    } else {
      _currentSpeedMbps = 0.5; // Extremely slow
    }
  }

  /// Alternative speed test method using ping-based estimation
  Future<void> _testNetworkSpeedAlternative() async {
    try {
      // Try a simpler ping-based test
      final stopwatch = Stopwatch()..start();
      await _dio.head(
        'https://www.google.com',
        options: Options(
          receiveTimeout: const Duration(seconds: 5),
          sendTimeout: const Duration(seconds: 5),
        ),
      ).timeout(const Duration(seconds: 5));
      stopwatch.stop();
      
      _estimateSpeedFromResponseTime(stopwatch.elapsedMilliseconds);
      _updateNetworkQuality();
      onSpeedChanged?.call(_currentSpeedMbps);
    } catch (e) {
      _currentSpeedMbps = 0.0;
      _currentQuality = NetworkQuality.poor;
      onSpeedChanged?.call(0.0);
    }
  }

  /// Run a comprehensive speed test (download and upload)
  Future<SpeedTestResult> runSpeedTest() async {
    try {
      // Ping test first (measure latency to multiple servers)
      double pingMs = 0.0;
      final pingServers = [
        'https://www.google.com',
        'https://www.cloudflare.com',
        'https://1.1.1.1',
      ];
      
      List<double> pingResults = [];
      for (final server in pingServers) {
        try {
          final pingStart = DateTime.now();
          await _dio.head(
            server,
            options: Options(
              receiveTimeout: const Duration(seconds: 3),
              sendTimeout: const Duration(seconds: 3),
            ),
          ).timeout(const Duration(seconds: 3));
          final pingEnd = DateTime.now();
          pingResults.add(pingEnd.difference(pingStart).inMilliseconds.toDouble());
        } catch (e) {
          // Ignore individual ping errors
        }
      }
      
      if (pingResults.isNotEmpty) {
        // Use average ping, or median if we have multiple results
        pingMs = pingResults.reduce((a, b) => a + b) / pingResults.length;
      }
      
      // Download test - use multiple test files and take average for accuracy
      // Similar to how fast.com works - multiple parallel downloads
      double downloadMbps = 0.0;
      final testUrls = [
        'https://speed.cloudflare.com/__down?bytes=2000000', // 2MB - good balance
        'https://speed.cloudflare.com/__down?bytes=5000000', // 5MB - for faster connections
      ];
      
      List<double> speedResults = [];
      
      for (final testUrl in testUrls) {
        try {
          final downloadStart = DateTime.now();
          
          final downloadResponse = await _dio.get(
            testUrl,
            options: Options(
              responseType: ResponseType.bytes,
              receiveTimeout: const Duration(seconds: 30),
              followRedirects: true,
              // Disable compression for accurate measurement
              headers: {
                'Accept-Encoding': 'identity',
              },
            ),
          ).timeout(const Duration(seconds: 30));
          
          final downloadEnd = DateTime.now();
          final downloadTime = downloadEnd.difference(downloadStart).inMilliseconds / 1000.0;
          final downloadBytes = (downloadResponse.data as List<int>).length;
          
          if (downloadBytes > 100000 && downloadTime > 0.1) {
            // Calculate speed: (bytes * 8) / (time in seconds) / 1,000,000 = Mbps
            final speed = (downloadBytes * 8) / (downloadTime * 1000000);
            speedResults.add(speed);
            
          }
        } catch (e) {
          continue; // Try next URL
        }
      }
      
      // Calculate average speed from all successful tests
      if (speedResults.isNotEmpty) {
        // Use the maximum speed (best result) as it's more representative
        // Fast.com also uses the peak speed
        downloadMbps = speedResults.reduce((a, b) => a > b ? a : b);
        
        // If we have multiple results, we could also average them
        // But using max is more accurate for speed tests
        if (speedResults.length > 1) {
          final avgSpeed = speedResults.reduce((a, b) => a + b) / speedResults.length;
          // Use weighted average: 70% max, 30% average (more weight to peak)
          downloadMbps = (downloadMbps * 0.7) + (avgSpeed * 0.3);
        }
      }
      
      // If download test failed, use fallback
      if (downloadMbps < 0.1) {
        _estimateSpeedFromResponseTime(pingMs.toInt());
        downloadMbps = _currentSpeedMbps;
      }
      
      // Upload test (simplified - send data)
      double uploadMbps = 0.0;
      try {
        final uploadStart = DateTime.now();
        // Send a larger payload for more accurate upload test
        final payload = List.generate(100000, (i) => i % 256); // ~100KB payload
        
        await _dio.post(
          'https://httpbin.org/post',
          data: payload,
          options: Options(
            sendTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 5),
            headers: {
              'Content-Type': 'application/octet-stream',
            },
          ),
        ).timeout(const Duration(seconds: 20));
        
        final uploadEnd = DateTime.now();
        final uploadTime = uploadEnd.difference(uploadStart).inMilliseconds / 1000.0;
        final uploadBytes = payload.length;
        
        if (uploadTime > 0.1) {
          uploadMbps = (uploadBytes * 8) / (uploadTime * 1000000);
        }
      } catch (e) {
        // Upload test failure is not critical
      }
      
      // Update internal state
      _currentSpeedMbps = downloadMbps;
      _updateNetworkQuality();
      
      return SpeedTestResult(
        downloadSpeed: downloadMbps,
        uploadSpeed: uploadMbps,
        ping: pingMs,
        timestamp: DateTime.now(),
      );
    } catch (e) {
      return SpeedTestResult(
        downloadSpeed: 0.0,
        uploadSpeed: 0.0,
        ping: 0.0,
        timestamp: DateTime.now(),
      );
    }
  }

  /// Update network quality based on current speed
  void _updateNetworkQuality() {
    final previousQuality = _currentQuality;
    
    if (_currentSpeedMbps >= 8.0) {
      _currentQuality = NetworkQuality.excellent;
    } else if (_currentSpeedMbps >= 4.0) {
      _currentQuality = NetworkQuality.good;
    } else if (_currentSpeedMbps >= 1.5) {
      _currentQuality = NetworkQuality.fair;
    } else {
      _currentQuality = NetworkQuality.poor;
    }
    
    if (previousQuality != _currentQuality) {
      onQualityChanged?.call(_currentQuality);
    }
  }

  /// Get recommended video quality based on network speed
  String getRecommendedQuality() {
    switch (_currentQuality) {
      case NetworkQuality.excellent:
        return '1080p';
      case NetworkQuality.good:
        return '720p';
      case NetworkQuality.fair:
        return '480p';
      case NetworkQuality.poor:
        return '360p';
      case NetworkQuality.unknown:
        return 'Auto';
    }
  }

  /// Get current network speed in Mbps
  double getCurrentSpeed() => _currentSpeedMbps;

  /// Get current network quality
  NetworkQuality getCurrentQuality() => _currentQuality;

  /// Dispose resources
  void dispose() {
    stopMonitoring();
  }
}

enum NetworkQuality {
  excellent,
  good,
  fair,
  poor,
  unknown,
}

extension NetworkQualityExtension on NetworkQuality {
  String get displayName {
    switch (this) {
      case NetworkQuality.excellent:
        return 'Excellent';
      case NetworkQuality.good:
        return 'Good';
      case NetworkQuality.fair:
        return 'Fair';
      case NetworkQuality.poor:
        return 'Poor';
      case NetworkQuality.unknown:
        return 'Unknown';
    }
  }
  
  Color get color {
    switch (this) {
      case NetworkQuality.excellent:
        return Colors.green;
      case NetworkQuality.good:
        return Colors.lightGreen;
      case NetworkQuality.fair:
        return Colors.orange;
      case NetworkQuality.poor:
        return Colors.red;
      case NetworkQuality.unknown:
        return Colors.grey;
    }
  }
}

/// Speed test result model
class SpeedTestResult {
  final double downloadSpeed; // Mbps
  final double uploadSpeed; // Mbps
  final double ping; // ms
  final DateTime timestamp;

  SpeedTestResult({
    required this.downloadSpeed,
    required this.uploadSpeed,
    required this.ping,
    required this.timestamp,
  });
}

