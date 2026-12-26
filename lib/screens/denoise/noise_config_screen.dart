import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../models/denoise_job_model.dart';
import '../../services/denoise_api_service.dart';
import '../../theme/repixel_theme.dart';
import 'ai_processing_screen.dart';
import '../../widgets/denoise_studio_widgets.dart';



class NoiseConfigScreen extends StatefulWidget {
  final DenoiseJobModel job;
  const NoiseConfigScreen({super.key, required this.job});

  @override
  State<NoiseConfigScreen> createState() => _NoiseConfigScreenState();
}

class _NoiseConfigScreenState extends State<NoiseConfigScreen> {
  String _noiseType = 'gaussian';
  double _noiseLevel = 0.15;
  int _previewNonce = 0;
  String? _previewUrl;
  bool _loadingPreview = false;

  Future<void> _previewNoise() async {
    setState(() => _loadingPreview = true);
    try {
      final resp = await DenoiseApiService.previewNoise(
        imageId: widget.job.imageId,
        noiseType: _noiseType,
        noiseLevel: _noiseLevel,
      );
      if (!mounted) return;
      final base = DenoiseApiService.resolveImageUrl(
        resp['noisy_image_url'] as String,
      );
      _previewNonce += 1;
      final sep = base.contains('?') ? '&' : '?';
      setState(() {
        _previewUrl = '$base${sep}v=${widget.job.jobId}_$_previewNonce';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _loadingPreview = false);
    }
  }

  void _reset() {
    setState(() {
      _noiseType = 'gaussian';
      _noiseLevel = 0.15;
      _previewUrl = null;
    });
  }

  Future<void> _applyNoiseAndDenoise() async {
    final updated = widget.job.copyWith(
      modelVersion: widget.job.modelVersion,
      applySyntheticNoise: true,
      noiseType: _noiseType,
      noiseLevel: _noiseLevel,
      status: 'Processing',
    );
    await FirebaseFirestore.instance
        .collection('processing_jobs')
        .doc(updated.jobId)
        .update({
      'modelVersion': updated.modelVersion,
      'applySyntheticNoise': true,
      'noiseType': _noiseType,
      'noiseLevel': _noiseLevel,
      'status': 'Processing',
    });
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => AiProcessingScreen(job: updated)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: const Text('Noise Configuration'),
          backgroundColor: RePixelTheme.darkTaupe,
          foregroundColor: Colors.white,
        ),
        body: Container(
          color: RePixelTheme.dashboardBodyTint,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            child: DenoiseStudioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Synthetic Degradation',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      DenoisePillBadge(text: widget.job.modelVersion),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: _noiseType,
                    decoration: InputDecoration(
                      labelText: 'Noise Type',
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.75),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'gaussian', child: Text('Gaussian')),
                      DropdownMenuItem(value: 'salt_and_pepper', child: Text('Salt-and-Pepper')),
                      DropdownMenuItem(value: 'speckle', child: Text('Speckle')),
                    ],
                    onChanged: (v) => setState(() => _noiseType = v ?? 'gaussian'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Noise Level', style: TextStyle(fontWeight: FontWeight.w600)),
                      DenoisePillBadge(text: _noiseLevel.toStringAsFixed(2)),
                    ],
                  ),
                  Slider(
                    value: _noiseLevel,
                    min: 0.05,
                    max: 0.90,
                    activeColor: RePixelTheme.darkTaupe,
                    onChanged: (v) => setState(() => _noiseLevel = v),
                  ),
                  OutlinedButton.icon(
                    style: denoiseStudioOutlinedStyle(),
                    onPressed: _loadingPreview ? null : _previewNoise,
                    icon: _loadingPreview
                        ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                        : const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Preview Noisy Image'),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    height: 220,
                    decoration: BoxDecoration(
                      color: RePixelTheme.silverGray.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: RePixelTheme.subtleBorder),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      child: _loadingPreview
                          ? const Center(key: ValueKey('p_load'), child: CircularProgressIndicator())
                          : _previewUrl == null
                          ? const Center(
                        key: ValueKey('p_empty'),
                        child: Text(
                          'NOISY IMAGE PREVIEW',
                          style: TextStyle(
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w600,
                            color: Colors.black54,
                          ),
                        ),
                      )
                          : ClipRRect(
                        key: ValueKey(_previewUrl),
                        borderRadius: BorderRadius.circular(15),
                        child: Image.network(
                          _previewUrl!,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    style: denoiseStudioPrimaryStyle(),
                    onPressed: _applyNoiseAndDenoise,
                    icon: const Icon(Icons.auto_fix_high_rounded, size: 19),
                    label: const Text('APPLY NOISE & DENOISE'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: denoiseStudioOutlinedStyle(),
                    onPressed: _reset,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('RESET'),
                  ),
                ],
              ),
            ),
          ),
        ),
    );
  }
}