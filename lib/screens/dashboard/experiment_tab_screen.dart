import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/experiment_model.dart';
import '../../services/denoise_api_service.dart';
import '../../services/experiment_pdf_service.dart';
import '../../theme/repixel_theme.dart';
import '../../widgets/denoise_studio_widgets.dart';

class ExperimentTabScreen extends StatefulWidget {
  const ExperimentTabScreen({super.key});

  @override
  State<ExperimentTabScreen> createState() => _ExperimentTabScreenState();
}

class _ExperimentTabScreenState extends State<ExperimentTabScreen> {
  final ImagePicker _picker = ImagePicker();
  final _nameCtrl = TextEditingController(text: 'Experiment 01');

  List<File> _pickedFiles = [];
  String _noiseType = 'gaussian';
  String _intensity = 'Medium';
  int _latentDim = 64;
  String _modelVersion = 'dcae_v2';
  String _chartMetric = 'PSNR';
  bool _logJobsToAnalytics = true;
  bool _showForm = true;
  bool _running = false;
  bool _exportingPdf = false;
  String _progressText = '';

  static const Map<String, double> _intensityLevels = {
    'Low': 0.05,
    'Medium': 0.15,
    'High': 0.30,
  };

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final files = await _picker.pickMultiImage();
    if (files.isEmpty || !mounted) return;
    setState(() {
      _pickedFiles = files.take(6).map((x) => File(x.path)).toList();
    });
  }

  Future<void> _runExperiment() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in to run an experiment.')),
        );
      }
      return;
    }

    if (_pickedFiles.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Select at least one image first.')),
        );
      }
      return;
    }

    final name = _nameCtrl.text.trim().isEmpty ? 'Experiment Run' : _nameCtrl.text.trim();
    final noiseLevel = _intensityLevels[_intensity] ?? 0.15;
    final docRef = FirebaseFirestore.instance.collection('experiments').doc();

    final initial = ExperimentModel(
      experimentId: docRef.id,
      userId: uid,
      name: name,
      noiseType: _noiseType,
      noiseIntensityLabel: _intensity,
      noiseLevel: noiseLevel,
      latentDim: _latentDim,
      modelVersion: _modelVersion,
      status: 'Running',
    );

    await docRef.set({
      ...initial.toFirestore(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;
    setState(() {
      _running = true;
      _progressText = 'Uploading 0/${_pickedFiles.length}...';
    });

    try {
      double sumMse = 0, sumPsnr = 0, sumSsim = 0, sumTime = 0;
      int metricCount = 0;
      final serverImageIds = <String>[];

      for (var i = 0; i < _pickedFiles.length; i++) {
        final file = _pickedFiles[i];
        if (mounted) {
          setState(() => _progressText = 'Uploading & running ${i + 1}/${_pickedFiles.length}...');
        }

        final uploadResp = await DenoiseApiService.uploadImage(file);
        final imageId = uploadResp['image_id'] as String;
        serverImageIds.add(imageId);

        final resp = await DenoiseApiService.runDenoise(
          imageId: imageId,
          referenceImageId: imageId,
          applySyntheticNoise: true,
          noiseType: _noiseType,
          noiseLevel: noiseLevel,
          modelVersion: _modelVersion,
        );

        final procTime = ((resp['processing_time'] as num?) ?? 0).toDouble();
        sumTime += procTime;

        final rawMetrics = resp['metrics'] as Map<String, dynamic>?;
        Map<String, double>? parsedMetrics;
        if (rawMetrics != null && rawMetrics.isNotEmpty) {
          parsedMetrics = rawMetrics.map((k, v) => MapEntry(k, (v as num).toDouble()));
          sumMse += parsedMetrics['mse'] ?? 0;
          sumPsnr += parsedMetrics['psnr'] ?? 0;
          sumSsim += parsedMetrics['ssim'] ?? 0;
          metricCount += 1;
        }

        if (_logJobsToAnalytics) {
          await FirebaseFirestore.instance.collection('processing_jobs').add({
            'userId': uid,
            'experimentId': docRef.id,
            'imageId': imageId,
            'fileName': uploadResp['file_name'] ?? file.uri.pathSegments.last,
            'width': (uploadResp['width'] as num?)?.toInt() ?? 0,
            'height': (uploadResp['height'] as num?)?.toInt() ?? 0,
            'format': (uploadResp['format'] as String?) ?? 'PNG',
            'originalImageUrl': uploadResp['image_url'] ?? '',
            'noisyImageUrl': resp['noisy_image_url'],
            'reconstructedImageUrl': resp['reconstructed_image_url'],
            'applySyntheticNoise': true,
            'noiseType': _noiseType,
            'noiseLevel': noiseLevel,
            'modelVersion': (resp['model_version'] as String?) ?? _modelVersion,
            'status': 'Completed',
            'processingTime': procTime,
            'hasReference': (resp['has_reference'] as bool?) ?? (parsedMetrics != null),
            'metrics': parsedMetrics,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }

      final n = _pickedFiles.length;
      final avgMse = metricCount > 0 ? sumMse / metricCount : null;
      final avgPsnr = metricCount > 0 ? sumPsnr / metricCount : null;
      final avgSsim = metricCount > 0 ? sumSsim / metricCount : null;
      final avgTime = sumTime / n;

      String summary;
      try {
        summary = await DenoiseApiService.explainMetrics(
          metrics: metricCount > 0
              ? {'mse': avgMse ?? 0, 'psnr': avgPsnr ?? 0, 'ssim': avgSsim ?? 0}
              : null,
          noiseType: _noiseType,
          noiseLevel: noiseLevel,
          modelVersion: '$_modelVersion (latent_dim=$_latentDim)',
        );
      } catch (_) {
        summary =
        'Evaluated $n selected image(s) using $_modelVersion (latent $_latentDim) on $_noiseType ($_intensity).';
      }

      await docRef.update({
        'status': 'Completed',
        'sampleCount': n,
        'imageIds': serverImageIds,
        'avgMse': avgMse,
        'avgPsnr': avgPsnr,
        'avgSsim': avgSsim,
        'avgProcessingTime': avgTime,
        'summary': summary,
        'completedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      await docRef.update({'status': 'Failed', 'error': '$e'});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _running = false;
          _progressText = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return const Center(child: Text('Sign in to manage experiments.'));
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('experiments')
        .where('userId', isEqualTo: uid)
        .snapshots(),
    builder: (context, snap) {
      final items = <ExperimentModel>[];
      if (snap.hasData) {
        for (final doc in snap.data!.docs) {
          try {
            items.add(ExperimentModel.fromDoc(doc));
          } catch (_) {}
        }
        items.sort(
              (a, b) => (b.createdAt?.millisecondsSinceEpoch ?? 0)
              .compareTo(a.createdAt?.millisecondsSinceEpoch ?? 0),
        );
      }

      final completed = items.where((e) => e.status == 'Completed').toList();

      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          if (snap.hasError) ...[
            DenoiseStudioCard(
              margin: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Firestore error: ${snap.error}',
                style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
              ),
            ),
          ],
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: denoiseStudioPrimaryStyle(),
                  onPressed: () => setState(() => _showForm = !_showForm),
                  icon: Icon(_showForm ? Icons.expand_less : Icons.add),
                  label: Text(_showForm ? 'HIDE FORM' : 'NEW EXPERIMENT'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: denoiseStudioOutlinedStyle(),
                  onPressed: items.isEmpty || _exportingPdf
                      ? null
                      : () async {
                    setState(() => _exportingPdf = true);
                    try {
                      await ExperimentPdfService.shareExperimentReport(experiments: items);
                    } finally {
                      if (mounted) setState(() => _exportingPdf = false);
                    }
                  },
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('PDF'),
                ),
              ),
            ],
          ),
          if (_showForm) ...[
            const SizedBox(height: 12),
            DenoiseStudioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Configure Experiment',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Experiment Name',
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.75),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    style: denoiseStudioOutlinedStyle(),
                    onPressed: _running ? null : _pickImages,
                    icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                    label: Text(
                      _pickedFiles.isEmpty
                          ? 'Select Images for Benchmark'
                          : 'Change Images (${_pickedFiles.length} selected)',
                    ),
                  ),
                  if (_pickedFiles.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 76,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _pickedFiles.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) => Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(
                                _pickedFiles[i],
                                width: 76,
                                height: 76,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 2,
                              right: 2,
                              child: InkWell(
                                onTap: _running
                                    ? null
                                    : () => setState(() => _pickedFiles.removeAt(i)),
                                child: const CircleAvatar(
                                  radius: 10,
                                  backgroundColor: Colors.black87,
                                  child: Icon(Icons.close, size: 12, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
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
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          value: _latentDim,
                          decoration: InputDecoration(
                            labelText: 'Latent Dim',
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.75),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          items: const [32, 64, 128]
                              .map((d) => DropdownMenuItem(value: d, child: Text('$d')))
                              .toList(),
                          onChanged: (v) => setState(() => _latentDim = v ?? 64),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _intensity,
                          decoration: InputDecoration(
                            labelText: 'Noise Intensity',
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.75),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          items: _intensityLevels.keys
                              .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                              .toList(),
                          onChanged: (v) => setState(() => _intensity = v ?? 'Medium'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _modelVersion,
                    decoration: InputDecoration(
                      labelText: 'Model Configuration',
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.75),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'dcae_v1', child: Text('dcae_v1 (Baseline)')),
                      DropdownMenuItem(value: 'dcae_v2', child: Text('dcae_v2 (Residual U-Net)')),
                    ],
                    onChanged: (v) => setState(() => _modelVersion = v ?? 'dcae_v2'),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Include runs in Analytics Dashboard', style: TextStyle(fontSize: 13)),
                    value: _logJobsToAnalytics,
                    activeColor: RePixelTheme.darkTaupe,
                    onChanged: _running ? null : (v) => setState(() => _logJobsToAnalytics = v),
                  ),
                  const Text(
                    'Images upload to your FastAPI server right before inference. Latent dimension selects a pre-trained config rather than resizing weights at runtime.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    style: denoiseStudioPrimaryStyle(),
                    onPressed: _running ? null : _runExperiment,
                    icon: _running
                        ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                        : const Icon(Icons.play_arrow_rounded),
                    label: Text(_running ? _progressText : 'RUN EXPERIMENT'),
                  ),
                ],
              ),
            ),
          ],
          if (completed.isNotEmpty) ...[
            const SizedBox(height: 14),
            DenoiseStudioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Experiment Comparison',
                          style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'PSNR', label: Text('PSNR')),
                          ButtonSegment(value: 'SSIM', label: Text('SSIM')),
                        ],
                        selected: {_chartMetric},
                        onSelectionChanged: (s) => setState(() => _chartMetric = s.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 195,
                    child: BarChart(
                      BarChartData(
                        maxY: _chartMetric == 'PSNR' ? 40 : 1.0,
                        barGroups: List.generate(completed.take(6).length, (i) {
                          final exp = completed[i];
                          final val = _chartMetric == 'PSNR' ? (exp.avgPsnr ?? 0) : (exp.avgSsim ?? 0);
                          return BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: val,
                                width: 20,
                                borderRadius: BorderRadius.circular(5),
                                color: exp.modelVersion == 'dcae_v2'
                                    ? RePixelTheme.darkTaupe
                                    : const Color(0xFF5A6B7C),
                              ),
                            ],
                          );
                        }),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) {
                                final idx = v.toInt();
                                if (idx < 0 || idx >= completed.take(6).length) return const SizedBox();
                                return Text('L${completed[idx].latentDim}', style: const TextStyle(fontSize: 10.5));
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          const Text('PREVIOUS EXPERIMENTS', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.5)),
          const SizedBox(height: 8),
          if (items.isEmpty && snap.connectionState != ConnectionState.waiting)
            const DenoiseStudioCard(
              child: Text('No experiments yet. Pick images above and tap RUN EXPERIMENT.'),
            ),
          ...items.map(
                (exp) => DenoiseStudioCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(exp.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${exp.modelVersion} • Latent ${exp.latentDim} • ${exp.noiseType} (${exp.noiseIntensityLabel})\n'
                      'PSNR: ${exp.avgPsnr?.toStringAsFixed(2) ?? '-'} dB  |  SSIM: ${exp.avgSsim?.toStringAsFixed(4) ?? '-'}',
                ),
                trailing: DenoisePillBadge(text: exp.status),
                onTap: () => showDialog(
                  context: context,
                  builder: (_) => _ExperimentReportDialog(experiment: exp),
                ),
              ),
            ),
          ),
        ],
      );
    },
    );
  }
}

