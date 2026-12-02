import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

// Full MediaPipe pose connection pairs
const List<List<int>> poseConnections = [
  // Face
  [0, 1],[1, 2],[2, 3],[3, 7],[0, 4],[4, 5],[5, 6],[6, 8],[9, 10],
  // Upper body
  [11,12],[11,13],[13,15],[12,14],[14,16],
  [15,17],[15,19],[15,21],[16,18],[16,20],[16,22],[17,19],[18,20],
  // Torso
  [11,23],[12,24],[23,24],
  // Lower body
  [23,25],[25,27],[27,29],[27,31],[29,31],
  [24,26],[26,28],[28,30],[28,32],[30,32],
];

class SkeletonPainter extends CustomPainter {
  final List<LandmarkPoint> landmarks;
  final List<RuleResult> ruleResults;

  SkeletonPainter({required this.landmarks, required this.ruleResults});

  Map<int, List<RuleResult>> get _rulesByVertex {
    final map = <int, List<RuleResult>>{};
    for (final r in ruleResults) {
      map.putIfAbsent(r.jointB, () => []).add(r);
    }
    return map;
  }

  Map<int, bool> get _jointStatus {
    final map = <int, bool>{};
    for (final r in ruleResults) {
      for (final idx in [r.jointA, r.jointB, r.jointC]) {
        map[idx] = (map[idx] ?? true) && r.isCorrect;
      }
    }
    return map;
  }

  Offset _pt(int idx, Size size) {
    if (idx < 0 || idx >= landmarks.length) return Offset.zero;
    final l = landmarks[idx];
    return Offset(l.x * size.width, l.y * size.height);
  }

  bool _visible(int idx) =>
      idx >= 0 && idx < landmarks.length && landmarks[idx].visibility > 0.3;

  bool _jointInRules(int idx) =>
      ruleResults.any((r) => r.jointA == idx || r.jointB == idx || r.jointC == idx);

  @override
  void paint(Canvas canvas, Size size) {
    if (landmarks.isEmpty) return;

    final jointStatus = _jointStatus;
    final rulesByVertex = _rulesByVertex;

    // ── 1. Draw bone connections ─────────────────────────────────────────────
    final bonePaint = Paint()
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (final conn in poseConnections) {
      final a = conn[0], b = conn[1];
      if (!_visible(a) || !_visible(b)) continue;
      final ptA = _pt(a, size);
      final ptB = _pt(b, size);

      final okA = jointStatus[a] ?? true;
      final okB = jointStatus[b] ?? true;
      final bothOk = okA && okB;

      final aInRules = _jointInRules(a);
      final bInRules = _jointInRules(b);

      Color lineColor;
      if (!aInRules && !bInRules) {
        lineColor = AppTheme.primaryBlue.withValues(alpha: 0.4);
      } else {
        lineColor = bothOk
            ? AppTheme.successGreen.withValues(alpha: 0.8)
            : AppTheme.errorRed.withValues(alpha: 0.8);
      }

      bonePaint.color = lineColor;
      canvas.drawLine(ptA, ptB, bonePaint);
    }

    // ── 2. Draw angle arcs at each vertex joint ──────────────────────────────
    for (final entry in rulesByVertex.entries) {
      final vertexIdx = entry.key;
      final rules = entry.value;
      if (!_visible(vertexIdx)) continue;

      final vertexPt = _pt(vertexIdx, size);

      for (final rule in rules) {
        if (!_visible(rule.jointA) || !_visible(rule.jointC)) continue;
        final ptA = _pt(rule.jointA, size);
        final ptC = _pt(rule.jointC, size);
        _drawAngleArc(canvas, vertexPt, ptA, ptC, rule, size);
        _drawAngleLabel(canvas, vertexPt, ptA, ptC, rule, size);
      }
    }

    // ── 3. Draw joint dots ───────────────────────────────────────────────────
    final dotPaint = Paint()..style = PaintingStyle.fill;
    final outlinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    for (int i = 0; i < math.min(landmarks.length, 33); i++) {
      if (!_visible(i)) continue;
      final pt = _pt(i, size);
      final inRules = _jointInRules(i);
      final isVertex = rulesByVertex.containsKey(i);

      Color dotColor;
      if (!inRules) {
        dotColor = AppTheme.primaryBlue.withValues(alpha: 0.5);
      } else {
        final ok = jointStatus[i] ?? true;
        dotColor = ok ? AppTheme.successGreen : AppTheme.errorRed;
      }

      if (isVertex) {
        dotPaint.color = dotColor.withValues(alpha: 0.2);
        canvas.drawCircle(pt, 12, dotPaint);
        dotPaint.color = dotColor.withValues(alpha: 0.4);
        canvas.drawCircle(pt, 8, dotPaint);
      }

      dotPaint.color = dotColor;
      canvas.drawCircle(pt, isVertex ? 5 : 3.5, dotPaint);

      outlinePaint.color = Colors.white.withValues(alpha: 0.6);
      canvas.drawCircle(pt, isVertex ? 5 : 3.5, outlinePaint);
    }
  }

