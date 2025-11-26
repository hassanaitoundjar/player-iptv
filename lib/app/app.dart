import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:get_storage/get_storage.dart';
import '../core/theme/app_theme.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/storage_helper.dart';
import '../features/splash/presentation/pages/splash_screen.dart';
import '../features/menu/presentation/pages/menu_screen.dart';
import '../features/auth/presentation/pages/login_screen.dart';
import '../features/user_list/presentation/pages/user_list_screen.dart';
import '../features/home/presentation/pages/home_screen.dart';
import '../features/live_tv/presentation/pages/live_tv_screen.dart';
import '../features/movies/presentation/pages/movies_screen.dart';
import '../features/movies/presentation/pages/movie_details_screen.dart';
import '../features/series/presentation/pages/series_screen.dart';
import '../features/series/presentation/pages/series_episodes_screen.dart';
import '../features/player/presentation/pages/video_player_screen.dart';
import '../features/settings/presentation/pages/settings_screen.dart';
import '../features/settings/presentation/pages/category_management_screen.dart';
import '../features/favorites/presentation/pages/favorites_screen.dart';
import '../features/continue_watching/presentation/pages/continue_watching_screen.dart';
import '../features/live_tv/presentation/pages/epg_timeline_screen.dart';
import '../features/onboarding/presentation/pages/onboarding_screen.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Initialize GetStorage
    GetStorage.init();
    
    // Set system UI overlay style
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.black,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    return ResponsiveSizer(
      builder: (context, orientation, screenType) {
        // Get saved language or default to English
        final savedLanguage = StorageHelper.getLanguage();
        final locale = Locale(savedLanguage);
        
        return GetMaterialApp(
          debugShowCheckedModeBanner: false,
          title: '${AppConstants.appName} - Premium IPTV',
          theme: AppTheme.darkTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          locale: locale,
          fallbackLocale: const Locale('en'),
          initialRoute: '/splash',
          getPages: [
            GetPage(name: '/splash', page: () => const SplashScreen()),
            GetPage(name: '/onboarding', page: () => const OnboardingScreen()),
            GetPage(name: '/menu', page: () => const MenuScreen()),
            GetPage(name: '/login', page: () => const LoginScreen()),
            GetPage(name: '/user-list', page: () => const UserListScreen()),
            GetPage(name: '/home', page: () => const HomeScreen()),
            GetPage(name: '/live-tv', page: () => const LiveTVScreen()),
            GetPage(name: '/movies', page: () => const MoviesScreen()),
            GetPage(name: '/movie-details', page: () => const MovieDetailsScreen()),
            GetPage(name: '/series', page: () => const SeriesScreen()),
            GetPage(name: '/series-episodes', page: () => const SeriesEpisodesScreen()),
            GetPage(name: '/player', page: () => const VideoPlayerScreen()),
            GetPage(name: '/settings', page: () => const SettingsScreen()),
            GetPage(name: '/category-management', page: () => const CategoryManagementScreen()),
            GetPage(name: '/favorites', page: () => const FavoritesScreen()),
            GetPage(name: '/continue-watching', page: () => const ContinueWatchingScreen()),
            GetPage(
              name: '/epg-timeline',
              page: () {
                final args = Get.arguments as Map<String, dynamic>?;
                return EpgTimelineScreen(
                  channels: args?['channels'] ?? [],
                  selectedChannel: args?['selectedChannel'],
                );
              },
            ),
          ],
        );
      },
    );
  }
}

