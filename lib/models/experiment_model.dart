import 'package:cloud_firestore/cloud_firestore.dart';

class ExperimentModel {
  final String experimentId;
  final String userId;
  final String name;
  final String noiseType;
  final String noiseIntensityLabel;
  final double noiseLevel;
  final int latentDim;
  final String modelVersion;
  final String status; // Pending | Running | Completed | Failed
  final double? avgMse;
  final double? avgPsnr;
  final double? avgSsim;
  final double? avgProcessingTime;
  final int sampleCount;
  final List<String> imageIds;
  final String? summary;
  final String? error;
  final DateTime? createdAt;

  const ExperimentModel({
    required this.experimentId,
    required this.userId,
    required this.name,
    required this.noiseType,
    required this.noiseIntensityLabel,
    required this.noiseLevel,
    required this.latentDim,
    required this.modelVersion,
    required this.status,
    this.avgMse,
    this.avgPsnr,
    this.avgSsim,
    this.avgProcessingTime,
    this.sampleCount = 0,
    this.imageIds = const [],
    this.summary,
    this.error,
    this.createdAt,
  });

  factory ExperimentModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
  final d = doc.data() ?? {};
  final ts = d['createdAt'];
  final rawImgs = d['imageIds'];
  return ExperimentModel(
  experimentId: (d['experimentId'] as String?) ?? doc.id,
  userId: (d['userId'] as String?) ?? '',
  name: (d['name'] as String?) ?? 'Untitled Experiment',
  noiseType: (d['noiseType'] as String?) ?? 'gaussian',
  noiseIntensityLabel: (d['noiseIntensityLabel'] as String?) ?? 'Medium',
  noiseLevel: ((d['noiseLevel'] as num?) ?? 0.15).toDouble(),
  latentDim: ((d['latentDim'] as num?) ?? 64).toInt(),
  modelVersion: (d['modelVersion'] as String?) ?? 'dcae_v2',
  status: (d['status'] as String?) ?? 'Pending',
  avgMse: (d['avgMse'] as num?)?.toDouble(),
  avgPsnr: (d['avgPsnr'] as num?)?.toDouble(),
  avgSsim: (d['avgSsim'] as num?)?.toDouble(),
  avgProcessingTime: (d['avgProcessingTime'] as num?)?.toDouble(),
  sampleCount: ((d['sampleCount'] as num?) ?? 0).toInt(),
  imageIds: rawImgs is List ? rawImgs.map((e) => '$e').toList() : const [],
  summary: d['summary'] as String?,
  error: d['error'] as String?,
  createdAt: ts is Timestamp ? ts.toDate() : null,
  );
  }

  Map<String, dynamic> toFirestore() {
  return {
  'experimentId': experimentId,
  'userId': userId,
  'name': name,
  'noiseType': noiseType,
  'noiseIntensityLabel': noiseIntensityLabel,
  'noiseLevel': noiseLevel,
  'latentDim': latentDim,
  'modelVersion': modelVersion,
  'status': status,
  'avgMse': avgMse,
  'avgPsnr': avgPsnr,
  'avgSsim': avgSsim,
  'avgProcessingTime': avgProcessingTime,
  'sampleCount': sampleCount,
  'imageIds': imageIds,
  'summary': summary,
  'error': error,
  };
  }
}