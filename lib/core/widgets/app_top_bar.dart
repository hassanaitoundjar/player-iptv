import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../utils/user_profile_helper.dart';
import '../theme/app_theme.dart';

class AppTopBar extends StatelessWidget {
  final String title;
  final TextEditingController? searchController;
  final String? searchHint;
  final Function(String)? onSearchChanged;
  final VoidCallback? onRefresh;
  final VoidCallback? onEpg;
  final bool showSearch;
  final bool showRefresh;
  final bool showEpg;
  final FocusNode? searchFocusNode;
  final bool showBackButton;
  final VoidCallback? onBack;

  const AppTopBar({
    super.key,
    required this.title,
    this.searchController,
    this.searchHint,
    this.onSearchChanged,
    this.onRefresh,
    this.onEpg,
    this.showSearch = true,
    this.showRefresh = true,
    this.showEpg = false,
    this.searchFocusNode,
    this.showBackButton = false,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final profile = UserProfileHelper.getActiveProfile();
    final userName = profile?.displayName ?? 'User';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
      decoration: BoxDecoration(
        color: AppTheme.backgroundDark.withValues(alpha: 0.95),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.05),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Back Button
          if (showBackButton) ...[
            InkWell(
              onTap: onBack ?? () => Get.back(),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  FontAwesomeIcons.arrowLeft,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 15),
          ],

          // Title
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),

          // Search Bar
          if (showSearch && searchController != null) ...[
            const SizedBox(width: 30),
            Expanded(
              child: Container(
                height: 45,
                constraints: const BoxConstraints(maxWidth: 500),
                child: TextField(
                  controller: searchController,
                  focusNode: searchFocusNode,
                  onChanged: onSearchChanged,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: searchHint ?? 'Search...',
                    hintStyle:
                        TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                    prefixIcon: Icon(
                      FontAwesomeIcons.magnifyingGlass,
                      color: Colors.white.withValues(alpha: 0.6),
                      size: 16,
                    ),
                    suffixIcon: searchController!.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(FontAwesomeIcons.xmark, size: 16),
                            onPressed: () {
                              searchController!.clear();
                              if (onSearchChanged != null) {
                                onSearchChanged!('');
                              }
                            },
                            color: Colors.white.withValues(alpha: 0.6),
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.05),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(25),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 12),
                  ),
                ),
              ),
            ),
          ],

          const Spacer(),

          // EPG Timeline Button
          if (showEpg && onEpg != null)
            IconButton(
              onPressed: onEpg,
              icon: const Icon(
                FontAwesomeIcons.calendarDays,
                color: Colors.white,
                size: 18,
              ),
              tooltip: 'EPG Timeline',
            ),

          if (showEpg && onEpg != null) const SizedBox(width: 8),

          // Refresh Button
          if (showRefresh && onRefresh != null)
            IconButton(
              onPressed: onRefresh,
              icon: const Icon(
                FontAwesomeIcons.arrowsRotate,
                color: Colors.white,
                size: 18,
              ),
              tooltip: 'Refresh',
            ),

          if (showRefresh && onRefresh != null) const SizedBox(width: 8),

          // Settings Button
          IconButton(
            onPressed: () => Get.toNamed('/settings'),
            icon: const Icon(
              FontAwesomeIcons.gear,
              color: Colors.white,
              size: 18,
            ),
            tooltip: 'Settings',
          ),

          const SizedBox(width: 16),

          // User Profile
          InkWell(
            onTap: () => Get.toNamed('/user-list'),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AppTheme.primaryGreen,
                  child: Text(
                    userName[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  userName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  FontAwesomeIcons.chevronDown,
                  color: Colors.white.withValues(alpha: 0.6),
                  size: 12,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
