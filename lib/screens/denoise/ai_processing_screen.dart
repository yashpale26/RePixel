import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../models/denoise_job_model.dart';
import '../../services/denoise_api_service.dart';
import '../../theme/repixel_theme.dart';
import 'denoise_result_screen.dart';
import '../../widgets/denoise_studio_widgets.dart';

class AiProcessingScreen extends StatefulWidget {
  final DenoiseJobModel job;
  const AiProcessingScreen({super.key, required this.job});

  @override
  State<AiProcessingScreen> createState() => _AiProcessingScreenState();
}

class _AiProcessingScreenState extends State<AiProcessingScreen> with SingleTickerProviderStateMixin {
  String _status = 'Processing';
  String? _error;
  late final AnimationController _pulseCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _executeInference();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  String _cacheBustedUrl(String rawUrl) {
    final resolved = DenoiseApiService.resolveImageUrl(rawUrl);
    final sep = resolved.contains('?') ? '&' : '?';
    return '$resolved${sep}v=${widget.job.jobId}';
  }

  Future<void> _executeInference() async {
    final jobRef = FirebaseFirestore.instance
        .collection('processing_jobs')
        .doc(widget.job.jobId);

    try {
      final resp = await DenoiseApiService.runDenoise(
        imageId: widget.job.imageId,
        referenceImageId: widget.job.referenceImageId,
        applySyntheticNoise: widget.job.applySyntheticNoise,
        noiseType: widget.job.noiseType,
        noiseLevel: widget.job.noiseLevel,
        modelVersion: widget.job.modelVersion,
      );

      final rawMetrics = resp['metrics'] as Map<String, dynamic>?;
      final metrics = rawMetrics?.map(
            (k, v) => MapEntry(k, (v as num).toDouble()),
      );

      final completed = widget.job.copyWith(
        modelVersion: (resp['model_version'] as String?) ?? widget.job.modelVersion,
        status: 'Completed',
        noisyImageUrl: resp['noisy_image_url'] as String?,
        reconstructedImageUrl: resp['reconstructed_image_url'] as String?,
        processingTime: (resp['processing_time'] as num?)?.toDouble(),
        hasReference: (resp['has_reference'] as bool?) ?? false,
        metrics: metrics,
      );

      await jobRef.update({
        ...completed.toFirestore(),
        'completedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => DenoiseResultScreen(job: completed)),
      );
    } catch (e) {
      await jobRef.update({
        'modelVersion': widget.job.modelVersion,
        'status': 'Failed',
        'error': '$e',
      });
      if (!mounted) return;
      setState(() {
        _status = 'Failed';
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewUrl = _cacheBustedUrl(widget.job.originalImageUrl);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Processing'),
        backgroundColor: RePixelTheme.darkTaupe,
        foregroundColor: Colors.white,
      ),
      body: Container(
        width: double.infinity,
        color: RePixelTheme.dashboardBodyTint,
        child: Center(
          child: DenoiseStudioCard(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FadeTransition(
                  opacity: Tween<double>(begin: 0.72, end: 1.0).animate(_pulseCtrl),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(previewUrl, height: 156, width: 240, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 22),
                if (_error == null) ...[
                  const SizedBox(
                    width: 34,
                    height: 34,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Processing Image...',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Running residual autoencoder inference',
                    style: TextStyle(fontSize: 12.5, color: Colors.black54),
                  ),
                ] else ...[
                  const Icon(Icons.error_outline, size: 44, color: Colors.redAccent),
                  const SizedBox(height: 10),
                  Text(_error!, textAlign: TextAlign.center),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    DenoisePillBadge(text: 'Model: ${widget.job.modelVersion}'),
                    DenoisePillBadge(text: 'Status: $_status'),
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