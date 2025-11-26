# EvoFlix - Premium IPTV Player Application

<div align="center">

![EvoFlix Logo](assets/images/app_icon.png)

**Professional IPTV Player built with Flutter**

[![Flutter](https://img.shields.io/badge/Flutter-3.5.0+-02569B?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.5.0+-0175C2?logo=dart)](https://dart.dev)
[![License](https://img.shields.io/badge/License-Commercial-red)](LICENSE)

</div>

## Overview

**EvoFlix** is a professional, feature-rich IPTV Player application built with Flutter. This complete player solution connects to any Xtream Codes API compatible IPTV service to stream live TV channels, movies, and TV series. The app is fully responsive and optimized for phones, tablets, Android TV, and desktop platforms.

### ⚠️ Important Note

**This is an IPTV Player Application Only** - This app does not provide IPTV streaming services. Users must have their own IPTV service subscription from a third-party provider that supports Xtream Codes API. This application acts as a player/client that connects to existing IPTV services to stream content.

## Features

### 🎬 Streaming Capabilities
- **Live TV Channels** - Browse and stream live TV channels organized by categories
- **Movies (VOD)** - Access thousands of movies with detailed information
- **TV Series** - Watch complete TV series with episode management
- **Search Functionality** - Powerful search across all content types
- **Categories & Filters** - Organize content by categories with favorites filtering

### 👤 User Experience
- **Multi-User Support** - Manage multiple user profiles with quick switching
- **Favorites System** - Save favorite channels, movies, and series
- **Continue Watching** - Resume playback from where you left off
- **Watch History** - Track recently watched content
- **User Profiles** - Create, edit, and manage multiple user accounts

### 🎮 Video Player
- **Advanced Video Player** - Built with media_kit for smooth playback
- **Playback Controls** - Play, pause, seek, volume control, speed adjustment
- **Audio Tracks** - Switch between multiple audio tracks
- **Subtitle Support** - Enable/disable subtitles with multiple languages
- **Quality Selection** - Choose video quality (Auto, 1080p, 720p, 480p, 360p)
- **Auto-Rotation** - Automatic landscape mode for optimal viewing
- **Fullscreen Mode** - Immersive fullscreen playback

### 📺 TV Remote Control Support
- **Complete TV Navigation** - Full D-pad navigation with arrow keys
- **2D Grid Navigation** - Navigate content grids horizontally and vertically
- **Focus Management** - Visual focus indicators with smooth scrolling
- **Keyboard Shortcuts** - Quick actions with keyboard shortcuts
- **Auto-Scroll** - Automatic scrolling to keep focused items visible
- **Back Button Support** - Native back button navigation

### 📱 Responsive Design
- **Phone Optimization** - Compact UI with portrait orientation
- **Tablet Support** - Optimized layout for tablets
- **Android TV Ready** - Full TV remote support with LEANBACK_LAUNCHER
- **Desktop Support** - Works on Linux, Windows, and macOS
- **Web Support** - PWA-ready web application
- **Adaptive Layouts** - UI automatically adapts to screen size

### 💰 Monetization
- **AdMob Integration** - Banner ads and interstitial ads support
- **Premium Features** - Ad-free experience for premium users
- **Rewarded Ads** - Watch ads to unlock premium features
- **Revenue Optimization** - Strategic ad placement

## Platform Support

- ✅ **Android** - Phones, tablets, and Android TV
- ✅ **iOS** - iPhone and iPad
- ✅ **Web** - Progressive Web App (PWA)
- ✅ **Linux** - Desktop Linux applications
- ✅ **Windows** - Windows desktop application
- ✅ **macOS** - macOS desktop application

## Requirements

### Development Requirements
- Flutter SDK 3.5.0 or higher
- Dart SDK 3.5.0 or higher
- Android Studio or VS Code
- Xcode (for iOS builds)
- Platform-specific build tools (see Installation Guide)

### User Requirements
- **IPTV Service Subscription** - Users need an existing IPTV service subscription with Xtream Codes API access
- AdMob account (for monetization, optional)

## Installation

### Quick Start

1. **Extract the package**
   ```bash
   unzip evoflix-iptv-player-v1.0.7.zip
   cd evoflix-iptv-player-v1.0.7
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   flutter run
   ```

For detailed installation instructions, see [INSTALLATION.md](INSTALLATION.md).

## Configuration

### IPTV Service Setup

1. Launch the app
2. Enter your IPTV service credentials:
   - Server URL (e.g., `http://example.com:8080`)
   - Username
   - Password
3. Click "Login"

### AdMob Setup (Optional)

See [ADMOB_SETUP.md](ADMOB_SETUP.md) for detailed AdMob configuration.

### Customization

- **App Name**: Update `lib/core/constants/app_constants.dart`
- **App Icon**: Replace `assets/images/app_icon.png` and run `./generate_icons.sh`
- **Theme**: Update `lib/core/theme/app_theme.dart`

## Technology Stack

- **Flutter** - Cross-platform framework
- **GetX** - State management and navigation
- **Media Kit** - Cross-platform video playback
- **AdMob** - Google Mobile Ads integration
- **GetStorage** - Local data persistence
- **Dio** - HTTP client for API calls

## Project Structure

```
lib/
├── app/                    # App configuration
├── core/                   # Core utilities, theme, constants
│   ├── constants/         # App constants
│   ├── theme/             # App theme and styling
│   ├── utils/             # Utility functions
│   └── widgets/           # Reusable widgets
├── data/                   # Data layer
│   ├── models/            # Data models
│   └── services/          # API services
└── features/               # Feature modules
    ├── auth/              # Authentication
    ├── home/              # Home screen
    ├── live_tv/           # Live TV channels
    ├── movies/            # Movies (VOD)
    ├── series/            # TV Series
    ├── player/            # Video player
    ├── favorites/         # Favorites
    ├── continue_watching/ # Continue watching
    ├── settings/          # Settings
    └── user_list/         # User management
```

## Building for Production

### Android
```bash
flutter build apk --release
# Or use the provided script
./build_apk_tv.sh
```

### iOS
```bash
flutter build ios --release
```

### Web
```bash
flutter build web
```

### Linux
```bash
flutter build linux --release
```

### Windows
```bash
flutter build windows --release
```

### macOS
```bash
flutter build macos --release
```

## Documentation

- [Installation Guide](INSTALLATION.md) - Detailed installation instructions
- [AdMob Setup](ADMOB_SETUP.md) - AdMob configuration guide
- [CodeCanyon Listing](CODECANYON_LISTING.md) - Marketing information

## Support

For issues, questions, or feature requests, please refer to the documentation or contact support.

## License

This is a commercial product. Please refer to your purchase agreement for license terms.

- **Regular License** - Use for a single end product
- **Extended License** - Use for multiple end products or resale

## Changelog

### Version 1.0.7
- Initial release
- Full IPTV player functionality
- Multi-platform support
- TV remote control navigation
- AdMob integration
- Responsive design

## Credits

Built with ❤️ using Flutter

---

**EvoFlix** - Premium IPTV Player Application  
Copyright © 2024. All rights reserved.
# netiptv
