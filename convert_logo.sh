#!/bin/bash

# Script to convert SVG logo to PNG for app icon

echo "🎨 Converting SVG logo to PNG..."

# Check which conversion tool is available
if command -v magick &> /dev/null; then
    echo "Using ImageMagick (magick)..."
    magick -background none -resize 1024x1024 assets/images/logo_design.svg assets/images/app_icon.png
elif command -v convert &> /dev/null; then
    echo "Using ImageMagick (convert)..."
    convert -background none -resize 1024x1024 assets/images/logo_design.svg assets/images/app_icon.png
elif command -v inkscape &> /dev/null; then
    echo "Using Inkscape..."
    inkscape assets/images/logo_design.svg --export-filename=assets/images/app_icon.png --export-width=1024 --export-height=1024
else
    echo "❌ No conversion tool found!"
    echo ""
    echo "Please install one of:"
    echo "  - ImageMagick: sudo apt install imagemagick (Linux) or brew install imagemagick (macOS)"
    echo "  - Inkscape: sudo apt install inkscape (Linux) or brew install inkscape (macOS)"
    echo ""
    echo "Or use an online converter:"
    echo "  https://cloudconvert.com/svg-to-png"
    echo "  Upload: assets/images/logo_design.svg"
    echo "  Set size: 1024x1024"
    echo "  Download as: assets/images/app_icon.png"
    exit 1
fi

if [ -f "assets/images/app_icon.png" ]; then
    echo "✅ PNG created successfully!"
    echo "📁 Location: assets/images/app_icon.png"
    echo "📊 File size:"
    ls -lh assets/images/app_icon.png
    echo ""
    echo "🚀 Now run: ./generate_icons.sh"
else
    echo "❌ Failed to create PNG. Please check the error messages above."
    exit 1
fi

