import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/storage_helper.dart';
import '../../../../core/utils/user_profile_helper.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../data/services/api_service.dart';
import '../../../../data/models/user_profile_model.dart';
import 'dart:ui';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _playlistNameController = TextEditingController();
  final _serverController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _m3uUrlController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String _loginType = 'player_api';
  final ApiService _apiService = ApiService();

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // Focus nodes for TV remote navigation
  final FocusNode _playlistNameFocus = FocusNode();
  final FocusNode _m3uUrlFocus = FocusNode();
  final FocusNode _usernameFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _serverFocus = FocusNode();
  final FocusNode _submitButtonFocus = FocusNode();
  final FocusNode _backButtonFocus = FocusNode();
  final FocusNode _keyboardListenerFocus = FocusNode();

  int _focusedIndex = 0;

  @override
  void initState() {
    super.initState();
    _setOrientation();
    _initializeLoginType();
    _initializeAnimations();

    // Add focus listeners to track focus changes
    _playlistNameFocus.addListener(_onFocusChange);
    _m3uUrlFocus.addListener(_onFocusChange);
    _usernameFocus.addListener(_onFocusChange);
    _passwordFocus.addListener(_onFocusChange);
    _serverFocus.addListener(_onFocusChange);
    _submitButtonFocus.addListener(_onFocusChange);
    _backButtonFocus.addListener(_onFocusChange);

    // Request focus on first field after build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestFocusForIndex(0);
    });
  }

  void _onFocusChange() {
    if (_playlistNameFocus.hasFocus) {
      setState(() => _focusedIndex = 0);
    } else if (_m3uUrlFocus.hasFocus) {
      setState(() => _focusedIndex = 1);
    } else if (_usernameFocus.hasFocus) {
      setState(() => _focusedIndex = 1);
    } else if (_passwordFocus.hasFocus) {
      setState(() => _focusedIndex = 2);
    } else if (_serverFocus.hasFocus) {
      setState(() => _focusedIndex = 3);
    } else if (_submitButtonFocus.hasFocus) {
      setState(() => _focusedIndex = _loginType == 'm3u_portal' ? 2 : 4);
    } else if (_backButtonFocus.hasFocus) {
      setState(() => _focusedIndex = _loginType == 'm3u_portal' ? 3 : 5);
    }
  }

  void _setOrientation() {
    final data = MediaQueryData.fromView(
        WidgetsBinding.instance.platformDispatcher.views.first);
    final shortestSide = data.size.shortestSide;

    final isPhone = shortestSide < 600;

    if (isPhone) {
      // Force portrait on phones
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
    } else {
      // Force landscape on tablets, laptops, and TVs
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  void _initializeLoginType() {
    final args = Get.arguments as Map<String, dynamic>?;
    if (args != null && args['type'] != null) {
      _loginType = args['type'];
    }
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeIn,
      ),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _playlistNameController.dispose();
    _serverController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _m3uUrlController.dispose();
    _animationController.dispose();

    // Remove focus listeners
    _playlistNameFocus.removeListener(_onFocusChange);
    _m3uUrlFocus.removeListener(_onFocusChange);
    _usernameFocus.removeListener(_onFocusChange);
    _passwordFocus.removeListener(_onFocusChange);
    _serverFocus.removeListener(_onFocusChange);
    _submitButtonFocus.removeListener(_onFocusChange);
    _backButtonFocus.removeListener(_onFocusChange);

    // Dispose focus nodes
    _playlistNameFocus.dispose();
    _m3uUrlFocus.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    _serverFocus.dispose();
    _submitButtonFocus.dispose();
    _backButtonFocus.dispose();
    _keyboardListenerFocus.dispose();

    // Restore all orientations
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  // Get the total number of focusable items based on login type
  int _getTotalFocusableItems() {
    if (_loginType == 'm3u_portal') {
      return 4; // Playlist Name, M3U URL, Submit Button, Back Button
    } else {
      return 6; // Playlist Name, Username, Password, Server, Submit Button, Back Button
    }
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
        Get.back();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _moveFocusDown() {
    setState(() {
      final totalItems = _getTotalFocusableItems();
      if (_focusedIndex < totalItems - 1) {
        _focusedIndex++;
        _requestFocusForIndex(_focusedIndex);
      }
    });
  }

  void _moveFocusUp() {
    setState(() {
      if (_focusedIndex > 0) {
        _focusedIndex--;
        _requestFocusForIndex(_focusedIndex);
      }
    });
  }

  void _requestFocusForIndex(int index) {
    if (_loginType == 'm3u_portal') {
      switch (index) {
        case 0:
          _playlistNameFocus.requestFocus();
          break;
        case 1:
          _m3uUrlFocus.requestFocus();
          break;
        case 2:
          _submitButtonFocus.requestFocus();
          break;
        case 3:
          _backButtonFocus.requestFocus();
          break;
      }
    } else {
      switch (index) {
        case 0:
          _playlistNameFocus.requestFocus();
          break;
        case 1:
          _usernameFocus.requestFocus();
          break;
        case 2:
          _passwordFocus.requestFocus();
          break;
        case 3:
          _serverFocus.requestFocus();
          break;
        case 4:
          _submitButtonFocus.requestFocus();
          break;
        case 5:
          _backButtonFocus.requestFocus();
          break;
      }
    }
  }

  void _handleSelection() {
    if (_focusedIndex == _getTotalFocusableItems() - 2) {
      // Submit button
      if (!_isLoading) {
        _login();
      }
    } else if (_focusedIndex == _getTotalFocusableItems() - 1) {
      // Back button
      Get.back();
    } else {
      // Text field - move to next field
      _moveFocusDown();
    }
  }

  String _getLoginTitle() {
    switch (_loginType) {
      case 'stream_panel':
        return 'Stream Panel Login';
      case 'm3u_portal':
        return 'M3U Portal Login';
      case 'player_api':
      default:
        return 'Player API Login';
    }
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

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(snackBar);
    }
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final serverUrl =
          _loginType == 'm3u_portal' ? '' : _serverController.text.trim();
      final username = _loginType == 'm3u_portal'
          ? 'M3U User'
          : _usernameController.text.trim();
      final password =
          _loginType == 'm3u_portal' ? '' : _passwordController.text.trim();
      final m3uUrl =
          _loginType == 'm3u_portal' ? _m3uUrlController.text.trim() : null;
      final playlistName = _playlistNameController.text.trim().isNotEmpty
          ? _playlistNameController.text.trim()
          : username;

      // For M3U, skip API authentication
      if (_loginType == 'm3u_portal') {
        final profile = UserProfileModel(
          id: UserProfileHelper.generateId(),
          name: playlistName,
          serverUrl: m3uUrl!,
          username: username,
          password: '',
          loginType: _loginType,
          m3uUrl: m3uUrl,
          createdAt: DateTime.now(),
          lastUsed: DateTime.now(),
          isActive: true,
        );

        await UserProfileHelper.saveProfile(profile);
        await UserProfileHelper.setActiveProfile(profile.id);
        await StorageHelper.setLoggedIn(true);

        _showSnackBar(
          title: 'Success!',
          message: 'Login successful! Welcome to ${AppConstants.appName}',
          contentType: ContentType.success,
        );

        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          if (!StorageHelper.isFirstTimeSetupDone()) {
            Get.offAllNamed('/category-management',
                arguments: {'isFirstTimeSetup': true});
          } else {
            Get.offAllNamed('/home');
          }
        }
        return;
      }

      // For API-based login
      final result = await _apiService.authenticate(
        serverUrl: serverUrl,
        username: username,
        password: password,
      );

      if (result['user_info'] != null) {
        // Extract expiration date from API response
        DateTime? expirationDate;
        final userInfo = result['user_info'] as Map<String, dynamic>?;

        // Try to get expiration from user_info or top level
        String? expDateStr;
        final expFields = [
          'exp_date',
          'expires_at',
          'expiration_date',
          'valid_until',
          'expiration'
        ];

        for (var field in expFields) {
          if (result[field] != null &&
              result[field].toString().isNotEmpty &&
              result[field].toString() != '0') {
            expDateStr = result[field].toString();
            break;
          }
          if (userInfo != null &&
              userInfo[field] != null &&
              userInfo[field].toString().isNotEmpty &&
              userInfo[field].toString() != '0') {
            expDateStr = userInfo[field].toString();
            break;
          }
        }

        if (expDateStr != null) {
          // Parse as Unix timestamp or date string
          final timestamp = int.tryParse(expDateStr);
          if (timestamp != null && timestamp > 0) {
            if (timestamp < 10000000000) {
              expirationDate =
                  DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
            } else {
              expirationDate = DateTime.fromMillisecondsSinceEpoch(timestamp);
            }
          } else if (expDateStr.contains('-') || expDateStr.contains('/')) {
            try {
              expirationDate = DateTime.parse(expDateStr);
            } catch (_) {}
          }
        }

        final profile = UserProfileModel(
          id: UserProfileHelper.generateId(),
          name: playlistName,
          serverUrl: serverUrl,
          username: username,
          password: password,
          loginType: _loginType,
          m3uUrl: null,
          createdAt: DateTime.now(),
          lastUsed: DateTime.now(),
          isActive: true,
          expirationDate: expirationDate,
        );

        await UserProfileHelper.saveProfile(profile);
        await UserProfileHelper.setActiveProfile(profile.id);

        await StorageHelper.saveUserCredentials(
          serverUrl: serverUrl,
          username: username,
          password: password,
        );
        await StorageHelper.setLoggedIn(true);

        _showSnackBar(
          title: 'Success!',
          message: 'Login successful! Welcome to ${AppConstants.appName}',
          contentType: ContentType.success,
        );

        await Future.delayed(const Duration(seconds: 1));
        if (mounted) {
          if (!StorageHelper.isFirstTimeSetupDone()) {
            Get.offAllNamed('/category-management',
                arguments: {'isFirstTimeSetup': true});
          } else {
            Get.offAllNamed('/home');
          }
        }
      } else {
        _showSnackBar(
          title: 'Error!',
          message: 'Invalid credentials. Please try again.',
          contentType: ContentType.failure,
        );
      }
    } catch (e) {
      _showSnackBar(
        title: 'Error!',
        message:
            'Connection failed. Please check your credentials and server URL.',
        contentType: ContentType.failure,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _keyboardListenerFocus,
      onKeyEvent: (event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            _moveFocusDown();
          } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            _moveFocusUp();
          } else if (event.logicalKey == LogicalKeyboardKey.select ||
              event.logicalKey == LogicalKeyboardKey.enter) {
            _handleSelection();
          } else if (event.logicalKey == LogicalKeyboardKey.escape ||
              event.logicalKey == LogicalKeyboardKey.goBack) {
            Get.back();
          }
        }
      },
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final config = _ResponsiveConfig.fromConstraints(constraints);

            return Container(
              width: constraints.maxWidth,
              height: constraints.maxHeight,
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
                  _buildAnimatedBackground(),
                  SafeArea(
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: _buildLayout(config),
                    ),
                  ),
                  if (!config.isPhone)
                    Positioned(
                      bottom: 20,
                      left: 0,
                      right: 0,
                      child: _buildTermsAndConditions(config),
                    ),
                ],
              ),
            );
          },
        ),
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

  Widget _buildLayout(_ResponsiveConfig config) {
    if (config.isPhone) {
      return _buildPhoneLayout(config);
    } else {
      return _buildLargeScreenLayout(config);
    }
  }

  // Phone Layout - Vertical scrollable
  Widget _buildPhoneLayout(_ResponsiveConfig config) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: config.horizontalPadding,
        vertical: config.verticalPadding,
      ),
      child: Column(
        children: [
          SizedBox(height: config.topSpacing),
          _buildLogo(config),
          SizedBox(height: config.logoSpacing),
          Expanded(
            child: SingleChildScrollView(
              child: _buildLoginForm(config),
            ),
          ),
        ],
      ),
    );
  }

  // Large Screen Layout - Centered card
  Widget _buildLargeScreenLayout(_ResponsiveConfig config) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildLogo(config),
            SizedBox(height: config.logoSpacing),
            _buildLoginForm(config),
          ],
        ),
      ),
    );
  }

  Widget _buildLogo(_ResponsiveConfig config) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: EdgeInsets.all(config.logoPadding),
          decoration: BoxDecoration(
            color: AppTheme.primaryGreen.withValues(alpha: 0.1),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppTheme.primaryGreen.withValues(alpha: 0.3),
              width: 2,
            ),
          ),
          child: Icon(
            Icons.play_circle_filled,
            color: AppTheme.primaryGreen,
            size: config.logoSize,
          ),
        ),
        SizedBox(height: config.logoTitleSpacing),
        Text(
          AppConstants.appName,
          style: TextStyle(
            color: Colors.white,
            fontSize: config.titleSize,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        SizedBox(height: config.subtitleSpacing),
        Text(
          _getLoginTitle(),
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: config.subtitleSize,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildLoginForm(_ResponsiveConfig config) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: config.formMaxWidth,
      ),
      margin: EdgeInsets.symmetric(horizontal: config.formMargin),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceDark.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Padding(
                padding: EdgeInsets.all(config.formPadding),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTextField(
                      controller: _playlistNameController,
                      label: 'Playlist Name',
                      hint: 'Enter playlist name',
                      icon: FontAwesomeIcons.list,
                      config: config,
                      focusNode: _playlistNameFocus,
                      index: 0,
                      isRequired: false,
                    ),
                    SizedBox(height: config.fieldSpacing),
                    if (_loginType == 'm3u_portal') ...[
                      _buildTextField(
                        controller: _m3uUrlController,
                        label: 'M3U URL',
                        hint: 'http://example.com/playlist.m3u',
                        icon: FontAwesomeIcons.link,
                        config: config,
                        focusNode: _m3uUrlFocus,
                        index: 1,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter M3U URL';
                          }
                          return null;
                        },
                      ),
                    ] else ...[
                      _buildTextField(
                        controller: _usernameController,
                        label: 'Username',
                        hint: 'Enter your username',
                        icon: FontAwesomeIcons.user,
                        config: config,
                        focusNode: _usernameFocus,
                        index: 1,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter username';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: config.fieldSpacing),
                      _buildTextField(
                        controller: _passwordController,
                        label: 'Password',
                        hint: 'Enter your password',
                        icon: FontAwesomeIcons.lock,
                        config: config,
                        focusNode: _passwordFocus,
                        index: 2,
                        obscureText: _obscurePassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? FontAwesomeIcons.eyeSlash
                                : FontAwesomeIcons.eye,
                            color: Colors.white.withValues(alpha: 0.5),
                            size: config.iconSize,
                          ),
                          onPressed: () {
                            setState(
                                () => _obscurePassword = !_obscurePassword);
                          },
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter password';
                          }
                          return null;
                        },
                      ),
                      SizedBox(height: config.fieldSpacing),
                      _buildTextField(
                        controller: _serverController,
                        label: 'Server Address',
                        hint: 'http://example.com:8080',
                        icon: FontAwesomeIcons.globe,
                        config: config,
                        focusNode: _serverFocus,
                        index: 3,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter server address';
                          }
                          if (!value.startsWith('http://') &&
                              !value.startsWith('https://')) {
                            return 'URL must start with http:// or https://';
                          }
                          return null;
                        },
                      ),
                    ],
                    SizedBox(height: config.buttonSpacing),
                    _buildPrimaryButton(config),
                    SizedBox(height: config.buttonGap),
                    _buildSecondaryButton(config),
                    if (config.isPhone) ...[
                      SizedBox(height: config.termsSpacing),
                      _buildTermsAndConditions(config),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryButton(_ResponsiveConfig config) {
    final submitIndex = _loginType == 'm3u_portal' ? 2 : 4;

    return Focus(
      focusNode: _submitButtonFocus,
      onKeyEvent: _handleKeyEvent,
      onFocusChange: (hasFocus) {
        if (hasFocus) {
          setState(() {
            _focusedIndex = submitIndex;
          });
        }
      },
      child: Builder(
        builder: (context) {
          final hasFocus = Focus.of(context).hasFocus;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: config.buttonHeight,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryGreen,
                  AppTheme.primaryGreen.withValues(alpha: 0.8)
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(12),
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
            child: ElevatedButton(
              onPressed: _isLoading ? null : _login,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? LoadingAnimationWidget.threeArchedCircle(
                      color: Colors.white,
                      size: config.loadingSize,
                    )
                  : Text(
                      'Add Playlist',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: config.buttonTextSize,
                        letterSpacing: 0.5,
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSecondaryButton(_ResponsiveConfig config) {
    final backIndex = _loginType == 'm3u_portal' ? 3 : 5;

    return Focus(
      focusNode: _backButtonFocus,
      onKeyEvent: _handleKeyEvent,
      onFocusChange: (hasFocus) {
        if (hasFocus) {
          setState(() {
            _focusedIndex = backIndex;
          });
        }
      },
      child: Builder(
        builder: (context) {
          final hasFocus = Focus.of(context).hasFocus;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: config.buttonHeight,
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasFocus
                    ? Colors.white.withValues(alpha: 0.8)
                    : Colors.white.withValues(alpha: 0.2),
                width: hasFocus ? 2.5 : 1.5,
              ),
              boxShadow: hasFocus
                  ? [
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.2),
                        blurRadius: 15,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: ElevatedButton(
              onPressed: () => Get.back(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Back',
                style: TextStyle(
                  color: hasFocus
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.9),
                  fontWeight: hasFocus ? FontWeight.bold : FontWeight.w600,
                  fontSize: config.buttonTextSize,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTermsAndConditions(_ResponsiveConfig config) {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        text: 'By using this application, I agree to ',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.6),
          fontSize: config.termsTextSize,
          fontWeight: FontWeight.w400,
        ),
        children: [
          TextSpan(
            text: 'Terms and Conditions',
            style: TextStyle(
              color: AppTheme.primaryGreen,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
              decorationColor: AppTheme.primaryGreen,
            ),
          ),
          const TextSpan(text: '.'),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required _ResponsiveConfig config,
    required FocusNode focusNode,
    required int index,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
    bool isRequired = true,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.9),
            fontSize: config.labelSize,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.3,
          ),
        ),
        SizedBox(height: config.labelSpacing),
        AnimatedBuilder(
          animation: Listenable.merge([focusNode]),
          builder: (context, child) {
            final hasFocus = focusNode.hasFocus;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: hasFocus
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                          blurRadius: 15,
                          spreadRadius: 2,
                        ),
                      ],
                    )
                  : null,
              child: TextFormField(
                controller: controller,
                obscureText: obscureText,
                focusNode: focusNode,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: config.inputTextSize,
                  fontWeight: FontWeight.w400,
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: config.inputTextSize,
                  ),
                  prefixIcon: Icon(
                    icon,
                    color: hasFocus
                        ? AppTheme.primaryGreen
                        : Colors.white.withValues(alpha: 0.5),
                    size: config.iconSize,
                  ),
                  suffixIcon: suffixIcon,
                  filled: true,
                  fillColor: AppTheme.surfaceDark.withValues(alpha: 0.6),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.1),
                      width: 1,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: hasFocus
                          ? AppTheme.primaryGreen.withValues(alpha: 0.5)
                          : Colors.white.withValues(alpha: 0.15),
                      width: hasFocus ? 2 : 1,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: AppTheme.primaryGreen,
                      width: 3,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Colors.redAccent,
                      width: 1.5,
                    ),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                      color: Colors.redAccent,
                      width: 2,
                    ),
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: config.inputPadding,
                    vertical: config.inputVerticalPadding,
                  ),
                ),
                validator: validator,
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Responsive configuration class
class _ResponsiveConfig {
  final bool isPhone;
  final double logoSize;
  final double logoPadding;
  final double logoTitleSpacing;
  final double titleSize;
  final double subtitleSize;
  final double subtitleSpacing;
  final double logoSpacing;
  final double horizontalPadding;
  final double verticalPadding;
  final double topSpacing;
  final double formMaxWidth;
  final double formMargin;
  final double formPadding;
  final double fieldSpacing;
  final double labelSize;
  final double labelSpacing;
  final double inputTextSize;
  final double iconSize;
  final double inputPadding;
  final double inputVerticalPadding;
  final double buttonHeight;
  final double buttonSpacing;
  final double buttonGap;
  final double buttonTextSize;
  final double loadingSize;
  final double termsSpacing;
  final double termsTextSize;

  _ResponsiveConfig({
    required this.isPhone,
    required this.logoSize,
    required this.logoPadding,
    required this.logoTitleSpacing,
    required this.titleSize,
    required this.subtitleSize,
    required this.subtitleSpacing,
    required this.logoSpacing,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.topSpacing,
    required this.formMaxWidth,
    required this.formMargin,
    required this.formPadding,
    required this.fieldSpacing,
    required this.labelSize,
    required this.labelSpacing,
    required this.inputTextSize,
    required this.iconSize,
    required this.inputPadding,
    required this.inputVerticalPadding,
    required this.buttonHeight,
    required this.buttonSpacing,
    required this.buttonGap,
    required this.buttonTextSize,
    required this.loadingSize,
    required this.termsSpacing,
    required this.termsTextSize,
  });

  factory _ResponsiveConfig.fromConstraints(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final height = constraints.maxHeight;
    final shortestSide = width < height ? width : height;
    final isPhone = shortestSide < 600;

    if (isPhone) {
      final isSmallPhone = height < 600;
      return _ResponsiveConfig(
        isPhone: true,
        logoSize: isSmallPhone ? 32.0 : 36.0,
        logoPadding: isSmallPhone ? 10.0 : 12.0,
        logoTitleSpacing: isSmallPhone ? 8.0 : 10.0,
        titleSize: isSmallPhone ? 20.0 : 24.0,
        subtitleSize: isSmallPhone ? 11.0 : 12.0,
        subtitleSpacing: isSmallPhone ? 4.0 : 6.0,
        logoSpacing: isSmallPhone ? height * 0.02 : height * 0.025,
        horizontalPadding: width * 0.04,
        verticalPadding: height * 0.01,
        topSpacing: isSmallPhone ? height * 0.005 : height * 0.01,
        formMaxWidth: width,
        formMargin: 0,
        formPadding: isSmallPhone ? 16.0 : 20.0,
        fieldSpacing: isSmallPhone ? 12.0 : 16.0,
        labelSize: isSmallPhone ? 11.0 : 12.0,
        labelSpacing: isSmallPhone ? 4.0 : 6.0,
        inputTextSize: isSmallPhone ? 13.0 : 14.0,
        iconSize: 16.0,
        inputPadding: 12.0,
        inputVerticalPadding: isSmallPhone ? 12.0 : 14.0,
        buttonHeight: isSmallPhone ? 48.0 : 52.0,
        buttonSpacing: isSmallPhone ? 16.0 : 20.0,
        buttonGap: isSmallPhone ? 10.0 : 12.0,
        buttonTextSize: isSmallPhone ? 14.0 : 15.0,
        loadingSize: 24.0,
        termsSpacing: isSmallPhone ? 12.0 : 16.0,
        termsTextSize: 11.0,
      );
    } else if (shortestSide < 900) {
      // Tablet
      return _ResponsiveConfig(
        isPhone: false,
        logoSize: 40.0,
        logoPadding: 14.0,
        logoTitleSpacing: 12.0,
        titleSize: 28.0,
        subtitleSize: 14.0,
        subtitleSpacing: 6.0,
        logoSpacing: 30.0,
        horizontalPadding: 40.0,
        verticalPadding: 20.0,
        topSpacing: 0,
        formMaxWidth: 450.0,
        formMargin: 40.0,
        formPadding: 32.0,
        fieldSpacing: 16.0,
        labelSize: 12.0,
        labelSpacing: 6.0,
        inputTextSize: 14.0,
        iconSize: 18.0,
        inputPadding: 16.0,
        inputVerticalPadding: 14.0,
        buttonHeight: 52.0,
        buttonSpacing: 24.0,
        buttonGap: 12.0,
        buttonTextSize: 15.0,
        loadingSize: 24.0,
        termsSpacing: 16.0,
        termsTextSize: 12.0,
      );
    } else if (shortestSide < 1200) {
      // Laptop
      return _ResponsiveConfig(
        isPhone: false,
        logoSize: 48.0,
        logoPadding: 16.0,
        logoTitleSpacing: 14.0,
        titleSize: 32.0,
        subtitleSize: 16.0,
        subtitleSpacing: 8.0,
        logoSpacing: 36.0,
        horizontalPadding: 60.0,
        verticalPadding: 30.0,
        topSpacing: 0,
        formMaxWidth: 500.0,
        formMargin: 60.0,
        formPadding: 40.0,
        fieldSpacing: 18.0,
        labelSize: 13.0,
        labelSpacing: 8.0,
        inputTextSize: 15.0,
        iconSize: 20.0,
        inputPadding: 18.0,
        inputVerticalPadding: 16.0,
        buttonHeight: 56.0,
        buttonSpacing: 28.0,
        buttonGap: 14.0,
        buttonTextSize: 16.0,
        loadingSize: 28.0,
        termsSpacing: 18.0,
        termsTextSize: 13.0,
      );
    } else {
      // TV
      return _ResponsiveConfig(
        isPhone: false,
        logoSize: 64.0,
        logoPadding: 20.0,
        logoTitleSpacing: 16.0,
        titleSize: 40.0,
        subtitleSize: 20.0,
        subtitleSpacing: 10.0,
        logoSpacing: 48.0,
        horizontalPadding: 80.0,
        verticalPadding: 40.0,
        topSpacing: 0,
        formMaxWidth: 600.0,
        formMargin: 80.0,
        formPadding: 48.0,
        fieldSpacing: 24.0,
        labelSize: 15.0,
        labelSpacing: 10.0,
        inputTextSize: 18.0,
        iconSize: 24.0,
        inputPadding: 24.0,
        inputVerticalPadding: 20.0,
        buttonHeight: 64.0,
        buttonSpacing: 36.0,
        buttonGap: 16.0,
        buttonTextSize: 18.0,
        loadingSize: 32.0,
        termsSpacing: 24.0,
        termsTextSize: 15.0,
      );
    }
  }
}