class _ExperimentReportDialog extends StatefulWidget {
  final ExperimentModel experiment;
  const _ExperimentReportDialog({required this.experiment});

  @override
  State<_ExperimentReportDialog> createState() => _ExperimentReportDialogState();
}

class _ExperimentReportDialogState extends State<_ExperimentReportDialog> {
  bool _showRaw = false;

  String _clean(String s) => s
      .replaceAll(RegExp(r'\*\*|__'), '')
      .replaceAll('`', '')
      .replaceFirst(RegExp(r'^#{1,6}\s*'), '')
      .trim();

  List<List<String>> _parseMarkdownTable(List<String> lines) {
    final rows = <List<String>>[];
    for (final line in lines) {
      final t = line.trim();
      if (!t.startsWith('|') || !t.endsWith('|')) continue;
      final cells = t
          .substring(1, t.length - 1)
          .split('|')
          .map((c) => _clean(c))
          .toList();
      if (cells.every((c) => RegExp(r'^:?-+:?$').hasMatch(c))) continue;
      rows.add(cells);
    }
    return rows;
  }

  List<_ReportSection> _parseSections(String raw) {
    final lines = raw.split('\n').map((l) => l.trimRight()).toList();
    final sections = <_ReportSection>[];

    String title = 'Summary';
    final bullets = <String>[];
    final tableBuffer = <String>[];

    void flushTable() {
      if (tableBuffer.isEmpty) return;
      final parsed = _parseMarkdownTable(tableBuffer);
      if (parsed.isNotEmpty) {
        sections.add(_ReportSection(title: 'Metric Breakdown', rows: parsed));
      }
      tableBuffer.clear();
    }

    void flushBullets() {
      if (bullets.isEmpty) return;
      sections.add(_ReportSection(title: title, bullets: List.from(bullets)));
      bullets.clear();
    }

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty) {
        flushTable();
        continue;
      }
      if (trimmed.startsWith('|')) {
        flushBullets();
        tableBuffer.add(trimmed);
        continue;
      }
      flushTable();

