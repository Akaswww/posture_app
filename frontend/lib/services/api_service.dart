import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/models.dart';

class ApiService {

  // Android Emulator
  static const String baseUrl = 'http://127.0.0.1:8000';

  // iOS Simulator
  // static const String baseUrl = 'http://127.0.0.1:8000';

  // Physical Device Example
  // static const String baseUrl = 'http://192.168.1.5:8000';

  static Future<List<Exercise>> getExercises({
    String? query,
    String? bodyPart,
  }) async {

    String url = '$baseUrl/exercises';

    final params = <String, String>{};

    if (query != null && query.isNotEmpty) {
      params['q'] = query;
    }

    if (bodyPart != null && bodyPart.isNotEmpty) {
      params['body_part'] = bodyPart;
    }

    if (params.isNotEmpty) {
      url +=
          '?' +
          params.entries
              .map(
                (e) =>
                    '${e.key}=${Uri.encodeComponent(e.value)}',
              )
              .join('&');
    }

    final res = await http
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 10));

    if (res.statusCode == 200) {
      return (json.decode(res.body) as List)
          .map((e) => Exercise.fromJson(e))
          .toList();
    }

    throw Exception('Failed to load exercises');
  }

  static Future<List<Map<String, dynamic>>> getBodyParts() async {

    final res = await http
        .get(Uri.parse('$baseUrl/body-parts'))
        .timeout(const Duration(seconds: 5));

    if (res.statusCode == 200) {
      return List<Map<String, dynamic>>.from(
        json.decode(res.body),
      );
    }

    throw Exception('Failed to load body parts');
  }

  static Future<AnalysisResponse> analyzeFrame({
    required int exerciseId,
    required Uint8List frameBytes,
  }) async {

    final body = json.encode({
      'exercise_id': exerciseId,
      'frame_base64': base64Encode(frameBytes),
    });

    final res = await http
        .post(
          Uri.parse('$baseUrl/analyze'),
          headers: {
            'Content-Type': 'application/json',
          },
          body: body,
        )
        .timeout(const Duration(seconds: 5));

    if (res.statusCode == 200) {
      return AnalysisResponse.fromJson(
        json.decode(res.body),
      );
    }

    throw Exception(
      'Analysis failed: ${res.statusCode}',
    );
  }

  static Future<bool> checkHealth() async {

    try {

      final res = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 3));

      return res.statusCode == 200;

    } catch (_) {

      return false;

    }
  }
}