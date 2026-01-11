import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Centralized remote control helper for TV navigation
/// Provides smooth, consistent navigation across all screens
class RemoteControlHelper {
  // Throttle state for navigation (Leading edge)
  static DateTime? _lastNavigationTime;
  static const Duration _navigationThrottle = Duration(milliseconds: 100);

  // Throttle for scrolling operations
  static DateTime? _lastScrollTime;
  static const Duration _scrollThrottle = Duration(milliseconds: 100);

  /// Execute action with throttling (immediate first execution)
  static bool throttle(VoidCallback action,
      {Duration duration = _navigationThrottle}) {
    final now = DateTime.now();
    if (_lastNavigationTime != null &&
        now.difference(_lastNavigationTime!) < duration) {
      return false; // Throttled
    }
    _lastNavigationTime = now;
    action();
    return true;
  }

  /// Handle remote navigation with throttling (better for TV)
  static bool handleNavigation({
    required RawKeyEvent event,
    required Function(LogicalKeyboardKey) onKey,
    bool debounce =
        true, // Kept parameter name for compatibility, effectively acts as throttle
  }) {
    if (event is! RawKeyDownEvent) return false;

    final key = event.logicalKey;

    if (debounce) {
      return throttle(() => onKey(key));
    } else {
      onKey(key);
      return true;
    }
  }

  /// Smooth scroll to position with throttling
  static void smoothScrollTo({
    required ScrollController controller,
    required double position,
    Duration duration = const Duration(milliseconds: 300),
    Curve curve = Curves.easeOutCubic,
    bool throttle = true,
  }) {
    if (!controller.hasClients) return;

    if (throttle) {
      final now = DateTime.now();
      if (_lastScrollTime != null &&
          now.difference(_lastScrollTime!) < _scrollThrottle) {
        return; // Skip if too soon
      }
      _lastScrollTime = now;
    }

    final clampedPosition = position.clamp(
      0.0,
      controller.position.maxScrollExtent,
    );

    controller.animateTo(
      clampedPosition,
      duration: duration,
      curve: curve,
    );
  }

  /// Scroll to item in grid/list with proper positioning
  static void scrollToItem({
    required ScrollController controller,
    required int index,
    required int itemsPerRow,
    required double itemHeight,
    required double itemWidth,
    required double spacing,
    required double padding,
    bool isHorizontal = false,
  }) {
    if (!controller.hasClients) return;

    if (isHorizontal) {
      final row = index ~/ itemsPerRow;
      final position = (row * (itemWidth + spacing)) - padding;
      smoothScrollTo(
        controller: controller,
        position: position,
        duration: const Duration(milliseconds: 250),
      );
    } else {
      final row = index ~/ itemsPerRow;
      final position = (row * (itemHeight + spacing)) - padding;
      smoothScrollTo(
        controller: controller,
        position: position,
        duration: const Duration(milliseconds: 250),
      );
    }
  }

  /// Get focus scale for focused items (smooth animation)
  static double getFocusScale(bool isFocused, {double scale = 1.05}) {
    return isFocused ? scale : 1.0;
  }

  /// Get focus border width
  static double getFocusBorderWidth(bool isFocused, {double width = 2.5}) {
    return isFocused ? width : 0.0;
  }

  /// Get focus shadow
  static List<BoxShadow> getFocusShadow(bool isFocused, Color color) {
    if (!isFocused) return [];

    return [
      BoxShadow(
        color: color.withValues(alpha: 0.5),
        blurRadius: 20,
        spreadRadius: 3,
      ),
      BoxShadow(
        color: color.withValues(alpha: 0.3),
        blurRadius: 40,
        spreadRadius: 5,
      ),
    ];
  }

  /// Navigate in grid (up, down, left, right)
  static int? navigateGrid({
    required LogicalKeyboardKey key,
    required int currentIndex,
    required int totalItems,
    required int columns,
    int? minIndex,
    int? maxIndex,
  }) {
    final effectiveMin = minIndex ?? 0;
    final effectiveMax = maxIndex ?? (totalItems - 1);

    switch (key) {
      case LogicalKeyboardKey.arrowUp:
        final newIndex = currentIndex - columns;
        if (newIndex >= effectiveMin) {
          return newIndex;
        } else if (currentIndex > effectiveMin) {
          return effectiveMin;
        }
        return null; // Can't go up, return null to indicate should move to another area

      case LogicalKeyboardKey.arrowDown:
        final newIndex = currentIndex + columns;
        if (newIndex <= effectiveMax) {
          return newIndex;
        } else if (currentIndex < effectiveMax) {
          return effectiveMax;
        }
        return null; // Can't go down

      case LogicalKeyboardKey.arrowLeft:
        if (currentIndex > effectiveMin) {
          return currentIndex - 1;
        }
        return null; // Can't go left

      case LogicalKeyboardKey.arrowRight:
        if (currentIndex < effectiveMax) {
          return currentIndex + 1;
        }
        return null; // Can't go right

      default:
        return null;
    }
  }

  /// Check if key is a navigation key
  static bool isNavigationKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight;
  }

  /// Check if key is a selection key
  static bool isSelectionKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.mediaPlayPause;
  }

  /// Check if key is a back key
  static bool isBackKey(LogicalKeyboardKey key) {
    return key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.goBack;
  }

  /// Dispose throttle state
  static void dispose() {
    _lastNavigationTime = null;
    _lastScrollTime = null;
  }
}
