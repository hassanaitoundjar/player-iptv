import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/user_profile_helper.dart';
import '../../../../core/utils/storage_helper.dart';
import '../../../../data/models/user_profile_model.dart';
import 'dart:ui';

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  List<UserProfileModel> _profiles = [];
  List<UserProfileModel> _filteredProfiles = [];
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;

  // Focus nodes for TV remote navigation
  final FocusNode _searchFocus = FocusNode();
  final FocusNode _backButtonFocus = FocusNode();
  final FocusNode _addButtonFocus = FocusNode();
  final Map<int, FocusNode> _profileFocusNodes = {};
  final Map<int, FocusNode> _deleteButtonFocusNodes = {};
  final FocusNode _keyboardListenerFocus = FocusNode();

  int _focusedIndex =
      -1; // -1 = none, 0 = search, 1+ = profiles, -2 = back, -3 = add
  int? _focusedProfileIndex; // Track which profile has focus for delete action

  @override
  void initState() {
    super.initState();

    // Force portrait orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    // Add focus listeners
    _searchFocus.addListener(_onFocusChange);
    _backButtonFocus.addListener(_onFocusChange);
    _addButtonFocus.addListener(_onFocusChange);

    _loadProfiles();

    // Request focus on search bar after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchFocus.requestFocus();
      setState(() => _focusedIndex = 0);
    });
  }

  void _onFocusChange() {
    if (_searchFocus.hasFocus) {
      setState(() {
        _focusedIndex = 0;
        _focusedProfileIndex = null;
      });
    } else if (_backButtonFocus.hasFocus) {
      setState(() {
        _focusedIndex = -2;
        _focusedProfileIndex = null;
      });
    } else if (_addButtonFocus.hasFocus) {
      setState(() {
        _focusedIndex = -3;
        _focusedProfileIndex = null;
      });
    } else {
      // Check profile focus nodes
      for (var entry in _profileFocusNodes.entries) {
        if (entry.value.hasFocus) {
          setState(() {
            _focusedIndex = entry.key + 1;
            _focusedProfileIndex = entry.key;
          });
          break;
        }
      }
      // Check delete button focus nodes
      for (var entry in _deleteButtonFocusNodes.entries) {
        if (entry.value.hasFocus) {
          setState(() {
            _focusedIndex = entry.key + 1;
            _focusedProfileIndex = entry.key;
          });
          break;
        }
      }
    }
  }

  FocusNode _getProfileFocusNode(int index) {
    if (!_profileFocusNodes.containsKey(index)) {
      _profileFocusNodes[index] = FocusNode();
      _profileFocusNodes[index]!.addListener(_onFocusChange);
    }
    return _profileFocusNodes[index]!;
  }

  FocusNode _getDeleteButtonFocusNode(int index) {
    if (!_deleteButtonFocusNodes.containsKey(index)) {
      _deleteButtonFocusNodes[index] = FocusNode();
      _deleteButtonFocusNodes[index]!.addListener(_onFocusChange);
    }
    return _deleteButtonFocusNodes[index]!;
  }

  @override
  void dispose() {
    _searchController.dispose();

    // Remove focus listeners
    _searchFocus.removeListener(_onFocusChange);
    _backButtonFocus.removeListener(_onFocusChange);
    _addButtonFocus.removeListener(_onFocusChange);
    for (var node in _profileFocusNodes.values) {
      node.removeListener(_onFocusChange);
      node.dispose();
    }
    for (var node in _deleteButtonFocusNodes.values) {
      node.removeListener(_onFocusChange);
      node.dispose();
    }

    // Dispose focus nodes
    _searchFocus.dispose();
    _backButtonFocus.dispose();
    _addButtonFocus.dispose();
    _keyboardListenerFocus.dispose();

    // Restore orientation
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  // Handle TV remote key events
  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      // Handle D-Pad navigation
      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        _moveFocusDown();
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        _moveFocusUp();
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
        _moveFocusLeft();
        return KeyEventResult.handled;
      } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
        _moveFocusRight();
        return KeyEventResult.handled;
      }
      // Handle Enter/Select button
      else if (event.logicalKey == LogicalKeyboardKey.select ||
          event.logicalKey == LogicalKeyboardKey.enter) {
        _handleSelection();
        return KeyEventResult.handled;
      }
      // Handle Back button
      else if (event.logicalKey == LogicalKeyboardKey.escape ||
          event.logicalKey == LogicalKeyboardKey.goBack) {
        if (_backButtonFocus.hasFocus) {
          Get.back();
        } else {
          _backButtonFocus.requestFocus();
        }
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _moveFocusLeft() {
    setState(() {
      if (_focusedIndex == 0) {
        // From search, go to back button
        _focusedIndex = -2;
        _backButtonFocus.requestFocus();
      } else if (_focusedIndex > 0 &&
          _focusedIndex <= _filteredProfiles.length) {
        // From profile, check if it has delete button and move to it
        final profileIndex = _focusedIndex - 1;
        if (profileIndex < _filteredProfiles.length) {
          final profile = _filteredProfiles[profileIndex];
          if (!profile.isActive &&
              _deleteButtonFocusNodes.containsKey(profileIndex)) {
            _getDeleteButtonFocusNode(profileIndex).requestFocus();
          }
        }
      }
    });
  }

  void _moveFocusRight() {
    setState(() {
      if (_focusedIndex == -2) {
        // From back button, go to search
        _focusedIndex = 0;
        _searchFocus.requestFocus();
      } else if (_focusedIndex > 0 &&
          _focusedIndex <= _filteredProfiles.length) {
        // From delete button, go back to profile
        final profileIndex = _focusedIndex - 1;
        if (profileIndex < _filteredProfiles.length) {
          _getProfileFocusNode(profileIndex).requestFocus();
        }
      }
    });
  }

  void _moveFocusDown() {
    setState(() {
      if (_focusedIndex == -1 || _focusedIndex == 0) {
        // From search or none, go to first profile
        if (_filteredProfiles.isNotEmpty) {
          _focusedIndex = 1;
          _getProfileFocusNode(0).requestFocus();
        } else {
          // No profiles, go to add button
          _focusedIndex = -3;
          _addButtonFocus.requestFocus();
        }
      } else if (_focusedIndex > 0 &&
          _focusedIndex < _filteredProfiles.length) {
        // Move to next profile
        _focusedIndex++;
        _getProfileFocusNode(_focusedIndex - 1).requestFocus();
      } else if (_focusedIndex == _filteredProfiles.length) {
        // From last profile, go to add button
        _focusedIndex = -3;
        _addButtonFocus.requestFocus();
      }
      // If on add button, stay there
    });
  }

  void _moveFocusUp() {
    setState(() {
      if (_focusedIndex == -3) {
        // From add button, go to last profile or search
        if (_filteredProfiles.isNotEmpty) {
          _focusedIndex = _filteredProfiles.length;
          _getProfileFocusNode(_focusedIndex - 1).requestFocus();
        } else {
          _focusedIndex = 0;
          _searchFocus.requestFocus();
        }
      } else if (_focusedIndex > 1) {
        // Move to previous profile
        _focusedIndex--;
        _getProfileFocusNode(_focusedIndex - 1).requestFocus();
      } else if (_focusedIndex == 1) {
        // From first profile, go to search
        _focusedIndex = 0;
        _searchFocus.requestFocus();
      }
    });
  }

  void _handleSelection() {
    if (_focusedIndex == 0) {
      // Search field - already focused, do nothing
      return;
    } else if (_focusedIndex == -2) {
      // Back button
      Get.back();
    } else if (_focusedIndex > 0 && _focusedIndex <= _filteredProfiles.length) {
      // Check if delete button is focused
      if (_focusedProfileIndex != null &&
          _deleteButtonFocusNodes.containsKey(_focusedProfileIndex) &&
          _deleteButtonFocusNodes[_focusedProfileIndex]!.hasFocus) {
        // Delete button is focused
        final profile = _filteredProfiles[_focusedProfileIndex!];
        _deleteProfile(profile);
      } else {
        // Profile card is focused - select profile
        final profile = _filteredProfiles[_focusedIndex - 1];
        _selectProfile(profile);
      }
    } else if (_focusedIndex == -3) {
      // Add button
      Get.offAllNamed('/menu');
    }
  }

  void _loadProfiles() {
    setState(() {
      _isLoading = true;
    });

    Future.delayed(const Duration(milliseconds: 300), () {
      setState(() {
        _profiles = UserProfileHelper.getSortedProfiles();
        _filteredProfiles = _profiles;
        _isLoading = false;

        // Clean up focus nodes for profiles that no longer exist
        _cleanupFocusNodes();
      });
    });
  }

  void _searchProfiles(String query) {
    setState(() {
      _filteredProfiles = UserProfileHelper.searchProfiles(query);

      // Clean up focus nodes for profiles that no longer exist
      _cleanupFocusNodes();
    });
  }

  void _cleanupFocusNodes() {
    // Remove focus nodes for indices that are beyond the current list length
    final profileKeysToRemove = <int>[];
    for (var key in _profileFocusNodes.keys) {
      if (key >= _filteredProfiles.length) {
        profileKeysToRemove.add(key);
      }
    }
    for (var key in profileKeysToRemove) {
      _profileFocusNodes[key]?.removeListener(_onFocusChange);
      _profileFocusNodes[key]?.dispose();
      _profileFocusNodes.remove(key);
    }

    final deleteKeysToRemove = <int>[];
    for (var key in _deleteButtonFocusNodes.keys) {
      if (key >= _filteredProfiles.length) {
        deleteKeysToRemove.add(key);
      }
    }
    for (var key in deleteKeysToRemove) {
      _deleteButtonFocusNodes[key]?.removeListener(_onFocusChange);
      _deleteButtonFocusNodes[key]?.dispose();
      _deleteButtonFocusNodes.remove(key);
    }
  }

  Future<void> _selectProfile(UserProfileModel profile) async {
    // Set as active profile
    await UserProfileHelper.setActiveProfile(profile.id);

    // Save to storage
    await StorageHelper.saveUserCredentials(
      serverUrl: profile.serverUrl,
      username: profile.username,
      password: profile.password,
    );
    await StorageHelper.setLoggedIn(true);

    _showSnackBar(
      title: 'Success!',
      message: 'Switched to ${profile.displayName}',
      contentType: ContentType.success,
    );

    // Navigate to home or setup
    if (!StorageHelper.isFirstTimeSetupDone()) {
      Get.offAllNamed('/category-management',
          arguments: {'isFirstTimeSetup': true});
    } else {
      Get.offAllNamed('/home');
    }
  }

  Future<void> _deleteProfile(UserProfileModel profile) async {
    final confirmed = await _showDeleteConfirmation(profile);
    if (confirmed == true) {
      await UserProfileHelper.deleteProfile(profile.id);
      _loadProfiles();

      _showSnackBar(
        title: 'Deleted',
        message: '${profile.displayName} has been removed',
        contentType: ContentType.help,
      );
    }
  }

  Future<bool?> _showDeleteConfirmation(UserProfileModel profile) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete Profile',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          'Are you sure you want to delete "${profile.displayName}"?',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
            ),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showSnackBar({
    required String title,
    required String message,
    required ContentType contentType,
  }) {
    final snackBar = SnackBar(
      elevation: 0,
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      content: AwesomeSnackbarContent(
        title: title,
        message: message,
        contentType: contentType,
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLargeScreen = screenWidth > 900;
    final isTablet = screenWidth > 600 && screenWidth <= 900;
    final isMobile = screenWidth <= 600;

    return KeyboardListener(
      focusNode: _keyboardListenerFocus,
      onKeyEvent: (event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            _moveFocusDown();
          } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            _moveFocusUp();
          } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            _moveFocusLeft();
          } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            _moveFocusRight();
          } else if (event.logicalKey == LogicalKeyboardKey.select ||
              event.logicalKey == LogicalKeyboardKey.enter) {
            _handleSelection();
          } else if (event.logicalKey == LogicalKeyboardKey.escape ||
              event.logicalKey == LogicalKeyboardKey.goBack) {
            if (_backButtonFocus.hasFocus) {
              Get.back();
            } else {
              _backButtonFocus.requestFocus();
            }
          }
        }
      },
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.backgroundDark,
                AppTheme.surfaceDark,
                AppTheme.backgroundDark,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
          child: Stack(
            children: [
              // Animated background
              _buildAnimatedBackground(),

              SafeArea(
                child: Column(
                  children: [
                    _buildAppBar(isMobile, isTablet, isLargeScreen),
                    _buildSearchBar(isMobile, isTablet, isLargeScreen),
                    Expanded(
                      child: _isLoading
                          ? Center(
                              child: CircularProgressIndicator(
                                color: AppTheme.primaryGreen,
                              ),
                            )
                          : _filteredProfiles.isEmpty
                              ? _buildEmptyState(
                                  isMobile, isTablet, isLargeScreen)
                              : _buildProfilesList(
                                  isMobile, isTablet, isLargeScreen),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        floatingActionButton:
            _buildAddButton(isMobile, isTablet, isLargeScreen),
      ),
    );
  }

  Widget _buildAnimatedBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topRight,
          radius: 1.5,
          colors: [
            AppTheme.primaryGreen.withValues(alpha: 0.05),
            Colors.transparent,
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar(bool isMobile, bool isTablet, bool isLargeScreen) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 600;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 4.w : (isTablet ? 6.w : 40.0),
        vertical: isMobile ? 2.h : (isTablet ? 2.5.h : 20.0),
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            child: Focus(
              focusNode: _backButtonFocus,
              onKeyEvent: _handleKeyEvent,
              child: Builder(
                builder: (context) {
                  final hasFocus = Focus.of(context).hasFocus;

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color:
                          Colors.white.withValues(alpha: hasFocus ? 0.2 : 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: hasFocus
                            ? AppTheme.primaryGreen.withValues(alpha: 0.8)
                            : Colors.white.withValues(alpha: 0.2),
                        width: hasFocus ? 2.5 : 1,
                      ),
                      boxShadow: hasFocus
                          ? [
                              BoxShadow(
                                color: AppTheme.primaryGreen
                                    .withValues(alpha: 0.3),
                                blurRadius: 15,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                    child: IconButton(
                      icon: Icon(
                        FontAwesomeIcons.arrowLeft,
                        color: hasFocus ? AppTheme.primaryGreen : Colors.white,
                        size: isMobile ? 18 : (isTablet ? 20 : 22),
                      ),
                      onPressed: () => Get.back(),
                    ),
                  );
                },
              ),
            ),
          ),
          SizedBox(width: isMobile ? 3.w : (isTablet ? 2.w : 16.0)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'User Profiles',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: isMobile
                      ? (isSmallScreen ? 18.sp : 20.sp)
                      : (isTablet ? 22 : 26),
                  letterSpacing: 0.5,
                ),
              ),
              SizedBox(height: isMobile ? 0.3.h : 4.0),
              Text(
                '${_profiles.length} profile${_profiles.length != 1 ? 's' : ''}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: isMobile
                      ? (isSmallScreen ? 11.sp : 12.sp)
                      : (isTablet ? 13 : 15),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(bool isMobile, bool isTablet, bool isLargeScreen) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 600;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 4.w : (isTablet ? 6.w : 40.0),
        vertical: isMobile ? 1.5.h : (isTablet ? 2.h : 16.0),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
            ),
            child: AnimatedBuilder(
              animation: Listenable.merge([_searchFocus]),
              builder: (context, child) {
                final hasFocus = _searchFocus.hasFocus;

                return TextField(
                  controller: _searchController,
                  focusNode: _searchFocus,
                  onChanged: _searchProfiles,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isMobile
                        ? (isSmallScreen ? 13.sp : 14.sp)
                        : (isTablet ? 15 : 16),
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search profiles...',
                    hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: isMobile
                          ? (isSmallScreen ? 13.sp : 14.sp)
                          : (isTablet ? 15 : 16),
                    ),
                    prefixIcon: Icon(
                      FontAwesomeIcons.magnifyingGlass,
                      color: hasFocus
                          ? AppTheme.primaryGreen
                          : Colors.white.withValues(alpha: 0.5),
                      size: isMobile ? 18 : (isTablet ? 20 : 22),
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              FontAwesomeIcons.xmark,
                              color: Colors.white.withValues(alpha: 0.5),
                              size: isMobile ? 16 : (isTablet ? 18 : 20),
                            ),
                            onPressed: () {
                              _searchController.clear();
                              _searchProfiles('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.transparent,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: hasFocus
                        ? OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: AppTheme.primaryGreen,
                              width: 2,
                            ),
                          )
                        : InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 4.w : (isTablet ? 3.w : 20.0),
                      vertical: isMobile ? 2.h : (isTablet ? 2.2.h : 18.0),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfilesList(bool isMobile, bool isTablet, bool isLargeScreen) {
    return ListView.builder(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 4.w : (isTablet ? 6.w : 40.0),
        vertical: isMobile ? 1.h : (isTablet ? 1.5.h : 10.0),
      ),
      itemCount: _filteredProfiles.length,
      itemBuilder: (context, index) {
        final profile = _filteredProfiles[index];
        return _buildProfileCard(
            profile, index, isMobile, isTablet, isLargeScreen);
      },
    );
  }

  Widget _buildProfileCard(
    UserProfileModel profile,
    int index,
    bool isMobile,
    bool isTablet,
    bool isLargeScreen,
  ) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 600;
    final activeColor = AppTheme.primaryGreen;
    final focusNode = _getProfileFocusNode(index);

    return Focus(
      focusNode: focusNode,
      onKeyEvent: _handleKeyEvent,
      child: GestureDetector(
        onTap: () => _selectProfile(profile),
        behavior: HitTestBehavior.opaque,
        child: Builder(
          builder: (context) {
            final hasFocus = Focus.of(context).hasFocus;

            return Container(
              margin: EdgeInsets.only(
                  bottom: isMobile ? 2.h : (isTablet ? 2.2.h : 16.0)),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: hasFocus
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryGreen.withValues(alpha: 0.4),
                            blurRadius: 25,
                            spreadRadius: 3,
                          ),
                        ],
                      )
                    : null,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: profile.isActive
                            ? activeColor.withValues(alpha: 0.15)
                            : AppTheme.surfaceDark.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: hasFocus
                              ? AppTheme.primaryGreen.withValues(alpha: 0.8)
                              : (profile.isActive
                                  ? activeColor.withValues(alpha: 0.5)
                                  : Colors.white.withValues(alpha: 0.1)),
                          width: hasFocus ? 3 : (profile.isActive ? 2 : 1.5),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: hasFocus
                                ? AppTheme.primaryGreen.withValues(alpha: 0.4)
                                : (profile.isActive
                                    ? activeColor.withValues(alpha: 0.3)
                                    : Colors.black.withValues(alpha: 0.3)),
                            blurRadius:
                                hasFocus ? 25 : (profile.isActive ? 20 : 10),
                            spreadRadius:
                                hasFocus ? 3 : (profile.isActive ? 2 : 0),
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => _selectProfile(profile),
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: EdgeInsets.all(
                                isMobile ? 4.w : (isTablet ? 3.w : 20.0)),
                            child: Row(
                              children: [
                                // Avatar
                                Container(
                                  padding: EdgeInsets.all(isMobile
                                      ? 3.w
                                      : (isTablet ? 2.5.w : 16.0)),
                                  decoration: BoxDecoration(
                                    color: profile.isActive
                                        ? activeColor.withValues(alpha: 0.2)
                                        : activeColor.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: profile.isActive
                                          ? activeColor.withValues(alpha: 0.5)
                                          : activeColor.withValues(alpha: 0.3),
                                      width: 2,
                                    ),
                                  ),
                                  child: Icon(
                                    FontAwesomeIcons.user,
                                    color: profile.isActive
                                        ? Colors.white
                                        : activeColor,
                                    size: isMobile
                                        ? (isSmallScreen ? 22 : 24)
                                        : (isTablet ? 26 : 28),
                                  ),
                                ),
                                SizedBox(
                                    width: isMobile
                                        ? 4.w
                                        : (isTablet ? 3.w : 20.0)),
                                // Profile Info
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              profile.displayName,
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: isMobile
                                                    ? (isSmallScreen
                                                        ? 15.sp
                                                        : 16.sp)
                                                    : (isTablet ? 17 : 19),
                                                letterSpacing: 0.3,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          if (profile.isActive)
                                            Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: isMobile
                                                    ? 2.w
                                                    : (isTablet ? 1.5.w : 8.0),
                                                vertical: isMobile
                                                    ? 0.5.h
                                                    : (isTablet ? 0.6.h : 4.0),
                                              ),
                                              decoration: BoxDecoration(
                                                color: activeColor.withValues(
                                                    alpha: 0.3),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: activeColor.withValues(
                                                      alpha: 0.5),
                                                  width: 1,
                                                ),
                                              ),
                                              child: Text(
                                                'ACTIVE',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: isMobile
                                                      ? (isSmallScreen
                                                          ? 9.sp
                                                          : 10.sp)
                                                      : (isTablet ? 11 : 12),
                                                  letterSpacing: 0.5,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      SizedBox(
                                          height: isMobile
                                              ? 0.5.h
                                              : (isTablet ? 0.6.h : 4.0)),
                                      Text(
                                        profile.username,
                                        style: TextStyle(
                                          color: profile.isActive
                                              ? Colors.white
                                                  .withValues(alpha: 0.9)
                                              : Colors.white
                                                  .withValues(alpha: 0.7),
                                          fontSize: isMobile
                                              ? (isSmallScreen ? 12.sp : 13.sp)
                                              : (isTablet ? 14 : 16),
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      SizedBox(
                                          height: isMobile
                                              ? 0.5.h
                                              : (isTablet ? 0.6.h : 4.0)),
                                      Row(
                                        children: [
                                          Icon(
                                            FontAwesomeIcons.server,
                                            size: isMobile
                                                ? (isSmallScreen ? 11 : 12)
                                                : (isTablet ? 13 : 14),
                                            color: profile.isActive
                                                ? Colors.white
                                                    .withValues(alpha: 0.7)
                                                : Colors.white
                                                    .withValues(alpha: 0.5),
                                          ),
                                          SizedBox(
                                              width: isMobile
                                                  ? 1.w
                                                  : (isTablet ? 0.8.w : 6.0)),
                                          Expanded(
                                            child: Text(
                                              profile.loginTypeDisplay,
                                              style: TextStyle(
                                                color: profile.isActive
                                                    ? Colors.white
                                                        .withValues(alpha: 0.7)
                                                    : Colors.white
                                                        .withValues(alpha: 0.6),
                                                fontSize: isMobile
                                                    ? (isSmallScreen
                                                        ? 10.sp
                                                        : 11.sp)
                                                    : (isTablet ? 12 : 13),
                                                fontWeight: FontWeight.w400,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                // Actions - Only Delete for inactive profiles
                                if (!profile.isActive)
                                  Focus(
                                    focusNode: _getDeleteButtonFocusNode(index),
                                    onKeyEvent: _handleKeyEvent,
                                    child: Builder(
                                      builder: (context) {
                                        final deleteHasFocus =
                                            Focus.of(context).hasFocus;

                                        return AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 200),
                                          decoration: BoxDecoration(
                                            color: Colors.red.withValues(
                                                alpha:
                                                    deleteHasFocus ? 0.2 : 0.1),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                              color: deleteHasFocus
                                                  ? Colors.redAccent
                                                      .withValues(alpha: 0.8)
                                                  : Colors.red
                                                      .withValues(alpha: 0.3),
                                              width: deleteHasFocus ? 2.5 : 1,
                                            ),
                                            boxShadow: deleteHasFocus
                                                ? [
                                                    BoxShadow(
                                                      color: Colors.redAccent
                                                          .withValues(
                                                              alpha: 0.3),
                                                      blurRadius: 15,
                                                      spreadRadius: 2,
                                                    ),
                                                  ]
                                                : null,
                                          ),
                                          child: IconButton(
                                            icon: Icon(
                                              FontAwesomeIcons.trash,
                                              color: deleteHasFocus
                                                  ? Colors.white
                                                  : Colors.redAccent,
                                              size: isMobile
                                                  ? (isSmallScreen ? 18 : 20)
                                                  : (isTablet ? 22 : 24),
                                            ),
                                            onPressed: () =>
                                                _deleteProfile(profile),
                                            tooltip: 'Delete Profile',
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isMobile, bool isTablet, bool isLargeScreen) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 600;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(isMobile ? (isSmallScreen ? 16 : 20) : 24),
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: Icon(
              FontAwesomeIcons.users,
              size: isMobile ? (isSmallScreen ? 40 : 48) : (isTablet ? 56 : 64),
              color: AppTheme.primaryGreen,
            ),
          ),
          SizedBox(height: isMobile ? (isSmallScreen ? 2.5.h : 3.h) : 24.0),
          Text(
            'No profiles yet',
            style: TextStyle(
              color: Colors.white,
              fontSize: isMobile
                  ? (isSmallScreen ? 18.sp : 20.sp)
                  : (isTablet ? 22 : 24),
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
          SizedBox(height: isMobile ? (isSmallScreen ? 1.h : 1.2.h) : 8.0),
          Padding(
            padding: EdgeInsets.symmetric(
                horizontal: isMobile ? 10.w : (isTablet ? 15.w : 100.0)),
            child: Text(
              'Login to automatically save your profiles',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: isMobile
                    ? (isSmallScreen ? 13.sp : 14.sp)
                    : (isTablet ? 15 : 16),
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton(bool isMobile, bool isTablet, bool isLargeScreen) {
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenHeight < 600;

    return Container(
      margin: EdgeInsets.all(isMobile ? 4.w : (isTablet ? 3.w : 20.0)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryGreen,
                  AppTheme.primaryGreen.withValues(alpha: 0.8)
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryGreen.withValues(alpha: 0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Focus(
              focusNode: _addButtonFocus,
              onKeyEvent: _handleKeyEvent,
              child: Builder(
                builder: (context) {
                  final hasFocus = Focus.of(context).hasFocus;

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryGreen,
                          AppTheme.primaryGreen.withValues(alpha: 0.8)
                        ],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: hasFocus
                          ? Border.all(
                              color: Colors.white,
                              width: 3,
                            )
                          : null,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryGreen
                              .withValues(alpha: hasFocus ? 0.6 : 0.4),
                          blurRadius: hasFocus ? 20 : 12,
                          spreadRadius: hasFocus ? 2 : 0,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: () => Get.offAllNamed('/menu'),
                      icon: Icon(
                        FontAwesomeIcons.plus,
                        size: isMobile
                            ? (isSmallScreen ? 16 : 18)
                            : (isTablet ? 20 : 22),
                        color: Colors.white,
                      ),
                      label: Text(
                        'Add New',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: isMobile
                              ? (isSmallScreen ? 13.sp : 14.sp)
                              : (isTablet ? 15 : 16),
                          letterSpacing: 0.5,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 5.w : (isTablet ? 4.w : 24.0),
                          vertical: isMobile ? 2.h : (isTablet ? 2.2.h : 16.0),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
