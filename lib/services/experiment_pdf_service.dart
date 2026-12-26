import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/experiment_model.dart';

class ExperimentPdfService {
  static Future<void> shareExperimentReport({
    required List<ExperimentModel> experiments,
    int totalJobs = 0,
    double jobAvgPsnr = 0,
    double jobAvgTime = 0,
    Map<String, int> noiseCounts = const {},
    Map<String, double> modelAvgPsnr = const {},
    List<double> latencyTrend = const [],
  }) async {
    final bytes = await buildReportPdf(
      experiments: experiments,
      totalJobs: totalJobs,
      jobAvgPsnr: jobAvgPsnr,
      jobAvgTime: jobAvgTime,
      noiseCounts: noiseCounts,
      modelAvgPsnr: modelAvgPsnr,
      latencyTrend: latencyTrend,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename:
      'repixel_experiments_analytics_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.pdf',
    );
  }

  static Future<Uint8List> buildReportPdf({
    required List<ExperimentModel> experiments,
    int totalJobs = 0,
    double jobAvgPsnr = 0,
    double jobAvgTime = 0,
    Map<String, int> noiseCounts = const {},
    Map<String, double> modelAvgPsnr = const {},
    List<double> latencyTrend = const [],
  }) async {
    final pdf = pw.Document();
    final completed = experiments.where((e) => e.status == 'Completed').toList();

    final expPsnr = completed.isEmpty
        ? 0.0
        : completed.map((e) => e.avgPsnr ?? 0.0).reduce((a, b) => a + b) / completed.length;
    final expSsim = completed.isEmpty
        ? 0.0
        : completed.map((e) => e.avgSsim ?? 0.0).reduce((a, b) => a + b) / completed.length;

    final byLatent = <int, List<ExperimentModel>>{};
    for (final e in completed) {
      byLatent.putIfAbsent(e.latentDim, () => []).add(e);
    }
    final latentKeys = byLatent.keys.toList()..sort();

    const palette = [
      PdfColor.fromInt(0xFF5D4E46),
      PdfColor.fromInt(0xFF2E6F65),
      PdfColor.fromInt(0xFF8C6239),
      PdfColor.fromInt(0xFF4A6FA5),
    ];

    final tableData = experiments.map((e) {
      return [
        e.name,
        e.modelVersion,
        '${e.latentDim}',
        '${e.noiseType} (${e.noiseIntensityLabel})',
        e.status,
        e.avgMse?.toStringAsFixed(5) ?? '-',
        e.avgPsnr?.toStringAsFixed(2) ?? '-',
        e.avgSsim?.toStringAsFixed(4) ?? '-',
        e.avgProcessingTime != null ? '${e.avgProcessingTime!.toStringAsFixed(2)}s' : '-',
      ];
    }).toList();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(22),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xFF3E352F),
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'RePixel AI - Experiment & Analytics Report',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Generated: ${DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now())}  |  '
                      'Experiments: ${experiments.length}  |  Jobs: $totalJobs',
                  style: const pw.TextStyle(fontSize: 9, color: PdfColor.fromInt(0xFFE6DFD8)),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _kpi('Exp Avg PSNR', '${expPsnr.toStringAsFixed(2)} dB', palette[0]),
              _kpi('Exp Avg SSIM', expSsim.toStringAsFixed(4), palette[1]),
              _kpi('Jobs Avg Time', '${jobAvgTime.toStringAsFixed(2)}s', palette[2]),
              _kpi('Jobs Avg PSNR', '${jobAvgPsnr.toStringAsFixed(2)} dB', palette[3]),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _chartCard(
                  title: 'Noise Type Distribution',
                  child: noiseCounts.isEmpty
                      ? pw.Text('No job noise records.', style: const pw.TextStyle(fontSize: 8.5))
                      : pw.Column(
                    children: noiseCounts.entries.toList().asMap().entries.map((entry) {
                      final total = noiseCounts.values.fold<int>(0, (a, b) => a + b);
                      final frac = total == 0 ? 0.0 : entry.value.value / total;
                      final col = palette[entry.key % palette.length];
                      return pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 3),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Row(
                              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text(entry.value.key, style: const pw.TextStyle(fontSize: 8)),
                                pw.Text(
                                  '${entry.value.value} (${(frac * 100).toStringAsFixed(0)}%)',
                                  style: const pw.TextStyle(fontSize: 8),
                                ),
                              ],
                            ),
                            pw.SizedBox(height: 2),
                            pw.Container(
                              height: 8,
                              width: 210 * frac,
                              decoration: pw.BoxDecoration(
                                color: col,
                                borderRadius: pw.BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: _chartCard(
                  title: 'Model Avg PSNR',
                  child: modelAvgPsnr.isEmpty
                      ? pw.Text('No reference model metrics.', style: const pw.TextStyle(fontSize: 8.5))
                      : pw.Column(
                    children: modelAvgPsnr.entries.toList().asMap().entries.map((entry) {
                      final frac = (entry.value.value / 40.0).clamp(0.0, 1.0);
                      final col = palette[(entry.key + 1) % palette.length];
                      return pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 3),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Row(
                              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text(entry.value.key, style: const pw.TextStyle(fontSize: 8)),
                                pw.Text(
                                  '${entry.value.value.toStringAsFixed(2)} dB',
                                  style: const pw.TextStyle(fontSize: 8),
                                ),
                              ],
                            ),
                            pw.SizedBox(height: 2),
                            pw.Container(
                              height: 8,
                              width: 210 * frac,
                              decoration: pw.BoxDecoration(
                                color: col,
                                borderRadius: pw.BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          _chartCard(
            title: 'Latent Dimension Performance (Mean PSNR)',
            child: latentKeys.isEmpty
                ? pw.Text('No completed experiments available.', style: const pw.TextStyle(fontSize: 8.5))
                : pw.Column(
              children: latentKeys.asMap().entries.map((entry) {
                final dim = entry.value;
                final runs = byLatent[dim]!;
                final meanP =
                    runs.map((r) => r.avgPsnr ?? 0.0).reduce((a, b) => a + b) / runs.length;
                final meanS =
                    runs.map((r) => r.avgSsim ?? 0.0).reduce((a, b) => a + b) / runs.length;
                final ratio = (meanP / 40.0).clamp(0.0, 1.0);
                final col = palette[entry.key % palette.length];
                return pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 4),
                  child: pw.Row(
                    children: [
                      pw.SizedBox(
                        width: 92,
                        child: pw.Text(
                          'Latent $dim (n=${runs.length})',
                          style: const pw.TextStyle(fontSize: 8.5),
                        ),
                      ),
                      pw.Expanded(
                        child: pw.Stack(
                          children: [
                            pw.Container(
                              height: 11,
                              decoration: pw.BoxDecoration(
                                color: PdfColors.grey200,
                                borderRadius: pw.BorderRadius.circular(4),
                              ),
                            ),
                            pw.Container(
                              height: 11,
                              width: 250 * ratio,
                              decoration: pw.BoxDecoration(
                                color: col,
                                borderRadius: pw.BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                      ),
                      pw.SizedBox(width: 8),
                      pw.Text(
                        '${meanP.toStringAsFixed(2)} dB | SSIM ${meanS.toStringAsFixed(3)}',
                        style: const pw.TextStyle(fontSize: 8),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          if (latencyTrend.length >= 2) ...[
            pw.SizedBox(height: 14),
            _chartCard(
              title: 'Processing Latency Trend (s)',
              child: pw.SizedBox(
                height: 90,
                child: pw.CustomPaint(
                  size: const PdfPoint(500, 86),
                  painter: (canvas, size) {
                    final maxV = latencyTrend.reduce((a, b) => a > b ? a : b);
                    final safeMax = maxV <= 0 ? 1.0 : maxV;
                    canvas
                      ..setStrokeColor(PdfColors.grey300)
                      ..setLineWidth(0.6)
                      ..moveTo(0, size.y)
                      ..lineTo(size.x, size.y)
                      ..strokePath();
                    canvas
                      ..setStrokeColor(palette[1])
                      ..setLineWidth(2);
                    for (var i = 0; i < latencyTrend.length; i++) {
                      final x = (i / (latencyTrend.length - 1)) * size.x;
                      final y = (latencyTrend[i] / safeMax) * (size.y - 10) + 4;
                      if (i == 0) {
                        canvas.moveTo(x, y);
                      } else {
                        canvas.lineTo(x, y);
                      }
                    }
                    canvas.strokePath();
                  },
                ),
              ),
            ),
          ],
          pw.SizedBox(height: 16),
          pw.Text(
            'Detailed Experiment Matrix',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11),
          ),
          pw.SizedBox(height: 6),
          if (tableData.isEmpty)
            pw.Text('No experiment rows recorded.', style: const pw.TextStyle(fontSize: 8.5))
          else
            pw.TableHelper.fromTextArray(
              headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF3E352F)),
              headerStyle: pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              cellStyle: const pw.TextStyle(fontSize: 8),
              headers: ['Experiment', 'Model', 'Latent', 'Noise', 'Status', 'MSE', 'PSNR', 'SSIM', 'Time'],
              data: tableData,
            ),
        ],
      ),
    );
    return pdf.save();
  }

  static pw.Widget _chartCard({required String title, required pw.Widget child}) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: const PdfColor.fromInt(0xFFFAF7F4),
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
          pw.SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  static pw.Widget _kpi(String label, String value, PdfColor accent) {
    return pw.Container(
      width: 126,
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(width: 4, height: 42, color: accent),
          pw.Expanded(
            child: pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    value,
                    maxLines: 1,
                    style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}