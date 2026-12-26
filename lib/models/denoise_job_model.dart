class DenoiseJobModel {
  final String jobId;
  final String userId;
  final String imageId;
  final String fileName;
  final int width;
  final int height;
  final String format;
  final String originalImageUrl;
  final String? referenceImageId;
  final bool applySyntheticNoise;
  final String noiseType;
  final double noiseLevel;
  final String modelVersion;
  final String status; // Pending | Processing | Completed | Failed
  final String? noisyImageUrl;
  final String? reconstructedImageUrl;
  final double? processingTime;
  final bool hasReference;
  final Map<String, double>? metrics;

  const DenoiseJobModel({
    required this.jobId,
    required this.userId,
    required this.imageId,
    required this.fileName,
    required this.width,
    required this.height,
    required this.format,
    required this.originalImageUrl,
    this.referenceImageId,
    this.applySyntheticNoise = false,
    this.noiseType = 'gaussian',
    this.noiseLevel = 0.15,
    this.modelVersion = 'dcae_v2',
    this.status = 'Pending',
    this.noisyImageUrl,
    this.reconstructedImageUrl,
    this.processingTime,
    this.hasReference = false,
    this.metrics,
  });

  DenoiseJobModel copyWith({
    String? referenceImageId,
    bool? applySyntheticNoise,
    String? noiseType,
    double? noiseLevel,
    String? modelVersion,
    String? status,
    String? noisyImageUrl,
    String? reconstructedImageUrl,
    double? processingTime,
    bool? hasReference,
    Map<String, double>? metrics,
  }) {
    return DenoiseJobModel(
      jobId: jobId,
      userId: userId,
      imageId: imageId,
      fileName: fileName,
      width: width,
      height: height,
      format: format,
      originalImageUrl: originalImageUrl,
      referenceImageId: referenceImageId ?? this.referenceImageId,
      applySyntheticNoise: applySyntheticNoise ?? this.applySyntheticNoise,
      noiseType: noiseType ?? this.noiseType,
      noiseLevel: noiseLevel ?? this.noiseLevel,
      modelVersion: modelVersion ?? this.modelVersion,
      status: status ?? this.status,
      noisyImageUrl: noisyImageUrl ?? this.noisyImageUrl,
      reconstructedImageUrl: reconstructedImageUrl ?? this.reconstructedImageUrl,
      processingTime: processingTime ?? this.processingTime,
      hasReference: hasReference ?? this.hasReference,
      metrics: metrics ?? this.metrics,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'jobId': jobId,
      'userId': userId,
      'imageId': imageId,
      'fileName': fileName,
      'width': width,
      'height': height,
      'format': format,
      'originalImageUrl': originalImageUrl,
      'referenceImageId': referenceImageId,
      'applySyntheticNoise': applySyntheticNoise,
      'noiseType': noiseType,
      'noiseLevel': noiseLevel,
      'modelVersion': modelVersion,
      'status': status,
      'noisyImageUrl': noisyImageUrl,
      'reconstructedImageUrl': reconstructedImageUrl,
      'processingTime': processingTime,
      'hasReference': hasReference,
      'metrics': metrics,
    };
  }
}