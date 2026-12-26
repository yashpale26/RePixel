import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/denoise_job_model.dart';
import '../../services/denoise_api_service.dart';
import '../../theme/repixel_theme.dart';
import '../../widgets/denoise_studio_widgets.dart';
import 'ai_processing_screen.dart';
import 'noise_config_screen.dart';

class DenoiseWorkspaceScreen extends StatefulWidget {
  const DenoiseWorkspaceScreen({super.key});

  @override
  State<DenoiseWorkspaceScreen> createState() => _DenoiseWorkspaceScreenState();
}

class _DenoiseWorkspaceScreenState extends State<DenoiseWorkspaceScreen> {
  final ImagePicker _picker = ImagePicker();

  File? _selectedFile;
  Map<String, dynamic>? _uploadMeta;
  String? _referenceImageId;
  String? _referenceFileName;
  String _selectedModelVersion = 'dcae_v2';
  bool _uploading = false;

  Future<void> _pickImage(ImageSource source, {bool isReference = false}) async {
    final picked = await _picker.pickImage(source: source);
    if (picked == null) return;

    final file = File(picked.path);
    setState(() => _uploading = true);

    try {
      final resp = await DenoiseApiService.uploadImage(file);
      final uid = FirebaseAuth.instance.currentUser?.uid;

      if (uid != null && !isReference) {
        await FirebaseFirestore.instance
            .collection('images')
            .doc(resp['image_id'] as String)
            .set({
          'imageId': resp['image_id'],
          'userId': uid,
          'fileName': resp['file_name'],
          'width': resp['width'],
          'height': resp['height'],
          'format': resp['format'],
          'originalImageUrl': resp['image_url'],
          'uploadedAt': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;
      setState(() {
        if (isReference) {
          _referenceImageId = resp['image_id'] as String;
          _referenceFileName = resp['file_name'] as String;
        } else {
          _selectedFile = file;
          _uploadMeta = resp;
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<DenoiseJobModel?> _createPendingJob() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || _uploadMeta == null) return null;

    final jobRef = FirebaseFirestore.instance.collection('processing_jobs').doc();
    final job = DenoiseJobModel(
      jobId: jobRef.id,
      userId: uid,
      imageId: _uploadMeta!['image_id'] as String,
      fileName: _uploadMeta!['file_name'] as String,
      width: (_uploadMeta!['width'] as num).toInt(),
      height: (_uploadMeta!['height'] as num).toInt(),
      format: (_uploadMeta!['format'] as String).toUpperCase(),
      originalImageUrl: _uploadMeta!['image_url'] as String,
      referenceImageId: _referenceImageId,
      modelVersion: _selectedModelVersion,
      status: 'Pending',
    );
    await jobRef.set({
      ...job.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return job;
  }

  Future<void> _goToNoiseConfig() async {
    final job = await _createPendingJob();
    if (job == null || !mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => NoiseConfigScreen(job: job)),
    );
  }

  Future<void> _denoiseDirectly() async {
    final job = await _createPendingJob();
    if (job == null || !mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AiProcessingScreen(
          job: job.copyWith(
            applySyntheticNoise: false,
            modelVersion: _selectedModelVersion,
            status: 'Processing',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DenoiseStudioCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: RePixelTheme.darkTaupe.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.image_outlined, color: RePixelTheme.darkTaupe),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Select Your Image',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Upload a photo to inspect metadata, pick a model, or inject noise.',
                            style: TextStyle(fontSize: 12.5, color: Colors.black54),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  height: 220,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: RePixelTheme.silverGray.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: RePixelTheme.subtleBorder),
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    child: _uploading
                        ? const Center(
                      key: ValueKey('loading'),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 10),
                          Text('Uploading to RePixel...', style: TextStyle(fontSize: 12.5)),
                        ],
                      ),
                    )
                        : _selectedFile == null
                        ? const Center(
                      key: ValueKey('empty'),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.cloud_upload_outlined, size: 36, color: Colors.black45),
                          SizedBox(height: 6),
                          Text(
                            'IMAGE PREVIEW',
                            style: TextStyle(
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w600,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    )
                        : ClipRRect(
                      key: ValueKey(_selectedFile!.path),
                      borderRadius: BorderRadius.circular(15),
                      child: Image.file(_selectedFile!, fit: BoxFit.cover),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: denoiseStudioOutlinedStyle(),
                        onPressed: _uploading ? null : () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined, size: 18),
                        label: const Text('Gallery'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: denoiseStudioOutlinedStyle(),
                        onPressed: _uploading ? null : () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Camera'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            child: _uploadMeta == null
                ? const SizedBox.shrink()
                : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 14),
                DenoiseStudioCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.analytics_outlined, size: 18, color: RePixelTheme.darkTaupe),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Image Metadata & Pipeline Specs',
                              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                            ),
                          ),
                          DenoisePillBadge(
                            text: _referenceImageId != null ? 'Ref Ready' : 'No-Ref',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: RePixelTheme.subtleBorder),
                        ),
                        child: Column(
                          children: [
                            _MetadataRow(label: 'File Name', value: '${_uploadMeta!['file_name']}'),
                            const Divider(height: 1, color: RePixelTheme.subtleBorder),
                            _MetadataRow(
                              label: 'Resolution',
                              value: '${_uploadMeta!['width']} × ${_uploadMeta!['height']} px',
                            ),
                            const Divider(height: 1, color: RePixelTheme.subtleBorder),
                            _MetadataRow(
                              label: 'Format',
                              value: (_uploadMeta!['format'] as String).toUpperCase(),
                            ),
                            const Divider(height: 1, color: RePixelTheme.subtleBorder),
                            _MetadataRow(
                              label: 'Model Target',
                              value: '$_selectedModelVersion (128×128×3)',
                            ),
                            const Divider(height: 1, color: RePixelTheme.subtleBorder),
                            _MetadataRow(
                              label: 'Reference',
                              value: _referenceFileName ?? 'Optional (none selected)',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: denoiseStudioOutlinedStyle(),
                              onPressed: _uploading
                                  ? null
                                  : () => _pickImage(ImageSource.gallery, isReference: true),
                              icon: const Icon(Icons.rule_folder_outlined, size: 18),
                              label: Text(
                                _referenceFileName == null
                                    ? 'Select Reference (MSE/PSNR/SSIM)'
                                    : 'Change Reference Image',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              'Model Version',
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          DenoisePillBadge(text: _selectedModelVersion),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'dcae_v1',
                              label: Text('dcae_v1'),
                              icon: Icon(Icons.layers_outlined, size: 16),
                            ),
                            ButtonSegment(
                              value: 'dcae_v2',
                              label: Text('dcae_v2'),
                              icon: Icon(Icons.auto_awesome, size: 16),
                            ),
                          ],
                          selected: {_selectedModelVersion},
                          onSelectionChanged: (selection) {
                            setState(() => _selectedModelVersion = selection.first);
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        style: denoiseStudioOutlinedStyle(),
                        onPressed: _goToNoiseConfig,
                        icon: const Icon(Icons.tune_rounded, size: 18),
                        label: const Text('Configure Synthetic Noise'),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        style: denoiseStudioPrimaryStyle(),
                        onPressed: _denoiseDirectly,
                        icon: const Icon(Icons.auto_fix_high_rounded, size: 19),
                        label: const Text('DENOISE IMAGE'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  final String label;
  final String value;
  const _MetadataRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 106,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.black54,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: RePixelTheme.charcoalBackground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}