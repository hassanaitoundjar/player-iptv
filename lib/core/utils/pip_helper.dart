import 'package:flutter/services.dart';
import 'dart:io' show Platform;

class PipHelper {
  static const MethodChannel _channel = MethodChannel('com.evoflix.pip');

  /// Check if Picture-in-Picture is supported on the current platform
  static Future<bool> isSupported() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return false;
    }
    try {
      final bool result = await _channel.invokeMethod('isSupported');
      return result;
    } catch (e) {
      return false;
    }
  }

  /// Enable Picture-in-Picture mode
  static Future<bool> enable() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return false;
    }
    try {
      final bool result = await _channel.invokeMethod('enable');
      return result;
    } catch (e) {
      return false;
    }
  }

  /// Disable Picture-in-Picture mode
  static Future<bool> disable() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      return false;
    }
    try {
      final bool result = await _channel.invokeMethod('disable');
      return result;
    } catch (e) {
      return false;
    }
  }
}

