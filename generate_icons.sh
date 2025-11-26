#!/bin/bash

# Script to generate app launcher icons
# Make sure you have placed your icon at: assets/images/app_icon.png

echo "🚀 Generating app launcher icons for EvoFlix..."

# Check if icon file exists
if [ ! -f "assets/images/app_icon.png" ]; then
    echo "❌ Error: Icon file not found at assets/images/app_icon.png"
    echo ""
    echo "Please create an icon image with:"
    echo "  - Format: PNG"
    echo "  - Size: 1024x1024 pixels (or larger)"
    echo "  - Location: assets/images/app_icon.png"
    echo ""
    echo "You can create an icon using:"
    echo "  - Online tools: https://www.canva.com, https://www.figma.com"
    echo "  - Design software: GIMP, Photoshop, Illustrator"
    echo "  - AI tools: DALL-E, Midjourney, Stable Diffusion"
    exit 1
fi

# Get dependencies
echo "📦 Getting Flutter dependencies..."
flutter pub get

# Generate icons
echo "🎨 Generating icons for all platforms..."
flutter pub run flutter_launcher_icons

if [ $? -eq 0 ]; then
    echo "✅ Icons generated successfully!"
    echo ""
    echo "Icons have been generated for:"
    echo "  - Android (including adaptive icons)"
    echo "  - iOS"
    echo "  - Web"
    echo "  - Windows"
    echo "  - macOS"
    echo "  - Linux"
    echo ""
    echo "You can now build your app with the new icons!"
else
    echo "❌ Error generating icons. Please check the error messages above."
    exit 1
fi

