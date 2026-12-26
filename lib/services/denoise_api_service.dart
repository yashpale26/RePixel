import 'dart:async';
import 'dart:convert';
import 'dart:core';
import 'dart:io';
import 'package:http/http.dart' as http;

class DenoiseApiService {
  DenoiseApiService._();

  // Android emulator -> host PC; switch to LAN IP for physical Android device
  static const String baseUrl = String.fromEnvironment(
    'BACKEND_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static String resolveImageUrl(String relativeOrFullUrl) {
    if (relativeOrFullUrl.startsWith('http')) return relativeOrFullUrl;
    return '$baseUrl$relativeOrFullUrl';
  }

  static Future<Map<String, dynamic>> uploadImage(File file) async {
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload-image'));
    request.files.add(await http.MultipartFile.fromPath('file', file.path));
    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode >= 400) {
      throw HttpException('Upload failed: $body');
    }
    return jsonDecode(body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> previewNoise({
    required String imageId,
    required String noiseType,
    required double noiseLevel,
  }) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/preview-noise'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'image_id': imageId,
        'noise_type': noiseType,
        'noise_level': noiseLevel,
      }),
    );
    if (resp.statusCode >= 400) throw HttpException('Noise preview failed: ${resp.body}');
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> runDenoise({
    required String imageId,
    String? referenceImageId,
    required bool applySyntheticNoise,
    required String noiseType,
    required double noiseLevel,
    required String modelVersion,
  }) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/denoise'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'image_id': imageId,
        'reference_image_id': referenceImageId,
        'apply_synthetic_noise': applySyntheticNoise,
        'noise_type': noiseType,
        'noise_level': noiseLevel,
        'model_version': modelVersion,
      }),
    );
    if (resp.statusCode >= 400) throw HttpException('Denoise failed: ${resp.body}');
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  static Future<String> explainMetrics({
    required Map<String, double>? metrics,
    required String noiseType,
    required double noiseLevel,
    required String modelVersion,
  }) async {
    final resp = await http.post(
      Uri.parse('$baseUrl/explain-metrics'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'metrics': metrics,
        'noise_type': noiseType,
        'noise_level': noiseLevel,
        'model_version': modelVersion,
      }),
    );
    if (resp.statusCode >= 400) {
      throw HttpException('Explanation request failed: ${resp.body}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return (data['explanation'] ?? '') as String;
  }
}