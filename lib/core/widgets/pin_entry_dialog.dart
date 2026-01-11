import '../../core/exports/app_exports.dart';

class PinEntryDialog extends StatefulWidget {
  final String title;
  final String? subtitle;
  final bool isSetupMode; // If true, requires PIN confirmation
  final Function(String)? onPinVerified;
  final Function(String)? onPinSet;

  const PinEntryDialog({
    super.key,
    required this.title,
    this.subtitle,
    this.isSetupMode = false,
    this.onPinVerified,
    this.onPinSet,
  });

  @override
  State<PinEntryDialog> createState() => _PinEntryDialogState();
}

class _PinEntryDialogState extends State<PinEntryDialog> {
  final List<TextEditingController> _pinControllers = List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());
  String _enteredPin = '';
  String? _confirmPin;
  bool _isConfirming = false;
  bool _showError = false;
  String? _errorMessage;

  @override
  void dispose() {
    for (var controller in _pinControllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _onPinChanged(int index, String value) {
    if (value.length > 1) {
      // Handle paste or multiple characters
      value = value.substring(value.length - 1);
    }
    
    if (value.isNotEmpty && !RegExp(r'[0-9]').hasMatch(value)) {
      // Only allow digits
      _pinControllers[index].clear();
      return;
    }

    setState(() {
      _showError = false;
      _errorMessage = null;
    });

    // Move to next field
    if (value.isNotEmpty && index < 3) {
      _focusNodes[index + 1].requestFocus();
    }

    // Update entered PIN
    _enteredPin = _pinControllers.map((c) => c.text).join();
    
    // Check if PIN is complete
    if (_enteredPin.length == 4) {
      if (widget.isSetupMode) {
        if (!_isConfirming) {
          // First PIN entry - move to confirmation
          setState(() {
            _confirmPin = _enteredPin;
            _isConfirming = true;
            _enteredPin = '';
            for (var controller in _pinControllers) {
              controller.clear();
            }
            _focusNodes[0].requestFocus();
          });
        } else {
          // Confirmation PIN entry
          if (_enteredPin == _confirmPin) {
            // PINs match
            if (widget.onPinSet != null) {
              widget.onPinSet!(_enteredPin);
            }
            Navigator.of(context).pop();
          } else {
            // PINs don't match - reset
            setState(() {
              _showError = true;
              _errorMessage = 'PINs do not match. Please try again.';
              _isConfirming = false;
              _confirmPin = null;
              _enteredPin = '';
              for (var controller in _pinControllers) {
                controller.clear();
              }
              _focusNodes[0].requestFocus();
            });
          }
        }
      } else {
        // Verification mode
        final storedPin = StorageHelper.getParentalPin();
        if (storedPin != null && _enteredPin == storedPin) {
          // PIN verified
          if (widget.onPinVerified != null) {
            widget.onPinVerified!(_enteredPin);
          }
          Navigator.of(context).pop(true);
        } else {
          // Wrong PIN
          setState(() {
            _showError = true;
            _errorMessage = 'Incorrect PIN. Please try again.';
            _enteredPin = '';
            for (var controller in _pinControllers) {
              controller.clear();
            }
            _focusNodes[0].requestFocus();
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = MediaQuery.of(context).size.shortestSide < 600;
    
    return Dialog(
      backgroundColor: AppTheme.surfaceDark,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        padding: EdgeInsets.all(isPhone ? 20 : 24),
        constraints: BoxConstraints(maxWidth: isPhone ? 350 : 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title
            Text(
              widget.title,
              style: TextStyle(
                color: Colors.white,
                fontSize: isPhone ? 20 : 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (widget.subtitle != null) ...[
              SizedBox(height: isPhone ? 8 : 12),
              Text(
                widget.subtitle!,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: isPhone ? 14 : 16,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (_isConfirming) ...[
              SizedBox(height: isPhone ? 8 : 12),
              Text(
                'Confirm your PIN',
                style: TextStyle(
                  color: AppTheme.primaryGreen,
                  fontSize: isPhone ? 14 : 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            SizedBox(height: isPhone ? 24 : 32),
            
            // Error message
            if (_showError && _errorMessage != null)
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isPhone ? 12 : 16,
                  vertical: isPhone ? 8 : 10,
                ),
                margin: EdgeInsets.only(bottom: isPhone ? 16 : 20),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.red.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      FontAwesomeIcons.circleExclamation,
                      color: Colors.red,
                      size: isPhone ? 14 : 16,
                    ),
                    SizedBox(width: isPhone ? 8 : 12),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: isPhone ? 12 : 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            
            // PIN input fields
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                return Container(
                  margin: EdgeInsets.symmetric(horizontal: isPhone ? 6 : 8),
                  width: isPhone ? 50 : 60,
                  height: isPhone ? 60 : 70,
                  child: TextField(
                    controller: _pinControllers[index],
                    focusNode: _focusNodes[index],
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    maxLength: 1,
                    obscureText: true,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isPhone ? 24 : 28,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.1),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: _focusNodes[index].hasFocus
                              ? AppTheme.primaryGreen
                              : Colors.white.withValues(alpha: 0.3),
                          width: 2,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.3),
                          width: 2,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: AppTheme.primaryGreen,
                          width: 2,
                        ),
                      ),
                    ),
                    onChanged: (value) => _onPinChanged(index, value),
                    onTap: () {
                      _pinControllers[index].selection = TextSelection.fromPosition(
                        TextPosition(offset: _pinControllers[index].text.length),
                      );
                    },
                  ),
                );
              }),
            ),
            SizedBox(height: isPhone ? 24 : 32),
            
            // Cancel button
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: isPhone ? 14 : 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

