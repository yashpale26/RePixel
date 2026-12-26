import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../../models/denoise_job_model.dart';
import '../../services/denoise_api_service.dart';
import '../../theme/repixel_theme.dart';
import '../../widgets/comparison_slider_widget.dart';
import '../../widgets/denoise_studio_widgets.dart';

class DenoiseResultScreen extends StatefulWidget {
  final DenoiseJobModel job;
  const DenoiseResultScreen({super.key, required this.job});

  @override
  State<DenoiseResultScreen> createState() => _DenoiseResultScreenState();
}

class _DenoiseResultScreenState extends State<DenoiseResultScreen> {
  String? _explanation;
  bool _loadingExplanation = false;
  bool _showRawAi = false;

  Future<void> _fetchExplanation() async {
    setState(() => _loadingExplanation = true);
    try {
      final text = await DenoiseApiService.explainMetrics(
        metrics: widget.job.metrics,
        noiseType: widget.job.applySyntheticNoise ? widget.job.noiseType : 'none',
        noiseLevel: widget.job.applySyntheticNoise ? widget.job.noiseLevel : 0.0,
        modelVersion: widget.job.modelVersion,
      );
      if (mounted) setState(() => _explanation = text);
    } finally {
      if (mounted) setState(() => _loadingExplanation = false);
    }
  }

