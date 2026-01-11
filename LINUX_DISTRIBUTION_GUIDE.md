# evoFlix Linux Distribution Guide

## ✅ Build Completed Successfully!

Your IPTV application has been successfully built for Linux (x64).

## 📦 Build Artifacts

### Location
```
/home/laradev/backup/netiptv/build/linux/x64/release/bundle/
```

### Files
- **evoflix** - Main executable
- **lib/** - Shared libraries (including media_kit libraries)
- **data/** - Application resources (assets, fonts, etc.)

### Compressed Archive
```
/home/laradev/backup/netiptv/evoflix-linux-x64.tar.gz
```

## 🚀 Distribution Options

### Option 1: Distribute the Bundle Folder
The entire `bundle` folder is portable and can be copied to any Linux system.

**Structure:**
```
bundle/
├── evoflix          # Executable
├── lib/             # Required libraries
│   ├── libflutter_linux_gtk.so
│   ├── libmedia_kit_libs_linux.so
│   └── ... (other libraries)
└── data/            # App resources
    ├── flutter_assets/
    └── icudtl.dat
```

### Option 2: Distribute the Compressed Archive
Share the `evoflix-linux-x64.tar.gz` file (easier to transfer).

**Extract command:**
```bash
tar -xzf evoflix-linux-x64.tar.gz
```

## 📋 Installation Instructions for End Users

### System Requirements
- **OS:** Linux (Ubuntu 20.04+, Fedora 35+, or equivalent)
- **Architecture:** x64 (64-bit)
- **Dependencies:**
  - GTK 3.0+
  - GStreamer (for media playback)
  - libmpv (included with media_kit)

### Install Dependencies (Ubuntu/Debian)
```bash
sudo apt update
sudo apt install -y \
    libgtk-3-0 \
    libgstreamer1.0-0 \
    gstreamer1.0-plugins-base \
    gstreamer1.0-plugins-good \
    gstreamer1.0-plugins-bad \
    gstreamer1.0-libav \
    libmpv1
```

### Install Dependencies (Fedora/RHEL)
```bash
sudo dnf install -y \
    gtk3 \
    gstreamer1 \
    gstreamer1-plugins-base \
    gstreamer1-plugins-good \
    gstreamer1-plugins-bad-free \
    mpv-libs
```

### Install Dependencies (Arch Linux)
```bash
sudo pacman -S gtk3 gstreamer gst-plugins-base gst-plugins-good gst-plugins-bad mpv
```

## 🎯 Running the Application

### Method 1: From Bundle Folder
```bash
cd bundle
./evoflix
```

### Method 2: From Extracted Archive
```bash
tar -xzf evoflix-linux-x64.tar.gz
cd bundle  # or wherever you extracted
./evoflix
```

### Method 3: Create Desktop Entry
Create `~/.local/share/applications/evoflix.desktop`:

```desktop
[Desktop Entry]
Name=evoFlix
Comment=Premium IPTV Streaming Application
Exec=/path/to/bundle/evoflix
Icon=/path/to/bundle/data/flutter_assets/assets/images/app_icon.png
Terminal=false
Type=Application
Categories=AudioVideo;Video;Player;TV;
```

Replace `/path/to/bundle/` with the actual path.

## 📦 Creating a Debian Package (.deb)

For easier distribution on Ubuntu/Debian systems:

```bash
# Install packaging tools
sudo apt install dpkg-dev

# Create package structure
mkdir -p evoflix-deb/DEBIAN
mkdir -p evoflix-deb/opt/evoflix
mkdir -p evoflix-deb/usr/share/applications
mkdir -p evoflix-deb/usr/share/icons/hicolor/256x256/apps

# Copy files
cp -r build/linux/x64/release/bundle/* evoflix-deb/opt/evoflix/

# Create control file
cat > evoflix-deb/DEBIAN/control << EOF
Package: evoflix
Version: 1.0.7
Section: video
Priority: optional
Architecture: amd64
Depends: libgtk-3-0, libgstreamer1.0-0, gstreamer1.0-plugins-base, gstreamer1.0-plugins-good, libmpv1
Maintainer: Your Name <your.email@example.com>
Description: evoFlix - Premium IPTV Streaming Application
 A cross-platform IPTV streaming application with support for
 live TV, movies, series, and more.
EOF

# Create desktop entry
cat > evoflix-deb/usr/share/applications/evoflix.desktop << EOF
[Desktop Entry]
Name=evoFlix
Comment=Premium IPTV Streaming Application
Exec=/opt/evoflix/evoflix
Icon=evoflix
Terminal=false
Type=Application
Categories=AudioVideo;Video;Player;TV;
EOF

# Build package
dpkg-deb --build evoflix-deb
mv evoflix-deb.deb evoflix_1.0.7_amd64.deb
```

## 🔧 Troubleshooting

### Issue: "Permission denied"
```bash
chmod +x evoflix
```

### Issue: Missing libraries
Check dependencies:
```bash
ldd evoflix
```

Install any missing libraries shown in the output.

### Issue: Video not playing
Ensure GStreamer plugins are installed:
```bash
gst-inspect-1.0 --version
gst-inspect-1.0 | grep -i h264
```

### Issue: Application crashes on startup
Run with debug output:
```bash
./evoflix --verbose
```

## 📊 Build Information

- **App Name:** evoFlix
- **Version:** 1.0.7+8
- **Build Type:** Release
- **Platform:** Linux x64
- **Flutter Version:** (check with `flutter --version`)
- **Video Player:** media_kit 1.2.3
- **Build Date:** 2025-12-08

## 🎨 Features Included

✅ Live TV streaming
✅ Movies & Series (VOD)
✅ EPG (Electronic Program Guide)
✅ Favorites & Recently Watched
✅ Multi-profile support
✅ Parental controls
✅ Hardware-accelerated video playback
✅ Subtitle support with styling
✅ Multiple audio tracks
✅ Picture-in-Picture mode
✅ Adaptive bitrate streaming

## 📝 Distribution Checklist

- [ ] Test on clean Linux installation
- [ ] Verify all dependencies are documented
- [ ] Test video playback with various formats
- [ ] Create installation instructions
- [ ] Package with all required libraries
- [ ] Test on different Linux distributions
- [ ] Create desktop entry for easy launch
- [ ] Add application icon
- [ ] Document system requirements
- [ ] Provide troubleshooting guide

## 🌐 Additional Platforms

To build for other platforms:

```bash
# Windows
flutter build windows --release

# macOS
flutter build macos --release

# Android
flutter build apk --release

# iOS
flutter build ios --release

# Web
flutter build web --release
```

## 📞 Support

For issues or questions:
1. Check the troubleshooting section
2. Review system requirements
3. Ensure all dependencies are installed
4. Check application logs

---

**Congratulations!** Your evoFlix IPTV application is ready for Linux distribution! 🎉
