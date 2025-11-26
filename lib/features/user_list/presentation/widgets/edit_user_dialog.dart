import 'package:flutter/material.dart';
import 'package:responsive_sizer/responsive_sizer.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/user_profile_helper.dart';
import '../../../../data/models/user_profile_model.dart';

class EditUserDialog extends StatefulWidget {
  final UserProfileModel profile;
  
  const EditUserDialog({super.key, required this.profile});

  @override
  State<EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends State<EditUserDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _serverController;
  late TextEditingController _usernameController;
  late TextEditingController _passwordController;
  late TextEditingController _m3uUrlController;
  
  bool _obscurePassword = true;
  late String _loginType;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.profile.name);
    _serverController = TextEditingController(text: widget.profile.serverUrl);
    _usernameController = TextEditingController(text: widget.profile.username);
    _passwordController = TextEditingController(text: widget.profile.password);
    _m3uUrlController = TextEditingController(text: widget.profile.m3uUrl ?? '');
    _loginType = widget.profile.loginType;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _serverController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _m3uUrlController.dispose();
    super.dispose();
  }

  void _updateProfile() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final updatedProfile = widget.profile.copyWith(
      name: _nameController.text.trim(),
      serverUrl: _loginType == 'm3u_portal' ? '' : _serverController.text.trim(),
      username: _loginType == 'm3u_portal' ? 'M3U User' : _usernameController.text.trim(),
      password: _loginType == 'm3u_portal' ? '' : _passwordController.text.trim(),
      loginType: _loginType,
      m3uUrl: _loginType == 'm3u_portal' ? _m3uUrlController.text.trim() : null,
    );

    UserProfileHelper.updateProfile(updatedProfile);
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
                      FontAwesomeIcons.penToSquare,
                      color: AppTheme.primaryColor,
                      size: isMobile ? 22 : 24,
                    ),
                    SizedBox(width: isMobile ? 3.w : 12),
                    Text(
                      'Edit Profile',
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
                // Login Type (Read-only)
                TextFormField(
                  initialValue: widget.profile.loginTypeDisplay,
                  decoration: const InputDecoration(
                    labelText: 'Login Type',
                    prefixIcon: Icon(FontAwesomeIcons.layerGroup),
                  ),
                  enabled: false,
                ),
                SizedBox(height: isMobile ? 2.h : 16),
                // Dynamic Fields
                if (_loginType == 'm3u_portal') ...[
                  TextFormField(
                    controller: _m3uUrlController,
                    decoration: const InputDecoration(
                      labelText: 'M3U URL',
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
                      onPressed: _updateProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 6.w : 24,
                          vertical: isMobile ? 1.5.h : 12,
                        ),
                      ),
                      child: Text(
                        'Update',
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

