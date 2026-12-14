import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../utils/theme.dart';
import '../widgets/app_ui.dart';
import '../widgets/pin_pad.dart';
import 'welcome_page.dart';

class PinSetupPage extends StatefulWidget {
  const PinSetupPage({super.key});

  @override
  State<PinSetupPage> createState() => _PinSetupPageState();
}

class _PinSetupPageState extends State<PinSetupPage> {
  String _pin = '';
  String _confirmPin = '';
  bool _isConfirming = false;
  bool _isSaving = false;
  String? _errorMessage;

  void _handleNumberPress(String number) {
    if (_isSaving) return;
    setState(() {
      _errorMessage = null;
      if (!_isConfirming) {
        if (_pin.length < 4) {
          _pin += number;
          if (_pin.length == 4) {
            Future.delayed(const Duration(milliseconds: 220), () {
              if (mounted) setState(() => _isConfirming = true);
            });
          }
        }
      } else if (_confirmPin.length < 4) {
        _confirmPin += number;
        if (_confirmPin.length == 4) {
          _verifyAndSubmit();
        }
      }
    });
  }

  void _handleBackspace() {
    if (_isSaving) return;
    setState(() {
      _errorMessage = null;
      if (!_isConfirming) {
        if (_pin.isNotEmpty) {
          _pin = _pin.substring(0, _pin.length - 1);
        }
      } else if (_confirmPin.isNotEmpty) {
        _confirmPin = _confirmPin.substring(0, _confirmPin.length - 1);
      } else {
        _isConfirming = false;
        if (_pin.isNotEmpty) {
          _pin = _pin.substring(0, _pin.length - 1);
        }
      }
    });
  }

  Future<void> _verifyAndSubmit() async {
    if (_pin != _confirmPin) {
      setState(() {
        _errorMessage = 'PINs do not match. Try again.';
        _confirmPin = '';
      });
      return;
    }

    setState(() => _isSaving = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final dashboardProvider = Provider.of<DashboardProvider>(context, listen: false);

      if (authProvider.token != null) {
        await dashboardProvider.fetchDashboardData(authProvider.token!);
      }

      await authProvider.setPin(_pin);

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => WelcomePage(name: authProvider.user?['name'] ?? 'Teacher'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to set PIN: $e';
          _pin = '';
          _confirmPin = '';
          _isConfirming = false;
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final currentLength = _isConfirming ? _confirmPin.length : _pin.length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 36),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: AppTheme.heroGradient(context),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isConfirming ? Icons.verified_user_rounded : Icons.lock_outline_rounded,
                size: 34,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            AppStatusPill(
              label: _isConfirming ? 'STEP 2 OF 2' : 'STEP 1 OF 2',
              color: colorScheme.primary,
            ),
            const SizedBox(height: 14),
            Text(
              _isConfirming ? 'Confirm Your PIN' : 'Create Security PIN',
              style: textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Text(
                _isConfirming
                    ? 'Re-enter your 4-digit PIN to confirm'
                    : 'Set a 4-digit PIN for quick daily sign-in',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(fontSize: 13),
              ),
            ),
            const Spacer(),
            PinDots(filled: currentLength, hasError: _errorMessage != null),
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                style: TextStyle(color: colorScheme.error, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ],
            const Spacer(),
            PinKeypad(
              disabled: _isSaving,
              onNumber: _handleNumberPress,
              onBackspace: _handleBackspace,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