  void _drawAngleArc(
    Canvas canvas, Offset vertex, Offset ptA, Offset ptC,
    RuleResult rule, Size size,
  ) {
    final radius = math.min(size.width, size.height) * 0.06;
    final angleA = math.atan2(ptA.dy - vertex.dy, ptA.dx - vertex.dx);
    final angleC = math.atan2(ptC.dy - vertex.dy, ptC.dx - vertex.dx);

    double sweepAngle = angleC - angleA;
    while (sweepAngle > math.pi)  sweepAngle -= 2 * math.pi;
    while (sweepAngle < -math.pi) sweepAngle += 2 * math.pi;

    // Guard: skip collinear joints to avoid canvas assertion errors
    if (sweepAngle.abs() < 0.01) return;

    final color = rule.isCorrect ? AppTheme.successGreen : AppTheme.errorRed;
    final bodyPartColor = AppTheme.bodyPartColor(rule.bodyPart);
    final arcRect = Rect.fromCircle(center: vertex, radius: radius);

    // Filled arc
    final fillPaint = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(vertex.dx, vertex.dy)
      ..arcTo(arcRect, angleA, sweepAngle, false)
      ..close();
    canvas.drawPath(path, fillPaint);

    // Arc border
    canvas.drawArc(
      arcRect, angleA, sweepAngle, false,
      Paint()
        ..color = color.withValues(alpha: 0.85)
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke,
    );

    // Boundary tick marks
    _drawRayLine(canvas, vertex, angleA, radius * 0.6, radius * 1.0, bodyPartColor.withValues(alpha: 0.5));
    _drawRayLine(canvas, vertex, angleC, radius * 0.6, radius * 1.0, bodyPartColor.withValues(alpha: 0.5));
  }

  void _drawRayLine(Canvas canvas, Offset origin, double angle, double from, double to, Color color) {
    final start = Offset(origin.dx + from * math.cos(angle), origin.dy + from * math.sin(angle));
    final end   = Offset(origin.dx + to   * math.cos(angle), origin.dy + to   * math.sin(angle));
    canvas.drawLine(start, end, Paint()..color = color..strokeWidth = 1.2..style = PaintingStyle.stroke);
  }

  void _drawAngleLabel(
    Canvas canvas, Offset vertex, Offset ptA, Offset ptC,
    RuleResult rule, Size size,
  ) {
    final radius = math.min(size.width, size.height) * 0.06;
    final angleA = math.atan2(ptA.dy - vertex.dy, ptA.dx - vertex.dx);
    final angleC = math.atan2(ptC.dy - vertex.dy, ptC.dx - vertex.dx);

    double diff = angleC - angleA;
    while (diff > math.pi)  diff -= 2 * math.pi;
    while (diff < -math.pi) diff += 2 * math.pi;
    final midAngle = angleA + diff / 2;

    final labelPos = Offset(
      vertex.dx + (radius + 14) * math.cos(midAngle),
      vertex.dy + (radius + 14) * math.sin(midAngle),
    );

    final color = rule.isCorrect ? AppTheme.successGreen : AppTheme.errorRed;

    final bubbleRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: labelPos, width: 52, height: 30),
      const Radius.circular(6),
    );
    canvas.drawRRect(bubbleRect, Paint()..color = AppTheme.bgColor.withValues(alpha: 0.82));
    canvas.drawRRect(bubbleRect, Paint()
      ..color = color.withValues(alpha: 0.7)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke);

    _drawText(canvas, '${rule.angle.round()}°', labelPos.translate(0, -6), color, 11.0, bold: true);
    _drawText(canvas, '${rule.minAngle.round()}-${rule.maxAngle.round()}°', labelPos.translate(0, 6), AppTheme.textGrey, 8.0);
  }

  void _drawText(Canvas canvas, String text, Offset position, Color color, double fontSize, {bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(
        color: color, fontSize: fontSize,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      )),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, position - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(SkeletonPainter old) => true;
}