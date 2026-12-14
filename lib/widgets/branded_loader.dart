import 'package:flutter/material.dart';

class BrandedLoader extends StatefulWidget {
  final String? message;
  const BrandedLoader({super.key, this.message});

  @override
  State<BrandedLoader> createState() => _BrandedLoaderState();
}

class _BrandedLoaderState extends State<BrandedLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(
                width: 62,
                height: 62,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  value: 1,
                  valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary.withValues(alpha: 0.16)),
                ),
              ),
              RotationTransition(
                turns: _controller,
                child: SizedBox(
                  width: 62,
                  height: 62,
                  child: CircularProgressIndicator(
                    strokeWidth: 3.5,
                    value: 0.32,
                    strokeCap: StrokeCap.round,
                    valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
                  ),
                ),
              ),
              Icon(Icons.school_rounded, color: colorScheme.primary, size: 24),
            ],
          ),
          if (widget.message != null) ...[
            const SizedBox(height: 18),
            Text(
              widget.message!,
              style: TextStyle(
                fontSize: 13,
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