  Future<void> _saveToHistory() async {
    await FirebaseFirestore.instance
        .collection('processing_jobs')
        .doc(widget.job.jobId)
        .set({
      ...widget.job.toFirestore(),
      'savedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Result saved to Firestore history.')),
    );
  }

  Future<void> _downloadResult() async {
    final url = widget.job.reconstructedImageUrl;
    if (url == null) return;
    final resp = await http.get(Uri.parse(DenoiseApiService.resolveImageUrl(url)));
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/${widget.job.jobId}_reconstructed.png');
    await file.writeAsBytes(resp.bodyBytes);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved locally: ${file.path}')),
    );
  }

  String _busted(String raw) {
    final resolved = DenoiseApiService.resolveImageUrl(raw);
    final sep = resolved.contains('?') ? '&' : '?';
    return '$resolved${sep}v=${widget.job.jobId}';
  }

  @override
  Widget build(BuildContext context) {
    final origUrl = _busted(widget.job.originalImageUrl);
    final noisyUrl = _busted(widget.job.noisyImageUrl ?? widget.job.originalImageUrl);
    final reconUrl = _busted(widget.job.reconstructedImageUrl ?? widget.job.originalImageUrl);
    final m = widget.job.metrics;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Denoising Results'),
        backgroundColor: RePixelTheme.darkTaupe,
        foregroundColor: Colors.white,
      ),
      body: Container(
        color: RePixelTheme.dashboardBodyTint,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DenoiseStudioCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Interactive Comparison',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: DenoisePillBadge(text: widget.job.modelVersion),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: ComparisonSliderWidget(beforeUrl: noisyUrl, afterUrl: reconUrl),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _ImageCard(label: 'Original Image', url: origUrl),
              _ImageCard(label: 'Noisy Image', url: noisyUrl),
              _ImageCard(label: 'Reconstructed Image', url: reconUrl),
              DenoiseStudioCard(
                child: widget.job.hasReference && m != null
                    ? _FormattedMetricsSection(
                  metrics: m,
                  processingTime: widget.job.processingTime ?? 0,
                )
                    : const Row(
                  children: [
                    Icon(Icons.info_outline, color: RePixelTheme.darkTaupe),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'No-reference denoising: true MSE, PSNR, and SSIM require a clean reference image.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: denoiseStudioOutlinedStyle(),
                onPressed: _loadingExplanation ? null : _fetchExplanation,
                icon: _loadingExplanation
                    ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : const Icon(Icons.auto_awesome_outlined, size: 18),
                label: Text(
                  _loadingExplanation ? 'Explaining...' : 'Explain Metrics (OpenRouter AI)',
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                child: _explanation == null
                    ? const SizedBox.shrink()
                    : Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _FormattedAiExplanationCard(
                    rawText: _explanation!,
                    metrics: m,
                    modelVersion: widget.job.modelVersion,
                    showRaw: _showRawAi,
                    onToggleRaw: () => setState(() => _showRawAi = !_showRawAi),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: denoiseStudioPrimaryStyle(),
                      onPressed: _saveToHistory,
                      icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                      label: const Text('SAVE'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: denoiseStudioOutlinedStyle(),
                      onPressed: _downloadResult,
                      icon: const Icon(Icons.download_outlined, size: 18),
                      label: const Text('DOWNLOAD'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormattedMetricsSection extends StatelessWidget {
  final Map<String, double> metrics;
  final double processingTime;

  const _FormattedMetricsSection({
    required this.metrics,
    required this.processingTime,
  });

  @override
  Widget build(BuildContext context) {
    final mse = metrics['mse'] ?? 0;
    final psnr = metrics['psnr'] ?? 0;
    final ssim = metrics['ssim'] ?? 0;

    final verdict = psnr >= 30 && ssim >= 0.90
        ? 'High Fidelity'
        : (psnr >= 24 && ssim >= 0.78 ? 'Balanced' : 'Needs Tuning');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Image Quality Metrics (Reference Available)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            DenoisePillBadge(text: verdict),
          ],
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.9,
          children: [
            _MetricTile(label: 'MSE', value: mse.toStringAsFixed(5), hint: 'Lower is better'),
            _MetricTile(label: 'PSNR', value: '${psnr.toStringAsFixed(2)} dB', hint: 'Higher is sharper'),
            _MetricTile(label: 'SSIM', value: ssim.toStringAsFixed(4), hint: 'Structure (0–1)'),
            _MetricTile(label: 'Time', value: '${processingTime.toStringAsFixed(3)}s', hint: 'Inference latency'),
          ],
        ),
        const SizedBox(height: 14),
        const Text(
          'Metric Benchmark Graph',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        ),
        const SizedBox(height: 8),
        _MetricBarGraph(
          psnr: psnr,
          ssim: ssim,
          mse: mse,
          processingTime: processingTime,
        ),
      ],
    );
  }
}

class _MetricBarGraph extends StatelessWidget {
  final double psnr;
  final double ssim;
  final double mse;
  final double processingTime;

  const _MetricBarGraph({
    required this.psnr,
    required this.ssim,
    required this.mse,
    required this.processingTime,
  });

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('PSNR', '${psnr.toStringAsFixed(2)} dB', (psnr / 40.0).clamp(0.0, 1.0), RePixelTheme.darkTaupe),
      ('SSIM', ssim.toStringAsFixed(4), ssim.clamp(0.0, 1.0), const Color(0xFF2E6F65)),
      ('Detail Retention (1-MSE)', (1.0 - mse.clamp(0.0, 1.0)).toStringAsFixed(3), (1.0 - mse).clamp(0.0, 1.0), const Color(0xFF5A6B7C)),
      ('Speed Score', '${processingTime.toStringAsFixed(2)}s', (1.0 / (1.0 + processingTime)).clamp(0.0, 1.0), const Color(0xFF8C6239)),
    ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: RePixelTheme.subtleBorder),
      ),
      child: Column(
        children: rows.map((r) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(r.$1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                    Text(r.$2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: r.$3),
                    duration: const Duration(milliseconds: 550),
                    curve: Curves.easeOutCubic,
                    builder: (_, val, __) => LinearProgressIndicator(
                      value: val,
                      minHeight: 8,
                      backgroundColor: RePixelTheme.silverGray.withValues(alpha: 0.5),
                      valueColor: AlwaysStoppedAnimation<Color>(r.$4),
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String hint;

  const _MetricTile({required this.label, required this.value, required this.hint});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: RePixelTheme.subtleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(fontSize: 11.5, color: Colors.black54, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
          Text(hint, style: const TextStyle(fontSize: 10.5, color: Colors.black45)),
        ],
      ),
    );
  }
}

class _FormattedAiExplanationCard extends StatelessWidget {
  final String rawText;
  final Map<String, double>? metrics;
  final String modelVersion;
  final bool showRaw;
  final VoidCallback onToggleRaw;

  const _FormattedAiExplanationCard({
    required this.rawText,
    required this.metrics,
    required this.modelVersion,
    required this.showRaw,
    required this.onToggleRaw,
  });

  String _stripMarkdown(String input) {
    return input
        .replaceAll(RegExp(r'\*\*|__'), '')
        .replaceAll('`', '')
        .replaceFirst(RegExp(r'^#{1,6}\s*'), '')
        .trim();
  }

  List<(String title, List<String> lines)> _parseSections(String text) {
    final rawLines = text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final sections = <(String, List<String>)>[];
    String currentTitle = 'Executive Summary';
    final currentLines = <String>[];

    void flush() {
      if (currentLines.isNotEmpty) {
        sections.add((currentTitle, List<String>.from(currentLines)));
        currentLines.clear();
      }
    }

    for (final rawLine in rawLines) {
      final cleaned = _stripMarkdown(rawLine);
      final headerMatch = RegExp(r'^([A-Za-z][A-Za-z0-9 /()-]{1,36}):\s*(.*)$')
          .firstMatch(cleaned);

      final isHeading = headerMatch != null &&
          !cleaned.toLowerCase().startsWith('model ') &&
          !cleaned.toLowerCase().startsWith('noise ') &&
          !cleaned.toLowerCase().startsWith('metrics ');

      if (isHeading && currentLines.isNotEmpty && cleaned.length < 70) {
        flush();
        currentTitle = headerMatch.group(1)!.trim();
        final remainder = headerMatch.group(2)!.trim();
        if (remainder.isNotEmpty) currentLines.add(remainder);
      } else {
        currentLines.add(cleaned.replaceFirst(RegExp(r'^[-*•]\s*'), '').trim());
      }
    }

    flush();
    return sections.isEmpty
        ? [('AI Diagnostic Report', [_stripMarkdown(text)])]
        : sections;
  }

  List<InlineSpan> _buildRichSpans(String line) {
    final match = RegExp(r'^([A-Za-z0-9_ -]{2,24}:)\s*(.+)$').firstMatch(line);
    if (match == null) {
      return [TextSpan(text: line)];
    }
    return [
      TextSpan(
        text: '${match.group(1)} ',
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          color: RePixelTheme.charcoalBackground,
        ),
      ),
      TextSpan(text: match.group(2)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final sections = _parseSections(rawText);
    final hasMetrics = metrics != null && metrics!.isNotEmpty;
    final mse = metrics?['mse'] ?? 0.0;
    final psnr = metrics?['psnr'] ?? 0.0;
    final ssim = metrics?['ssim'] ?? 0.0;

    return DenoiseStudioCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, size: 20, color: RePixelTheme.darkTaupe),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'AI Analytics Report',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                ),
              ),
              TextButton(
                onPressed: onToggleRaw,
                child: Text(showRaw ? 'Formatted' : 'Raw'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (showRaw)
            SelectableText(rawText, style: const TextStyle(height: 1.45, fontSize: 13))
          else ...[
            _ReportGraphCard(
              modelVersion: modelVersion,
              hasMetrics: hasMetrics,
              psnr: psnr,
              ssim: ssim,
              mse: mse,
            ),
            const SizedBox(height: 12),
            ...sections.map(
                  (sec) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: RePixelTheme.subtleBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sec.$1,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: RePixelTheme.charcoalBackground,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...sec.$2.map(
                          (line) => Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: Icon(Icons.circle, size: 6, color: RePixelTheme.darkTaupe),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: const TextStyle(
                                    height: 1.45,
                                    fontSize: 13.5,
                                    color: Colors.black87,
                                  ),
                                  children: _buildRichSpans(line),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReportGraphCard extends StatelessWidget {
  final String modelVersion;
  final bool hasMetrics;
  final double psnr;
  final double ssim;
  final double mse;

  const _ReportGraphCard({
    required this.modelVersion,
    required this.hasMetrics,
    required this.psnr,
    required this.ssim,
    required this.mse,
  });

  @override
  Widget build(BuildContext context) {
    final bars = [
      ('PSNR', hasMetrics ? '${psnr.toStringAsFixed(1)} dB' : 'N/A', hasMetrics ? (psnr / 40).clamp(0.0, 1.0) : 0.0),
      ('SSIM', hasMetrics ? ssim.toStringAsFixed(3) : 'N/A', hasMetrics ? ssim.clamp(0.0, 1.0) : 0.0),
      ('1 - MSE', hasMetrics ? (1 - mse).clamp(0.0, 1.0).toStringAsFixed(3) : 'N/A', hasMetrics ? (1 - mse).clamp(0.0, 1.0) : 0.0),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: RePixelTheme.subtleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Quality Metric Graph',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                ),
              ),
              DenoisePillBadge(text: modelVersion),
            ],
          ),
          const SizedBox(height: 10),
          ...bars.map(
                (b) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(b.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5))),
                      Text(b.$2, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: b.$3,
                      minHeight: 9,
                      backgroundColor: RePixelTheme.silverGray.withValues(alpha: 0.45),
                      valueColor: const AlwaysStoppedAnimation<Color>(RePixelTheme.darkTaupe),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (!hasMetrics)
            const Text(
              'No reference image was attached, so metric bars sit at 0 until MSE/PSNR/SSIM are computed.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
        ],
      ),
    );
  }
}

class _ImageCard extends StatelessWidget {
  final String label;
  final String url;
  const _ImageCard({required this.label, required this.url});

  @override
  Widget build(BuildContext context) {
    return DenoiseStudioCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(url, height: 158, width: double.infinity, fit: BoxFit.cover),
          ),
        ],
      ),
    );
  }
}
