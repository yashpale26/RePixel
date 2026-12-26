import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/denoise_job_model.dart';
import '../../services/denoise_api_service.dart';
import '../../theme/repixel_theme.dart';
import '../../widgets/comparison_slider_widget.dart';
import '../../widgets/denoise_studio_widgets.dart';

class HistoryTabScreen extends StatefulWidget {
  const HistoryTabScreen({super.key});

  @override
  State<HistoryTabScreen> createState() => _HistoryTabScreenState();
}

class _HistoryTabScreenState extends State<HistoryTabScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _statusFilter = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  DenoiseJobModel _jobFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final d = doc.data() ?? {};
  final rawMetrics = d['metrics'] as Map<String, dynamic>?;
  final metrics = rawMetrics?.map(
  (k, v) => MapEntry(k, (v as num).toDouble()),
  );
  return DenoiseJobModel(
  jobId: (d['jobId'] as String?) ?? doc.id,
  userId: (d['userId'] as String?) ?? '',
  imageId: (d['imageId'] as String?) ?? '',
  fileName: (d['fileName'] as String?) ?? 'Image',
  width: ((d['width'] as num?) ?? 0).toInt(),
  height: ((d['height'] as num?) ?? 0).toInt(),
  format: (d['format'] as String?) ?? 'PNG',
  originalImageUrl: (d['originalImageUrl'] as String?) ?? '',
  referenceImageId: d['referenceImageId'] as String?,
  applySyntheticNoise: (d['applySyntheticNoise'] as bool?) ?? false,
  noiseType: (d['noiseType'] as String?) ?? 'none',
  noiseLevel: ((d['noiseLevel'] as num?) ?? 0).toDouble(),
  modelVersion: (d['modelVersion'] as String?) ?? 'dcae_v2',
  status: (d['status'] as String?) ?? 'Pending',
  noisyImageUrl: d['noisyImageUrl'] as String?,
  reconstructedImageUrl: d['reconstructedImageUrl'] as String?,
  processingTime: (d['processingTime'] as num?)?.toDouble(),
  hasReference: (d['hasReference'] as bool?) ?? (metrics != null),
  metrics: metrics,
  );
  }

  String _busted(String raw, String jobId) {
  if (raw.isEmpty) return '';
  final resolved = DenoiseApiService.resolveImageUrl(raw);
  final sep = resolved.contains('?') ? '&' : '?';
  return '$resolved${sep}v=$jobId';
  }

  Future<void> _deleteRecord(BuildContext context, String docId, String name) async {
  final ok = await showDialog<bool>(
  context: context,
  builder: (_) => AlertDialog(
  title: const Text('Delete Record'),
  content: Text('Remove "$name" from your processing history?'),
  actions: [
  TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
  TextButton(
  onPressed: () => Navigator.pop(context, true),
  child: const Text('Delete', style: TextStyle(color: Colors.redAccent)),
  ),
  ],
  ),
  );
  if (ok != true) return;
  await FirebaseFirestore.instance.collection('processing_jobs').doc(docId).delete();
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
  SnackBar(content: Text('Deleted "$name".')),
  );
  }

  @override
  Widget build(BuildContext context) {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) {
  return const Center(child: Text('Sign in to view processing history.'));
  }

  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
  stream: FirebaseFirestore.instance
      .collection('processing_jobs')
      .where('userId', isEqualTo: uid)
      .snapshots(),
  builder: (context, snap) {
  final docs = (snap.data?.docs ?? []).toList()
  ..sort((a, b) {
  final ta = a.data()['createdAt'];
  final tb = b.data()['createdAt'];
  final ma = ta is Timestamp ? ta.millisecondsSinceEpoch : 0;
  final mb = tb is Timestamp ? tb.millisecondsSinceEpoch : 0;
  return mb.compareTo(ma);
  });

  final filtered = docs.where((doc) {
  final d = doc.data();
  final status = (d['status'] as String?) ?? 'Pending';
  if (_statusFilter != 'All' && status != _statusFilter) return false;
  if (_query.isEmpty) return true;
  final name = ((d['fileName'] as String?) ?? '').toLowerCase();
  final model = ((d['modelVersion'] as String?) ?? '').toLowerCase();
  final noise = ((d['noiseType'] as String?) ?? '').toLowerCase();
  return name.contains(_query) || model.contains(_query) || noise.contains(_query);
  }).toList();

  return ListView(
  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
  children: [
  DenoiseStudioCard(
  padding: const EdgeInsets.all(12),
  child: Column(
  children: [
  TextField(
  controller: _searchCtrl,
  onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
  decoration: InputDecoration(
  hintText: 'Search images, model, or noise...',
  prefixIcon: const Icon(Icons.search),
  suffixIcon: _query.isEmpty
  ? null
      : IconButton(
  icon: const Icon(Icons.clear),
  onPressed: () {
  _searchCtrl.clear();
  setState(() => _query = '');
  },
  ),
  filled: true,
  fillColor: Colors.white.withValues(alpha: 0.8),
  border: OutlineInputBorder(
  borderRadius: BorderRadius.circular(12),
  borderSide: BorderSide.none,
  ),
  ),
  ),
  const SizedBox(height: 10),
  SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  child: Row(
  children: ['All', 'Completed', 'Processing', 'Failed'].map((status) {
  return Padding(
  padding: const EdgeInsets.only(right: 8),
  child: ChoiceChip(
  label: Text(status),
  selected: _statusFilter == status,
  selectedColor: RePixelTheme.darkTaupe.withValues(alpha: 0.18),
  onSelected: (_) => setState(() => _statusFilter = status),
  ),
  );
  }).toList(),
  ),
  ),
  ],
  ),
  ),
  const SizedBox(height: 14),
  if (snap.hasError)
  DenoiseStudioCard(
  child: Text(
  'Failed to load history: ${snap.error}',
  style: const TextStyle(color: Colors.redAccent),
  ),
  )
  else if (snap.connectionState == ConnectionState.waiting && docs.isEmpty)
  const Padding(
  padding: EdgeInsets.symmetric(vertical: 40),
  child: Center(child: CircularProgressIndicator()),
  )
  else if (filtered.isEmpty)
  const DenoiseStudioCard(
  child: Text('No matching processing records found.'),
  )
  else
  ...filtered.map((doc) {
  final d = doc.data();
  final job = _jobFromDoc(doc);
  final ts = d['createdAt'];
  final dateLabel = ts is Timestamp
  ? DateFormat('dd MMM yyyy, HH:mm').format(ts.toDate())
      : 'Recent';
  final origThumb = _busted(job.originalImageUrl, job.jobId);
  final reconThumb = _busted(
  job.reconstructedImageUrl ?? job.originalImageUrl,
  job.jobId,
  );
  final psnr = job.metrics?['psnr'];
  final ssim = job.metrics?['ssim'];

  return DenoiseStudioCard(
  margin: const EdgeInsets.only(bottom: 12),
  padding: const EdgeInsets.all(12),
  child: Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
  Row(
  children: [
  _ThumbPair(origUrl: origThumb, reconUrl: reconThumb),
  const SizedBox(width: 12),
  Expanded(
  child: Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
  Text(
  job.fileName,
  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
  maxLines: 1,
  overflow: TextOverflow.ellipsis,
  ),
  const SizedBox(height: 2),
  Text(
  dateLabel,
  style: const TextStyle(fontSize: 12, color: Colors.black54),
  ),
  const SizedBox(height: 6),
  Wrap(
  spacing: 6,
  runSpacing: 4,
  children: [
  DenoisePillBadge(text: job.status),
  DenoisePillBadge(text: job.modelVersion),
  ],
  ),
  ],
  ),
  ),
  IconButton(
  tooltip: 'Delete',
  icon: const Icon(Icons.delete_outline, color: Colors.black54),
  onPressed: () => _deleteRecord(context, doc.id, job.fileName),
  ),
  ],
  ),
  const SizedBox(height: 10),
  Row(
  children: [
  Expanded(
  child: Text(
  'Noise: ${job.noiseType}  •  '
  'PSNR: ${psnr != null ? '${psnr.toStringAsFixed(2)} dB' : '-'}  •  '
  'SSIM: ${ssim != null ? ssim.toStringAsFixed(3) : '-'}',
  style: const TextStyle(fontSize: 12, color: Colors.black87),
  ),
  ),
  TextButton.icon(
  onPressed: () => showDialog(
  context: context,
  builder: (_) => _HistoryDetailDialog(
  job: job,
  dateLabel: dateLabel,
  origUrl: origThumb,
  noisyUrl: _busted(
  job.noisyImageUrl ?? job.originalImageUrl,
  job.jobId,
  ),
  reconUrl: reconThumb,
  errorText: d['error'] as String?,
  summaryText: d['summary'] as String?,
  ),
  ),
  icon: const Icon(Icons.open_in_new, size: 16),
  label: const Text('VIEW DETAILS'),
  ),
  ],
  ),
  ],
  ),
  );
  }),
  ],
  );
  },
  );
  }
}

