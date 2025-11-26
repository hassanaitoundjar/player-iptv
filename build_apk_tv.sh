#!/bin/bash

# Script to build Android TV APK for EvoFlix
# This builds a release APK optimized for Android TV devices

echo "📱 Building Android TV APK for EvoFlix..."
echo ""

# Clean previous builds
echo "🧹 Cleaning previous builds..."
flutter clean

# Get dependencies
echo "📦 Getting dependencies..."
flutter pub get

# Build the APK
echo "🔨 Building release APK..."
flutter build apk --release

if [ $? -eq 0 ]; then
    echo ""
    echo "✅ APK built successfully!"
    echo ""
    echo "📁 APK location:"
    echo "   build/app/outputs/flutter-apk/app-release.apk"
    echo ""
    echo "📱 To install on Android TV:"
    echo "   1. Transfer the APK to your Android TV device"
    echo "   2. Use a file manager or ADB to install:"
    echo "      adb install build/app/outputs/flutter-apk/app-release.apk"
    echo ""
    echo "📊 APK Info:"
    ls -lh build/app/outputs/flutter-apk/app-release.apk 2>/dev/null || echo "   APK file not found in expected location"
    echo ""
else
    echo ""
    echo "❌ Build failed. Please check the error messages above."
    exit 1
fi

