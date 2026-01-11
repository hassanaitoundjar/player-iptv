import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/user_profile_helper.dart';
import '../../../../data/models/user_profile_model.dart';

class AddUserDialog extends StatefulWidget {
  const AddUserDialog({super.key});

  @override
  State<AddUserDialog> createState() => _AddUserDialogState();
}

class _AddUserDialogState extends State<AddUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _serverController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _m3uUrlController = TextEditingController();

  bool _obscurePassword = true;
  String _loginType = 'player_api';

  @override
  void dispose() {
    _nameController.dispose();
    _serverController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _m3uUrlController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final profile = UserProfileModel(
      id: UserProfileHelper.generateId(),
      name: _nameController.text.trim(),
      serverUrl:
          _loginType == 'm3u_portal' ? '' : _serverController.text.trim(),
      username: _loginType == 'm3u_portal'
          ? 'M3U User'
          : _usernameController.text.trim(),
      password:
          _loginType == 'm3u_portal' ? '' : _passwordController.text.trim(),
      loginType: _loginType,
      m3uUrl: _loginType == 'm3u_portal' ? _m3uUrlController.text.trim() : null,
      createdAt: DateTime.now(),
      lastUsed: DateTime.now(),
      isActive: false,
    );

    UserProfileHelper.saveProfile(profile);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 600;

    return Dialog(
      backgroundColor: AppTheme.cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        constraints: BoxConstraints(
          maxWidth: isMobile ? double.infinity : 500,
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 5.w : 24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      FontAwesomeIcons.userPlus,
                      color: AppTheme.primaryColor,
                      size: isMobile ? 22 : 24,
                    ),
                    SizedBox(width: isMobile ? 3.w : 12),
                    Text(
                      'Add New Profile',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: isMobile ? 18.sp : 20,
                          ),
                    ),
                  ],
                ),
                SizedBox(height: isMobile ? 3.h : 24),
                // Profile Name
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Profile Name',
                    hintText: 'My IPTV',
                    prefixIcon: Icon(FontAwesomeIcons.idCard),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a profile name';
                    }
                    return null;
                  },
                ),
                SizedBox(height: isMobile ? 2.h : 16),
                // Login Type Selector
                DropdownButtonFormField<String>(
                  initialValue: _loginType,
                  decoration: const InputDecoration(
                    labelText: 'Login Type',
                    prefixIcon: Icon(FontAwesomeIcons.layerGroup),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'player_api',
                      child: Text('Player API (Xtream Codes)'),
                    ),
                    DropdownMenuItem(
                      value: 'stream_panel',
                      child: Text('Stream Panel'),
                    ),
                    DropdownMenuItem(
                      value: 'm3u_portal',
                      child: Text('M3U Portal'),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _loginType = value!;
                    });
                  },
                ),
                SizedBox(height: isMobile ? 2.h : 16),
                // Dynamic Fields
                if (_loginType == 'm3u_portal') ...[
                  TextFormField(
                    controller: _m3uUrlController,
                    decoration: const InputDecoration(
                      labelText: 'M3U URL',
                      hintText: 'http://example.com/playlist.m3u',
                      prefixIcon: Icon(FontAwesomeIcons.link),
                    ),
                    keyboardType: TextInputType.url,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter M3U URL';
                      }
                      return null;
                    },
                  ),
                ] else ...[
                  TextFormField(
                    controller: _serverController,
                    decoration: const InputDecoration(
                      labelText: 'Server URL',
                      hintText: 'http://example.com:8080',
                      prefixIcon: Icon(FontAwesomeIcons.server),
                    ),
                    keyboardType: TextInputType.url,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter server URL';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: isMobile ? 2.h : 16),
                  TextFormField(
                    controller: _usernameController,
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      hintText: 'Enter username',
                      prefixIcon: Icon(FontAwesomeIcons.user),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter username';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: isMobile ? 2.h : 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      hintText: 'Enter password',
                      prefixIcon: const Icon(FontAwesomeIcons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? FontAwesomeIcons.eyeSlash
                              : FontAwesomeIcons.eye,
                          size: 18,
                        ),
                        onPressed: () {
                          setState(() => _obscurePassword = !_obscurePassword);
                        },
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter password';
                      }
                      return null;
                    },
                  ),
                ],
                SizedBox(height: isMobile ? 4.h : 32),
                // Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Cancel',
                        style: TextStyle(fontSize: isMobile ? 14.sp : 16),
                      ),
                    ),
                    SizedBox(width: isMobile ? 2.w : 12),
                    ElevatedButton(
                      onPressed: _saveProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 6.w : 24,
                          vertical: isMobile ? 1.5.h : 12,
                        ),
                      ),
                      child: Text(
                        'Save',
                        style: TextStyle(fontSize: isMobile ? 14.sp : 16),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
