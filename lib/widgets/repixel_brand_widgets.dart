import 'package:flutter/material.dart';
import '../theme/repixel_theme.dart';

class RePixelLogoBadge extends StatelessWidget {
  final double size;
  final double? rotationAngle;
  final bool showBorder;

  const RePixelLogoBadge({
    super.key,
    this.size = 76,
    this.rotationAngle,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    Widget badge = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.08),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: showBorder ? RePixelTheme.duoToneTaupeSilver : null,
        color: showBorder ? null : RePixelTheme.offWhite,
        boxShadow: [
          BoxShadow(
            color: RePixelTheme.charcoalBackground.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: RePixelTheme.offWhite,
        ),
        padding: EdgeInsets.all(size * 0.12),
        child: Image.asset(
          'assets/images/app_logo.png',
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Icon(
            Icons.auto_awesome_mosaic_rounded,
            size: size * 0.45,
            color: RePixelTheme.deepOliveTaupe,
          ),
        ),
      ),
    );

    if (rotationAngle != null) {
      badge = Transform.rotate(angle: rotationAngle!, child: badge);
    }
    return badge;
  }
}

class RePixelBrandRow extends StatelessWidget {
  final Color textColor;

  const RePixelBrandRow({
    super.key,
    this.textColor = RePixelTheme.offWhite,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const RePixelLogoBadge(size: 46),
        const SizedBox(width: 12),
        Text(
          'RePixel',
          style: TextStyle(
            color: textColor,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}