import 'package:flutter/material.dart';
import '../theme/repixel_theme.dart';

class ComparisonSliderWidget extends StatefulWidget {
  final String beforeUrl;
  final String afterUrl;
  final String beforeLabel;
  final String afterLabel;

  const ComparisonSliderWidget({
    super.key,
    required this.beforeUrl,
    required this.afterUrl,
    this.beforeLabel = 'Noisy',
    this.afterLabel = 'Reconstructed',
  });

  @override
  State<ComparisonSliderWidget> createState() => _ComparisonSliderWidgetState();
}

class _ComparisonSliderWidgetState extends State<ComparisonSliderWidget> {
  double _split = 0.5;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 230,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final splitPx = constraints.maxWidth * _split;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(widget.afterUrl, fit: BoxFit.cover),
                    ClipRect(
                      clipper: _LeftClipper(splitPx),
                      child: Image.network(widget.beforeUrl, fit: BoxFit.cover),
                    ),
                    Positioned(
                      left: splitPx - 1.5,
                      top: 0,
                      bottom: 0,
                      child: Container(width: 3, color: RePixelTheme.offWhite),
                    ),
                    Positioned(
                      left: 10,
                      top: 10,
                      child: _Tag(label: widget.beforeLabel),
                    ),
                    Positioned(
                      right: 10,
                      top: 10,
                      child: _Tag(label: widget.afterLabel),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        Slider(
          value: _split,
          activeColor: RePixelTheme.deepOliveTaupe,
          onChanged: (v) => setState(() => _split = v),
        ),
      ],
    );
  }
}

class _LeftClipper extends CustomClipper<Rect> {
  final double width;
  _LeftClipper(this.width);

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, width, size.height);

  @override
  bool shouldReclip(_LeftClipper oldClipper) => oldClipper.width != width;
}

class _Tag extends StatelessWidget {
  final String label;
  const _Tag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: RePixelTheme.charcoalBackground.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(color: RePixelTheme.offWhite, fontSize: 12),
      ),
    );
  }
}