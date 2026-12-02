class Exercise {
  final int id;
  final String exerciseCode;
  final String exerciseName;
  final String bodyPart;
  final String iconName;
  final String description;

  Exercise({
    required this.id,
    required this.exerciseCode,
    required this.exerciseName,
    required this.bodyPart,
    required this.iconName,
    required this.description,
  });

  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
    id: j['id'],
    exerciseCode: j['exercise_code'] ?? '',
    exerciseName: j['exercise_name'] ?? '',
    bodyPart: j['body_part'] ?? '',
    iconName: j['icon_name'] ?? '',
    description: j['description'] ?? '',
  );
}

class LandmarkPoint {
  final double x, y, z, visibility;
  LandmarkPoint({required this.x, required this.y, required this.z, required this.visibility});
  factory LandmarkPoint.fromJson(Map<String, dynamic> j) => LandmarkPoint(
    x: (j['x'] as num).toDouble(), y: (j['y'] as num).toDouble(),
    z: (j['z'] as num).toDouble(), visibility: (j['visibility'] as num).toDouble(),
  );
}

class RuleResult {
  final int ruleId;
  final String segmentName;
  final String bodyPart;
  final int jointA, jointB, jointC;
  final double angle, minAngle, maxAngle, tolerance, effMin, effMax;
  final bool isCorrect;
  final String feedback;
  final String referenceLine;

  RuleResult({
    required this.ruleId, required this.segmentName, required this.bodyPart,
    required this.jointA, required this.jointB, required this.jointC,
    required this.angle, required this.minAngle, required this.maxAngle,
    required this.tolerance, required this.effMin, required this.effMax,
    required this.isCorrect, required this.feedback, required this.referenceLine,
  });

  factory RuleResult.fromJson(Map<String, dynamic> j) => RuleResult(
    ruleId: j['rule_id'], segmentName: j['segment_name'], bodyPart: j['body_part'],
    jointA: j['joint_a'], jointB: j['joint_b'], jointC: j['joint_c'],
    angle: (j['angle'] as num).toDouble(),
    minAngle: (j['min_angle'] as num).toDouble(),
    maxAngle: (j['max_angle'] as num).toDouble(),
    tolerance: (j['tolerance'] as num).toDouble(),
    effMin: (j['eff_min'] as num).toDouble(),
    effMax: (j['eff_max'] as num).toDouble(),
    isCorrect: j['is_correct'], feedback: j['feedback'],
    referenceLine: j['reference_line'],
  );
}

class AnalysisResponse {
  final bool postureCorrect;
  final List<String> feedback;
  final List<LandmarkPoint>? landmarks;
  final List<RuleResult>? ruleResults;
  final double? repAngle;

  AnalysisResponse({
    required this.postureCorrect, required this.feedback,
    this.landmarks, this.ruleResults, this.repAngle,
  });

  factory AnalysisResponse.fromJson(Map<String, dynamic> j) => AnalysisResponse(
    postureCorrect: j['posture_correct'],
    feedback: List<String>.from(j['feedback']),
    landmarks: j['landmarks'] != null
        ? (j['landmarks'] as List).map((l) => LandmarkPoint.fromJson(l)).toList() : null,
    ruleResults: j['rule_results'] != null
        ? (j['rule_results'] as List).map((r) => RuleResult.fromJson(r)).toList() : null,
    repAngle: j['rep_angle'] != null ? (j['rep_angle'] as num).toDouble() : null,
  );
}
