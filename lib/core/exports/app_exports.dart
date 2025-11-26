// Core Flutter & Material
export 'package:flutter/material.dart';
export 'package:flutter/services.dart';
export 'package:flutter/foundation.dart' show kIsWeb;

// GetX for state management and navigation
export 'package:get/get.dart';

// UI Components
export 'package:font_awesome_flutter/font_awesome_flutter.dart';
export 'package:cached_network_image/cached_network_image.dart';
export 'package:loading_animation_widget/loading_animation_widget.dart';
export 'package:responsive_sizer/responsive_sizer.dart' hide ScreenType, DeviceType;
export 'package:google_fonts/google_fonts.dart';
export 'package:awesome_snackbar_content/awesome_snackbar_content.dart';

// Dart
export 'dart:async';
export 'dart:io' show Platform;
// Export ImageFilter from dart:ui (needed for BackdropFilter)
export 'dart:ui' show ImageFilter;

// Core App Files
export '../theme/app_theme.dart';
export '../constants/app_constants.dart';
export '../constants/ad_constants.dart';
export '../utils/storage_helper.dart';
export '../utils/user_profile_helper.dart';
export '../utils/connection_helper.dart';
export '../utils/responsive_helper.dart';
export '../utils/remote_control_helper.dart';
export '../services/admob_service.dart';

// Core Widgets
export '../widgets/app_top_bar.dart';
export '../widgets/app_loading_state.dart';
export '../widgets/app_empty_state.dart';
export '../widgets/app_no_results_state.dart';
export '../widgets/app_category_filter.dart';
export '../widgets/app_banner_ad.dart';

// Data Models
export '../../data/models/live_channel_model.dart';
export '../../data/models/vod_model.dart';
export '../../data/models/series_model.dart';
export '../../data/models/vod_info_model.dart';
export '../../data/models/series_info_model.dart';
export '../../data/models/user_profile_model.dart';
export '../../data/models/category_model.dart';

// Services
export '../../data/services/api_service.dart';