      final cleaned = _clean(trimmed);
      final headerMatch = RegExp(r'^([A-Za-z][A-Za-z0-9 /()-]{1,40}):\s*(.*)$').firstMatch(cleaned);
      if (headerMatch != null && cleaned.length < 85 && !cleaned.startsWith('http')) {
        flushBullets();
        title = headerMatch.group(1)!.trim();
        final rest = headerMatch.group(2)!.trim();
        if (rest.isNotEmpty) bullets.add(rest);
      } else {
        bullets.add(cleaned.replaceFirst(RegExp(r'^[-*•]\s*'), '').trim());
      }
    }

    flushTable();
    flushBullets();
    return sections;
  }

  @override
  Widget build(BuildContext context) {
    final exp = widget.experiment;
    final rawText = (exp.summary?.trim().isNotEmpty == true)
        ? exp.summary!.trim()
        : (exp.error?.trim().isNotEmpty == true ? exp.error!.trim() : 'No AI report available.');
    final sections = _parseSections(rawText);

    final mse = exp.avgMse ?? 0.0;
    final psnr = exp.avgPsnr ?? 0.0;
    final ssim = exp.avgSsim ?? 0.0;
    final time = exp.avgProcessingTime ?? 0.0;
    final hasMetrics = exp.avgMse != null || exp.avgPsnr != null || exp.avgSsim != null;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: RePixelTheme.dashboardBodyTint,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 10, 8),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, size: 20, color: RePixelTheme.darkTaupe),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    exp.name,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _showRaw = !_showRaw),
                  child: Text(_showRaw ? 'Formatted' : 'Raw'),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      DenoisePillBadge(text: exp.modelVersion),
                      DenoisePillBadge(text: 'Latent ${exp.latentDim}'),
                      DenoisePillBadge(text: exp.status),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DenoiseStudioCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Configuration',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Noise: ${exp.noiseType} (${exp.noiseIntensityLabel}, ${exp.noiseLevel})  •  Samples: ${exp.sampleCount}',
                          style: const TextStyle(fontSize: 12.5, color: Colors.black87),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (hasMetrics) ...[
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.0,
                      children: [
                        _ExpMetricBox(label: 'MSE', value: mse.toStringAsFixed(6)),
                        _ExpMetricBox(label: 'PSNR', value: '${psnr.toStringAsFixed(2)} dB'),
                        _ExpMetricBox(label: 'SSIM', value: ssim.toStringAsFixed(4)),
                        _ExpMetricBox(label: 'Avg Time', value: '${time.toStringAsFixed(3)}s'),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (_showRaw)
                    DenoiseStudioCard(
                      padding: const EdgeInsets.all(12),
                      child: SelectableText(rawText, style: const TextStyle(fontSize: 12.5, height: 1.45)),
                    )
                  else ...[
                    DenoiseStudioCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          _ExpBarRow(label: 'PSNR', text: '${psnr.toStringAsFixed(1)} dB', value: (psnr / 40).clamp(0.0, 1.0)),
                          _ExpBarRow(label: 'SSIM', text: ssim.toStringAsFixed(3), value: ssim.clamp(0.0, 1.0)),
                          _ExpBarRow(label: '1 - MSE', text: (1 - mse).clamp(0.0, 1.0).toStringAsFixed(3), value: (1 - mse).clamp(0.0, 1.0)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...sections.map(
                          (sec) => DenoiseStudioCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sec.title,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                            ),
                            const SizedBox(height: 8),
                            if (sec.rows != null && sec.rows!.isNotEmpty)
                              ...sec.rows!.skip(1).map(
                                    (r) => Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: RePixelTheme.subtleBorder),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${r.isNotEmpty ? r[0] : ''}  •  ${r.length > 1 ? r[1] : ''}',
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                      ),
                                      if (r.length > 2) ...[
                                        const SizedBox(height: 3),
                                        Text(r[2], style: const TextStyle(fontSize: 12, color: Colors.black87)),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ...sec.bullets.map(
                                  (b) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Padding(
                                      padding: EdgeInsets.only(top: 6),
                                      child: Icon(Icons.circle, size: 6, color: RePixelTheme.darkTaupe),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(b, style: const TextStyle(fontSize: 13, height: 1.4))),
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
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportSection {
  final String title;
  final List<String> bullets;
  final List<List<String>>? rows;
  _ReportSection({required this.title, this.bullets = const [], this.rows});
}

class _ExpMetricBox extends StatelessWidget {
  final String label;
  final String value;
  const _ExpMetricBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: RePixelTheme.subtleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.w600)),
          Text(value, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _ExpBarRow extends StatelessWidget {
  final String label;
  final String text;
  final double value;
  const _ExpBarRow({required this.label, required this.text, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
              Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 3),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 7,
              backgroundColor: RePixelTheme.silverGray.withValues(alpha: 0.45),
              valueColor: const AlwaysStoppedAnimation<Color>(RePixelTheme.darkTaupe),
            ),
          ),
        ],
      ),
    );
  }
}

