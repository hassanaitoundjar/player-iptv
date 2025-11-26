import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:io' show Platform;
import 'package:media_kit/media_kit.dart';
import 'app/app.dart';
import 'core/services/admob_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // // Force landscape orientation for all devices
  // await SystemChrome.setPreferredOrientations([
  //   DeviceOrientation.landscapeLeft,
  //   DeviceOrientation.landscapeRight,
  // ]);
  
  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  
  // Initialize AdMob (only on mobile platforms - Android/iOS)
  // AdMob doesn't support Linux, Windows, macOS, or Web
  if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
    try {
      await AdMobService().initialize();
    } catch (e) {
      // Continue without ads if initialization fails
    }
  }
  
  // Initialize Media Kit
  MediaKit.ensureInitialized();
  
  runApp(const MyApp());
}
