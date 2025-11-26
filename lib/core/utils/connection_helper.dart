class ConnectionHelper {
  /// Check if error is a connection error
  static bool isConnectionError(dynamic error) {
    final errorStr = error.toString().toLowerCase();
    return errorStr.contains('connection refused') ||
        errorStr.contains('socketexception') ||
        errorStr.contains('connection error') ||
        errorStr.contains('connection timeout') ||
        errorStr.contains('network is unreachable') ||
        errorStr.contains('no internet connection');
  }
  
  /// Get user-friendly error message
  static String getErrorMessage(dynamic error) {
    final errorStr = error.toString().toLowerCase();
    
    if (errorStr.contains('connection refused')) {
      return 'Server is unreachable. Please check your internet connection and server URL.';
    } else if (errorStr.contains('connection timeout')) {
      return 'Connection timed out. The server may be slow or unreachable.';
    } else if (errorStr.contains('network is unreachable')) {
      return 'No internet connection. Please check your network settings.';
    } else if (errorStr.contains('502')) {
      return 'Server is temporarily unavailable. Please try again.';
    } else if (errorStr.contains('503')) {
      return 'Server is busy. Please try again in a moment.';
    } else if (errorStr.contains('504')) {
      return 'Server took too long to respond. Please try again.';
    } else if (errorStr.contains('401') || errorStr.contains('unauthorized')) {
      return 'Authentication failed. Please check your credentials.';
    } else if (errorStr.contains('404')) {
      return 'Server endpoint not found. Please check your server URL.';
    } else {
      return 'Failed to connect to server. Please try again.';
    }
  }
  
  /// Check if error is retryable
  static bool isRetryableError(dynamic error) {
    final errorStr = error.toString().toLowerCase();
    return isConnectionError(error) ||
        errorStr.contains('502') ||
        errorStr.contains('503') ||
        errorStr.contains('504') ||
        errorStr.contains('timeout');
  }
}