class _ThumbPair extends StatelessWidget {
  final String origUrl;
  final String reconUrl;
  const _ThumbPair({required this.origUrl, required this.reconUrl});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _MiniThumb(url: origUrl, badge: 'ORIG'),
        const SizedBox(width: 4),
        _MiniThumb(url: reconUrl, badge: 'OUT'),
      ],
    );
  }
}

class _MiniThumb extends StatelessWidget {
  final String url;
  final String badge;
  const _MiniThumb({required this.url, required this.badge});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: url.isEmpty
              ? Container(
            width: 52,
            height: 64,
            color: RePixelTheme.silverGray.withValues(alpha: 0.4),
            child: const Icon(Icons.image_not_supported, size: 18),
          )
              : Image.network(
            url,
            width: 52,
            height: 64,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 52,
              height: 64,
              color: RePixelTheme.silverGray.withValues(alpha: 0.4),
              child: const Icon(Icons.broken_image, size: 18),
            ),
          ),
        ),
        Positioned(
          bottom: 2,
          left: 2,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              badge,
              style: const TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

class _HistoryDetailDialog extends StatelessWidget {
  final DenoiseJobModel job;
  final String dateLabel;
  final String origUrl;
  final String noisyUrl;
  final String reconUrl;
  final String? errorText;
  final String? summaryText;

  const _HistoryDetailDialog({
    required this.job,
    required this.dateLabel,
    required this.origUrl,
    required this.noisyUrl,
    required this.reconUrl,
    this.errorText,
    this.summaryText,
  });

  @override
  Widget build(BuildContext context) {
    final m = job.metrics;
    final mse = m?['mse'] ?? 0.0;
    final psnr = m?['psnr'] ?? 0.0;
    final ssim = m?['ssim'] ?? 0.0;
    final time = job.processingTime ?? 0.0;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 20),
      backgroundColor: RePixelTheme.dashboardBodyTint,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 10, 8),
            child: Row(
              children: [
                const Icon(Icons.analytics, color: RePixelTheme.darkTaupe),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    job.fileName,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      DenoisePillBadge(text: job.status),
                      DenoisePillBadge(text: job.modelVersion),
                      DenoisePillBadge(text: dateLabel),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (origUrl.isNotEmpty && reconUrl.isNotEmpty)
                    DenoiseStudioCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Interactive Comparison',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: ComparisonSliderWidget(beforeUrl: noisyUrl, afterUrl: reconUrl),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  _DetailImageRow(label: 'Original', url: origUrl),
                  _DetailImageRow(label: 'Noisy', url: noisyUrl),
                  _DetailImageRow(label: 'Reconstructed', url: reconUrl),
                  DenoiseStudioCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pipeline & Quality Metrics',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Resolution: ${job.width}x${job.height} (${job.format})  •  '
                              'Noise: ${job.applySyntheticNoise ? '${job.noiseType} (${job.noiseLevel.toStringAsFixed(2)})' : 'None'}',
                          style: const TextStyle(fontSize: 12, color: Colors.black87),
                        ),
                        const SizedBox(height: 10),
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 2.0,
                          children: [
                            _StatCell(label: 'MSE', value: m != null ? mse.toStringAsFixed(6) : 'N/A'),
                            _StatCell(label: 'PSNR', value: m != null ? '${psnr.toStringAsFixed(2)} dB' : 'N/A'),
                            _StatCell(label: 'SSIM', value: m != null ? ssim.toStringAsFixed(4) : 'N/A'),
                            _StatCell(label: 'Latency', value: '${time.toStringAsFixed(3)}s'),
                          ],
                        ),
                        if (m != null) ...[
                          const SizedBox(height: 12),
                          _BarMeter(label: 'PSNR', text: '${psnr.toStringAsFixed(1)} dB', v: (psnr / 40).clamp(0.0, 1.0), color: RePixelTheme.darkTaupe),
                          _BarMeter(label: 'SSIM', text: ssim.toStringAsFixed(3), v: ssim.clamp(0.0, 1.0), color: const Color(0xFF2E6F65)),
                          _BarMeter(label: '1 - MSE', text: (1 - mse).clamp(0.0, 1.0).toStringAsFixed(3), v: (1 - mse).clamp(0.0, 1.0), color: const Color(0xFF5A6B7C)),
                        ],
                      ],
                    ),
                  ),
                  if (summaryText != null && summaryText!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    DenoiseStudioCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('AI Summary', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                          const SizedBox(height: 6),
                          Text(summaryText!, style: const TextStyle(fontSize: 12.5, height: 1.4)),
                        ],
                      ),
                    ),
                  ],
                  if (errorText != null && errorText!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    DenoiseStudioCard(
                      padding: const EdgeInsets.all(12),
                      child: Text('Error: $errorText', style: const TextStyle(color: Colors.redAccent, fontSize: 12.5)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailImageRow extends StatelessWidget {
  final String label;
  final String url;
  const _DetailImageRow({required this.label, required this.url});

  @override
  Widget build(BuildContext context) {
    return DenoiseStudioCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: url.isEmpty
                ? const SizedBox(height: 120, child: Center(child: Text('Unavailable')))
                : Image.network(url, height: 145, width: double.infinity, fit: BoxFit.cover),
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  const _StatCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: RePixelTheme.subtleBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(fontSize: 10.5, color: Colors.black54, fontWeight: FontWeight.w600)),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _BarMeter extends StatelessWidget {
  final String label;
  final String text;
  final double v;
  final Color color;
  const _BarMeter({required this.label, required this.text, required this.v, required this.color});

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
              value: v,
              minHeight: 7,
              backgroundColor: RePixelTheme.silverGray.withValues(alpha: 0.45),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}