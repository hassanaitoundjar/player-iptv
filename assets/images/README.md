# App Icon Directory

## Required File

Place your app icon here:
- **File name**: `app_icon.png`
- **Size**: 1024x1024 pixels (or larger)
- **Format**: PNG (with transparency recommended)

## After Adding Your Icon

Run the icon generation script:
```bash
./generate_icons.sh
```

Or manually:
```bash
flutter pub run flutter_launcher_icons
```

## Optional: Adaptive Icon (Android)

If you want to use Android adaptive icons:
- **File name**: `app_icon_foreground.png`
- **Size**: 1024x1024 pixels
- **Format**: PNG with transparent background
- **Content**: Icon centered (will be cropped to circle/square on Android)

Then uncomment the adaptive icon settings in `pubspec.yaml`.

