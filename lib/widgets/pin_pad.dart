import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/theme.dart';

class PinDots extends StatelessWidget {
  final int length;
  final int filled;
  final bool hasError;

  const PinDots({
    super.key,
    this.length = 4,
    required this.filled,
    this.hasError = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final activeColor = hasError ? colorScheme.error : colorScheme.primary;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(length, (index) {
        final isActive = index < filled;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(horizontal: 10),
          width: isActive ? 20 : 18,
          height: isActive ? 20 : 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive ? activeColor : AppTheme.subtleSurface(context),
            border: Border.all(
              color: isActive ? activeColor : AppTheme.borderColor(context),
              width: 2,
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
        );
      }),
    );
  }
}

class PinKeypad extends StatelessWidget {
  final ValueChanged<String> onNumber;
  final VoidCallback onBackspace;
  final Widget? leftAction;
  final bool disabled;

  const PinKeypad({
    super.key,
    required this.onNumber,
    required this.onBackspace,
    this.leftAction,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: disabled,
      child: Opacity(
        opacity: disabled ? 0.5 : 1.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
          child: Column(
            children: [
              _row(context, const ['1', '2', '3']),
              const SizedBox(height: 14),
              _row(context, const ['4', '5', '6']),
              const SizedBox(height: 14),
              _row(context, const ['7', '8', '9']),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  leftAction ?? const SizedBox(width: 74, height: 74),
                  _digitButton(context, '0'),
                  _backspaceButton(context),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: digits.map((d) => _digitButton(context, d)).toList(),
    );
  }

  Widget _digitButton(BuildContext context, String digit) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: AppTheme.subtleSurface(context),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          HapticFeedback.selectionClick();
          onNumber(digit);
        },
        child: Container(
          width: 74,
          height: 74,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.borderColor(context)),
          ),
          child: Text(
            digit,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }

  Widget _backspaceButton(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          HapticFeedback.selectionClick();
          onBackspace();
        },
        child: SizedBox(
          width: 74,
          height: 74,
          child: Icon(
            Icons.backspace_outlined,
            size: 26,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
