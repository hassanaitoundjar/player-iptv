# media_kit Video Player - Troubleshooting Guide

## Issue: Video plays audio only, no image

**Error Message:**
```
[ERROR:flutter/runtime/dart_vm_initializer.cc(40)] Unhandled Exception: 
MissingPluginException(No implementation found for method VideoOutputManager.Create 
on channel com.alexmercerind/media_kit_video)
```

## Root Cause
The `media_kit_video` native plugin is not properly registered. This happens when:
1. The app was built before adding media_kit packages
2. Hot reload/restart was used instead of full rebuild
3. Native plugin registration wasn't triggered

## Solution Steps

### Step 1: Clean Build (REQUIRED)
```bash
flutter clean
flutter pub get
```

### Step 2: Rebuild the App (Platform-specific)

#### For Android:
```bash
# Option 1: Debug build
flutter run

# Option 2: Release build
flutter build apk --release
flutter install

# Option 3: If still not working, clean Android build
cd android
./gradlew clean
cd ..
flutter run
```

#### For iOS:
```bash
# Clean iOS pods
cd ios
rm -rf Pods Podfile.lock
pod install
cd ..

# Rebuild
flutter run
```

#### For Windows/macOS/Linux:
```bash
# Just rebuild
flutter run -d windows  # or macos, linux
```

### Step 3: Verify Installation

Check that `.flutter-plugins` contains:
```
media_kit_video
media_kit_libs_video_darwin
media_kit_libs_video_linux
media_kit_libs_video_windows
```

### Step 4: If Still Not Working

1. **Check pubspec.yaml** - Ensure all packages are present:
```yaml
dependencies:
  media_kit: ^1.2.3
  media_kit_video: ^2.0.1
  media_kit_libs_video: ^1.0.7
```

2. **Verify main.dart** - MediaKit must be initialized:
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();  // ← This is REQUIRED
  runApp(const MyApp());
}
```

3. **Check imports** in video_player_screen.dart:
```dart
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
```

4. **Platform-specific fixes:**

**Android:** Add to `android/app/build.gradle`:
```gradle
android {
    compileSdkVersion 34  // Must be 34 or higher
    
    defaultConfig {
        minSdkVersion 21  // Must be 21 or higher
    }
}
```

**iOS:** Minimum deployment target in `ios/Podfile`:
```ruby
platform :ios, '13.0'  # Must be 13.0 or higher
```

## Common Mistakes to Avoid

❌ **Don't use hot reload** after adding media_kit - Full restart required
❌ **Don't skip flutter clean** - Native plugins need clean build
❌ **Don't forget MediaKit.ensureInitialized()** - Required in main.dart
❌ **Don't use old Flutter version** - Requires Flutter 3.10+

## Verification Checklist

- [ ] `flutter clean` executed
- [ ] `flutter pub get` executed
- [ ] `MediaKit.ensureInitialized()` in main.dart
- [ ] Full app rebuild (not hot reload)
- [ ] Correct package versions in pubspec.yaml
- [ ] Platform minimum versions met

## Expected Behavior After Fix

✅ Video displays with both audio and video
✅ No MissingPluginException errors
✅ Hardware acceleration working
✅ Smooth playback

## Alternative: Use FVP as Fallback

If media_kit continues to have issues, you can use FVP (already in pubspec):

```dart
// In video_player_screen.dart
import 'package:fvp/fvp.dart';

// In initState:
registerWith(); // Initialize FVP
```

But media_kit is preferred for better features and cross-platform support.

## Need More Help?

1. Check Flutter doctor: `flutter doctor -v`
2. Check installed plugins: `flutter pub deps`
3. Enable verbose logging: `flutter run -v`
4. Check media_kit GitHub issues: https://github.com/media-kit/media-kit/issues
