import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../theme/repixel_theme.dart';
import '../../widgets/denoise_studio_widgets.dart';
import 'ai_assistant_screen.dart';

class HomeTabScreen extends StatelessWidget {
  final VoidCallback? onJumpToDenoise;
  final VoidCallback? onJumpToProfile;
  final VoidCallback? onJumpToHistory;

  const HomeTabScreen({
    super.key,
    this.onJumpToDenoise,
    this.onJumpToProfile,
    this.onJumpToHistory,
  });

  String _greetingName(User? user) {
    final display = user?.displayName?.trim();
    if (display != null && display.isNotEmpty) {
      return display.split(' ').first;
    }
    final email = user?.email;
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }
    return 'User';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid;

    if (uid == null) {
      return const Center(child: Text('Sign in to view your dashboard summary.'));
    }

    final jobsStream = FirebaseFirestore.instance
        .collection('processing_jobs')
        .where('userId', isEqualTo: uid)
        .snapshots();

    final expStream = FirebaseFirestore.instance
        .collection('experiments')
        .where('userId', isEqualTo: uid)
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: jobsStream,
    builder: (context, jobSnap) {
      final jobDocs = (jobSnap.data?.docs ?? []).toList()
        ..sort((a, b) {
          final ta = a.data()['createdAt'];
          final tb = b.data()['createdAt'];
          final ma = ta is Timestamp ? ta.millisecondsSinceEpoch : 0;
          final mb = tb is Timestamp ? tb.millisecondsSinceEpoch : 0;
          return mb.compareTo(ma);
        });

      final totalJobs = jobDocs.length;
      final completedJobs =
          jobDocs.where((d) => (d.data()['status'] as String?) == 'Completed').length;

      double psnrSum = 0;
      double ssimSum = 0;
      int metricCount = 0;
      for (final doc in jobDocs) {
        final m = doc.data()['metrics'] as Map<String, dynamic>?;
        final psnr = (m?['psnr'] as num?)?.toDouble();
        final ssim = (m?['ssim'] as num?)?.toDouble();
        if (psnr != null && ssim != null) {
          psnrSum += psnr;
          ssimSum += ssim;
          metricCount++;
        }
      }

      final avgPsnr = metricCount > 0 ? psnrSum / metricCount : null;
      final avgSsim = metricCount > 0 ? ssimSum / metricCount : null;

      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: expStream,
      builder: (context, expSnap) {
        final expCount = expSnap.data?.docs.length ?? 0;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello, ${_greetingName(user)}',
                        style: const TextStyle(
                          color: RePixelTheme.charcoalBackground,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Welcome to RePixel AI',
                        style: TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Profile',
                  onPressed: onJumpToProfile,
                  icon: const Icon(Icons.person_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            DenoiseStudioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Image Processing Summary',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  _SummaryRow(label: 'Total Images', value: '$totalJobs'),
                  const Divider(height: 14, color: RePixelTheme.subtleBorder),
                  _SummaryRow(label: 'Successfully Done', value: '$completedJobs'),
                  const Divider(height: 14, color: RePixelTheme.subtleBorder),
                  _SummaryRow(label: 'Experiments', value: '$expCount'),
                  const Divider(height: 14, color: RePixelTheme.subtleBorder),
                  _SummaryRow(
                    label: 'Avg. Quality',
                    value: avgPsnr != null && avgSsim != null
                        ? '${avgPsnr.toStringAsFixed(1)} dB / SSIM ${avgSsim.toStringAsFixed(3)}'
                        : 'No ref metrics yet',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            DenoiseStudioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'START DENOISING',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    style: denoiseStudioPrimaryStyle(),
                    onPressed: onJumpToDenoise,
                    icon: const Icon(Icons.upload_file_rounded),
                    label: const Text('Upload an Image'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    style: denoiseStudioOutlinedStyle(),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AiAssistantScreen()),
                    ),
                    icon: const Icon(Icons.smart_toy_outlined, size: 18),
                    label: const Text('Open AI Assistant'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Activity',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                if (onJumpToHistory != null)
                  TextButton(
                    onPressed: onJumpToHistory,
                    child: const Text('See All'),
                  ),
              ],
            ),
            if (jobDocs.isEmpty)
              const DenoiseStudioCard(
                child: Text('No processing jobs yet. Tap Upload an Image to start.'),
              )
            else
              ...jobDocs.take(5).map((doc) {
                final d = doc.data();
                final name = (d['fileName'] as String?) ?? 'Image';
                final status = (d['status'] as String?) ?? 'Pending';
                final model = (d['modelVersion'] as String?) ?? 'dcae_v2';
                return DenoiseStudioCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(model, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                          ],
                        ),
                      ),
                      DenoisePillBadge(text: status),
                    ],
                  ),
                );
              }),
          ],
        );
      },
      );
    },
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.black87, fontSize: 13.5)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
      ],
    );
  }
}