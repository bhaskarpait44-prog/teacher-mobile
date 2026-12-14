import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../utils/helpers.dart';
import '../utils/theme.dart';
import '../widgets/branded_loader.dart';
import '../widgets/pin_pad.dart';

class PinLoginPage extends StatefulWidget {
  const PinLoginPage({super.key});

  @override
  State<PinLoginPage> createState() => _PinLoginPageState();
}

class _PinLoginPageState extends State<PinLoginPage> {
  String _pin = '';
  String? _errorMessage;
  bool _isLoading = false;

  void _handleNumberPress(String number) {
    if (_isLoading) return;
    if (_pin.length < 4) {
      setState(() {
        _errorMessage = null;
        _pin += number;
      });
      if (_pin.length == 4) {
        _verifyPin();
      }
    }
  }

  void _handleBackspace() {
    if (_isLoading || _pin.isEmpty) return;
    setState(() {
      _errorMessage = null;
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  Future<void> _verifyPin() async {
    setState(() => _isLoading = true);
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final dashboardProvider = Provider.of<DashboardProvider>(context, listen: false);

      final success = await authProvider.verifyPin(
        _pin,
        onSuccess: () async {
          if (authProvider.token != null) {
            await dashboardProvider.fetchDashboardData(authProvider.token!);
          }
        },
      );

      if (!success && mounted) {
        setState(() {
          _errorMessage = 'Incorrect PIN. Please try again.';
          _pin = '';
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Unable to unlock. Please try again.';
          _pin = '';
          _isLoading = false;
        });
      }
    }
  }

  void _showForgotPinDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset App PIN?', style: TextStyle(fontWeight: FontWeight.w800)),
        content: const Text('You will be signed out and can create a new PIN after signing in with your password.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Provider.of<AuthProvider>(context, listen: false).logout(context);
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final authProvider = Provider.of<AuthProvider>(context);
    final userName = authProvider.user?['name'] ?? 'Teacher';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 36),
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                gradient: AppTheme.heroGradient(context),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: colorScheme.primary.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                getInitials(userName),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Welcome back',
              style: textTheme.bodyMedium?.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              userName,
              style: textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Enter your 4-digit PIN to unlock',
              style: textTheme.bodyMedium?.copyWith(fontSize: 13),
            ),
            const Spacer(),
            if (_isLoading)
              const BrandedLoader(message: 'Unlocking...')
            else
              PinDots(filled: _pin.length, hasError: _errorMessage != null),
            if (_errorMessage != null) ...[
              const SizedBox(height: 18),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 32),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: colorScheme.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colorScheme.error,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const Spacer(),
            PinKeypad(
              disabled: _isLoading,
              onNumber: _handleNumberPress,
              onBackspace: _handleBackspace,
              leftAction: Tooltip(
                message: 'Forgot PIN',
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _showForgotPinDialog,
                  child: SizedBox(
                    width: 74,
                    height: 74,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.help_outline_rounded, size: 22, color: colorScheme.onSurfaceVariant),
                        const SizedBox(height: 2),
                        Text('Forgot', style: TextStyle(fontSize: 10, color: colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
