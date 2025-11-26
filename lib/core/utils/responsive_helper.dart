import 'package:flutter/material.dart';

/// Centralized responsive design helper
/// Provides consistent breakpoints and device detection across the app
class ResponsiveHelper {
  /// Breakpoints
  static const double phoneBreakpoint = 600;
  static const double tabletBreakpoint = 900;
  static const double laptopBreakpoint = 1200;
  static const double tvBreakpoint = 1920;

  /// Get device type based on screen size
  static AppDeviceType getDeviceType(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final shortestSide = size.shortestSide;
    final longestSide = size.longestSide;

    if (shortestSide < phoneBreakpoint) {
      return AppDeviceType.phone;
    } else if (shortestSide < tabletBreakpoint) {
      return AppDeviceType.tablet;
    } else if (shortestSide < laptopBreakpoint) {
      return AppDeviceType.laptop;
    } else if (longestSide >= tvBreakpoint) {
      return AppDeviceType.tv;
    } else {
      return AppDeviceType.laptop; // Default for large screens
    }
  }

  /// Check if device is phone
  static bool isPhone(BuildContext context) {
    return MediaQuery.of(context).size.shortestSide < phoneBreakpoint;
  }

  /// Check if device is tablet
  static bool isTablet(BuildContext context) {
    final shortestSide = MediaQuery.of(context).size.shortestSide;
    return shortestSide >= phoneBreakpoint && shortestSide < tabletBreakpoint;
  }

  /// Check if device is laptop
  static bool isLaptop(BuildContext context) {
    final shortestSide = MediaQuery.of(context).size.shortestSide;
    return shortestSide >= tabletBreakpoint && shortestSide < laptopBreakpoint;
  }

  /// Check if device is TV
  static bool isTV(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return size.longestSide >= tvBreakpoint;
  }

  /// Check if device is large screen (tablet, laptop, or TV)
  static bool isLargeScreen(BuildContext context) {
    return !isPhone(context);
  }

  /// Get responsive value based on device type
  static T getValue<T>({
    required BuildContext context,
    required T phone,
    T? tablet,
    T? laptop,
    T? tv,
  }) {
    final deviceType = getDeviceType(context);
    
    switch (deviceType) {
      case AppDeviceType.phone:
        return phone;
      case AppDeviceType.tablet:
        return tablet ?? phone;
      case AppDeviceType.laptop:
        return laptop ?? tablet ?? phone;
      case AppDeviceType.tv:
        return tv ?? laptop ?? tablet ?? phone;
    }
  }

  /// Get responsive padding
  static EdgeInsets getPadding(BuildContext context) {
    return getValue<EdgeInsets>(
      context: context,
      phone: const EdgeInsets.all(12.0),
      tablet: const EdgeInsets.all(16.0),
      laptop: const EdgeInsets.all(20.0),
      tv: const EdgeInsets.all(24.0),
    );
  }

  /// Get responsive horizontal padding
  static double getHorizontalPadding(BuildContext context) {
    return getValue<double>(
      context: context,
      phone: 12.0,
      tablet: 16.0,
      laptop: 20.0,
      tv: 24.0,
    );
  }

  /// Get responsive vertical padding
  static double getVerticalPadding(BuildContext context) {
    return getValue<double>(
      context: context,
      phone: 12.0,
      tablet: 16.0,
      laptop: 20.0,
      tv: 24.0,
    );
  }

  /// Get responsive font size
  static double getFontSize(BuildContext context, {
    required double phone,
    double? tablet,
    double? laptop,
    double? tv,
  }) {
    return getValue<double>(
      context: context,
      phone: phone,
      tablet: tablet ?? phone * 1.2,
      laptop: laptop ?? tablet ?? phone * 1.4,
      tv: tv ?? laptop ?? tablet ?? phone * 1.6,
    );
  }

  /// Get responsive icon size
  static double getIconSize(BuildContext context, {
    required double phone,
    double? tablet,
    double? laptop,
    double? tv,
  }) {
    return getValue<double>(
      context: context,
      phone: phone,
      tablet: tablet ?? phone * 1.2,
      laptop: laptop ?? tablet ?? phone * 1.4,
      tv: tv ?? laptop ?? tablet ?? phone * 1.6,
    );
  }

  /// Get grid columns based on device type
  static int getGridColumns(BuildContext context, {
    required int phone,
    int? tablet,
    int? laptop,
    int? tv,
  }) {
    return getValue<int>(
      context: context,
      phone: phone,
      tablet: tablet ?? phone + 1,
      laptop: laptop ?? tablet ?? phone + 2,
      tv: tv ?? laptop ?? tablet ?? phone + 3,
    );
  }

  /// Get card width based on device type
  static double getCardWidth(BuildContext context, {
    required double phone,
    double? tablet,
    double? laptop,
    double? tv,
  }) {
    return getValue<double>(
      context: context,
      phone: phone,
      tablet: tablet ?? phone * 1.2,
      laptop: laptop ?? tablet ?? phone * 1.4,
      tv: tv ?? laptop ?? tablet ?? phone * 1.6,
    );
  }

  /// Get spacing based on device type
  static double getSpacing(BuildContext context, {
    required double phone,
    double? tablet,
    double? laptop,
    double? tv,
  }) {
    return getValue<double>(
      context: context,
      phone: phone,
      tablet: tablet ?? phone * 1.2,
      laptop: laptop ?? tablet ?? phone * 1.4,
      tv: tv ?? laptop ?? tablet ?? phone * 1.6,
    );
  }

  /// Check if in portrait orientation
  static bool isPortrait(BuildContext context) {
    return MediaQuery.of(context).orientation == Orientation.portrait;
  }

  /// Check if in landscape orientation
  static bool isLandscape(BuildContext context) {
    return MediaQuery.of(context).orientation == Orientation.landscape;
  }

  /// Get screen width
  static double getWidth(BuildContext context) {
    return MediaQuery.of(context).size.width;
  }

  /// Get screen height
  static double getHeight(BuildContext context) {
    return MediaQuery.of(context).size.height;
  }

  /// Get shortest side
  static double getShortestSide(BuildContext context) {
    return MediaQuery.of(context).size.shortestSide;
  }

  /// Get longest side
  static double getLongestSide(BuildContext context) {
    return MediaQuery.of(context).size.longestSide;
  }
}

enum AppDeviceType {
  phone,
  tablet,
  laptop,
  tv,
}

