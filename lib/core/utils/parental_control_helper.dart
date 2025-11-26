import '../exports/app_exports.dart';
import '../widgets/pin_entry_dialog.dart';

class ParentalControlHelper {
  // Adult content keywords to check
  static const List<String> _adultKeywords = [
    'adult',
    'xxx',
    '18+',
    '18',
    'porn',
    'sex',
    'erotic',
    'nsfw',
    'mature',
    'explicit',
  ];

  /// Check if parental controls are enabled
  static bool isParentalControlEnabled() {
    return StorageHelper.getParentalControl();
  }

  /// Check if PIN is set
  static bool hasPin() {
    final pin = StorageHelper.getParentalPin();
    return pin != null && pin.isNotEmpty;
  }

  /// Check if content name or category contains adult keywords
  static bool _isAdultContent(String? contentName, String? categoryName) {
    if (contentName == null && categoryName == null) {
      return false;
    }

    final contentLower = (contentName ?? '').toLowerCase();
    final categoryLower = (categoryName ?? '').toLowerCase();

    for (final keyword in _adultKeywords) {
      if (contentLower.contains(keyword) || categoryLower.contains(keyword)) {
        return true;
      }
    }

    return false;
  }

  /// Get category name from categoryId
  static String? _getCategoryName(String? categoryId, String type) {
    if (categoryId == null || categoryId.isEmpty) {
      return null;
    }

    List<Map<String, dynamic>>? categories;
    switch (type) {
      case 'live':
        categories = StorageHelper.getCachedLiveCategories();
        break;
      case 'vod':
      case 'movie':
        categories = StorageHelper.getCachedVodCategories();
        break;
      case 'series':
        categories = StorageHelper.getCachedSeriesCategories();
        break;
    }

    if (categories == null) {
      return null;
    }

    try {
      final category = categories.firstWhere(
        (cat) => cat['category_id']?.toString() == categoryId,
        orElse: () => <String, dynamic>{},
      );
      return category['category_name']?.toString();
    } catch (e) {
      return null;
    }
  }

  /// Check if content is adult and should be blocked
  static bool isAdultContent({
    String? contentName,
    String? categoryId,
    String type = 'live',
  }) {
    final categoryName = _getCategoryName(categoryId, type);
    return _isAdultContent(contentName, categoryName);
  }

  /// Verify PIN asynchronously by showing dialog
  static Future<bool> verifyPin(BuildContext context) async {
    if (!isParentalControlEnabled() || !hasPin()) {
      return true; // No parental control, allow access
    }

    final verified = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PinEntryDialog(
        title: 'Parental Control',
        subtitle: 'Enter PIN to access adult content',
        isSetupMode: false,
        onPinVerified: (pin) {},
      ),
    );

    return verified == true;
  }

  /// Check if access should be blocked for specific content
  static bool shouldBlockAccess({
    String? contentName,
    String? categoryId,
    String type = 'live',
  }) {
    // Only block if parental controls are enabled AND content is adult
    if (!isParentalControlEnabled() || !hasPin()) {
      return false;
    }

    return isAdultContent(
      contentName: contentName,
      categoryId: categoryId,
      type: type,
    );
  }
}

