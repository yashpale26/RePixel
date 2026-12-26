import 'package:flutter/material.dart';
import '../theme/repixel_theme.dart';

class DenoiseStudioCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry padding;

  const DenoiseStudioCard({
    super.key,
    required this.child,
    this.margin,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: RePixelTheme.lightTintCard,
      margin: margin ?? EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: RePixelTheme.subtleBorder),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class DenoisePillBadge extends StatelessWidget {
  final String text;
  const DenoisePillBadge({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: RePixelTheme.darkTaupe.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: RePixelTheme.charcoalBackground,
        ),
      ),
    );
  }
}

class DenoiseMetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const DenoiseMetaChip({super.key, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: RePixelTheme.subtleBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: RePixelTheme.darkTaupe),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

ButtonStyle denoiseStudioPrimaryStyle() {
  return ElevatedButton.styleFrom(
    minimumSize: const Size.fromHeight(48),
    backgroundColor: RePixelTheme.darkTaupe,
    foregroundColor: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    textStyle: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.4),
  );
}

ButtonStyle denoiseStudioOutlinedStyle() {
  return OutlinedButton.styleFrom(
    minimumSize: const Size.fromHeight(46),
    foregroundColor: RePixelTheme.charcoalBackground,
    side: const BorderSide(color: RePixelTheme.subtleBorder),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
    textStyle: const TextStyle(fontWeight: FontWeight.w600),
  );
}