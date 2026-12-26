import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/experiment_model.dart';
import '../services/experiment_pdf_service.dart';
import '../theme/repixel_theme.dart';
import '../widgets/denoise_studio_widgets.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  String _modelFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const Scaffold(body: Center(child: Text('Sign in required.')));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics Dashboard'),
        backgroundColor: RePixelTheme.darkTaupe,
        foregroundColor: Colors.white,
      ),
      body: Container(
        color: RePixelTheme.dashboardBodyTint,
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('processing_jobs')
            .where('userId', isEqualTo: uid)
            .snapshots(),
        builder: (context, jobSnap) {
          final allJobs = jobSnap.data?.docs ?? [];
          final jobs = _modelFilter == 'All'
              ? allJobs
              : allJobs.where((d) => (d.data()['modelVersion'] ?? 'dcae_v2') == _modelFilter).toList();

          double timeSum = 0, psnrSum = 0, ssimSum = 0;
          int timeCount = 0, psnrCount = 0, ssimCount = 0;
          final noiseCounts = <String, int>{};
          final modelPsnr = <String, List<double>>{};
          final latencySpots = <FlSpot>[];

          for (var i = 0; i < jobs.length; i++) {
            final d = jobs[i].data();
            final t = (d['processingTime'] as num?)?.toDouble();
            if (t != null) {
              timeSum += t;
              timeCount++;
              latencySpots.add(FlSpot(i.toDouble(), t));
            }
            final noise = (d['noiseType'] as String?) ?? 'none';
            noiseCounts[noise] = (noiseCounts[noise] ?? 0) + 1;

            final model = (d['modelVersion'] as String?) ?? 'dcae_v2';
            final m = d['metrics'] as Map<String, dynamic>?;
            final psnr = (m?['psnr'] as num?)?.toDouble();
            final ssim = (m?['ssim'] as num?)?.toDouble();
            if (psnr != null) {
              psnrSum += psnr;
              psnrCount++;
              modelPsnr.putIfAbsent(model, () => []).add(psnr);
            }
            if (ssim != null) {
              ssimSum += ssim;
              ssimCount++;
            }
          }

          final avgTime = timeCount > 0 ? timeSum / timeCount : 0.0;
          final avgPsnr = psnrCount > 0 ? psnrSum / psnrCount : 0.0;
          final avgSsim = ssimCount > 0 ? ssimSum / ssimCount : 0.0;

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('experiments')
              .where('userId', isEqualTo: uid)
              .snapshots(),
          builder: (context, expSnap) {
            final experiments = (expSnap.data?.docs ?? []).map(ExperimentModel.fromDoc).toList();
            final models = modelPsnr.keys.toList();
            final modelAvgMap = <String, double>{
              for (final entry in modelPsnr.entries)
                entry.key: entry.value.reduce((a, b) => a + b) / entry.value.length,
            };

            // Aggregate latent dimensions (32, 64, 128)
            final latentGroups = <int, List<double>>{};
            for (final e in experiments.where((e) => e.status == 'Completed' && e.avgPsnr != null)) {
              latentGroups.putIfAbsent(e.latentDim, () => []).add(e.avgPsnr!);
            }
            final latentDims = latentGroups.keys.toList()..sort();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: ['All', 'dcae_v1', 'dcae_v2'].map((f) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(f),
                          selected: _modelFilter == f,
                          onSelected: (_) => setState(() => _modelFilter = f),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.75,
                  children: [
                    _KpiTile(title: 'Total Images', value: '${jobs.length}'),
                    _KpiTile(title: 'Avg. Time', value: '${avgTime.toStringAsFixed(2)}s'),
                    _KpiTile(
                      title: 'Avg. PSNR',
                      value: psnrCount > 0 ? '${avgPsnr.toStringAsFixed(2)} dB' : 'N/A',
                    ),
                    _KpiTile(
                      title: 'Avg. SSIM',
                      value: ssimCount > 0 ? avgSsim.toStringAsFixed(4) : 'N/A',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                DenoiseStudioCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Noise Distribution', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 185,
                        child: noiseCounts.isEmpty
                            ? const Center(child: Text('No job noise data yet.'))
                            : PieChart(
                          PieChartData(
                            sections: noiseCounts.entries.toList().asMap().entries.map((entry) {
                              const palette = [
                                Color(0xFF5D4E46),
                                Color(0xFF2E6F65),
                                Color(0xFF8C6239),
                                Color(0xFF5A6B7C),
                              ];
                              return PieChartSectionData(
                                value: entry.value.value.toDouble(),
                                title: '${entry.value.key}\n${entry.value.value}',
                                color: palette[entry.key % palette.length],
                                radius: 64,
                                titleStyle: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                DenoiseStudioCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Model Comparison (Avg PSNR)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 185,
                        child: models.isEmpty
                            ? const Center(child: Text('Run reference jobs to compare models.'))
                            : BarChart(
                          BarChartData(
                            maxY: 40,
                            barGroups: List.generate(models.length, (i) {
                              final avg = modelAvgMap[models[i]]!;
                              return BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(toY: avg, width: 28, color: RePixelTheme.darkTaupe),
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
                                    if (idx < 0 || idx >= models.length) return const SizedBox();
                                    return Text(models[idx], style: const TextStyle(fontSize: 11));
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
                const SizedBox(height: 14),
                DenoiseStudioCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Latent Dimension Performance (32 / 64 / 128)',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 175,
                        child: latentDims.isEmpty
                            ? const Center(child: Text('Complete experiments to compare latent dimensions.'))
                            : BarChart(
                          BarChartData(
                            maxY: 40,
                            barGroups: List.generate(latentDims.length, (i) {
                              final dim = latentDims[i];
                              final vals = latentGroups[dim]!;
                              final avg = vals.reduce((a, b) => a + b) / vals.length;
                              return BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(toY: avg, width: 26, color: const Color(0xFF2E6F65)),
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
                                    if (idx < 0 || idx >= latentDims.length) return const SizedBox();
                                    return Text('L${latentDims[idx]}', style: const TextStyle(fontSize: 11));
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
                const SizedBox(height: 14),
                DenoiseStudioCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Processing Latency Trend (s)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 175,
                        child: latencySpots.length < 2
                            ? const Center(child: Text('Process at least 2 images to plot latency trend.'))
                            : LineChart(
                          LineChartData(
                            titlesData: const FlTitlesData(
                              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            ),
                            lineBarsData: [
                              LineChartBarData(
                                spots: latencySpots,
                                isCurved: true,
                                color: RePixelTheme.darkTaupe,
                                barWidth: 3,
                                dotData: const FlDotData(show: true),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: denoiseStudioPrimaryStyle(),
                  onPressed: (jobs.isEmpty && experiments.isEmpty)
                      ? null
                      : () => ExperimentPdfService.shareExperimentReport(
                    experiments: experiments,
                    totalJobs: jobs.length,
                    jobAvgPsnr: avgPsnr,
                    jobAvgTime: avgTime,
                    noiseCounts: noiseCounts,
                    modelAvgPsnr: modelAvgMap,
                    latencyTrend: latencySpots.map((s) => s.y).toList(),
                  ),
                  icon: const Icon(Icons.picture_as_pdf),
                  label: const Text('GENERATE REPORT'),
                ),
              ],
            );
          },
          );
        },
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String title;
  final String value;
  const _KpiTile({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return DenoiseStudioCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

