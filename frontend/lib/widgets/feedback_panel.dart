import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

class FeedbackPanel extends StatelessWidget {
  final bool postureCorrect;
  final List<String> feedback;
  final List<RuleResult> ruleResults;
  final int repCount;

  const FeedbackPanel({
    super.key,
    required this.postureCorrect,
    required this.feedback,
    required this.ruleResults,
    required this.repCount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      decoration: BoxDecoration(
        color: AppTheme.bgColor.withValues(alpha: 0.93),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: postureCorrect
              ? AppTheme.successGreen.withValues(alpha: 0.45)
              : AppTheme.errorRed.withValues(alpha: 0.45),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          if (ruleResults.isNotEmpty) _buildSegmentRow(),
          if (!postureCorrect) _buildFeedbackList(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Row(
        children: [
          Container(
            width: 9, height: 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: postureCorrect ? AppTheme.successGreen : AppTheme.errorRed,
              boxShadow: [BoxShadow(
                color: (postureCorrect ? AppTheme.successGreen : AppTheme.errorRed).withValues(alpha: 0.5),
                blurRadius: 8, spreadRadius: 2,
              )],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            postureCorrect ? 'CORRECT POSTURE' : 'ADJUST POSTURE',
            style: TextStyle(
              color: postureCorrect ? AppTheme.successGreen : AppTheme.errorRed,
              fontWeight: FontWeight.w700, fontSize: 12, letterSpacing: 1.2,
            ),
          ),
          const Spacer(),
          _repBadge(),
        ],
      ),
    );
  }

  Widget _repBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: AppTheme.primaryBlue.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppTheme.primaryBlue.withValues(alpha: 0.4)),
    ),
    child: Row(
      children: [
        const Icon(Icons.repeat, color: AppTheme.primaryBlue, size: 13),
        const SizedBox(width: 4),
        Text('$repCount reps',
          style: const TextStyle(color: AppTheme.primaryBlue, fontSize: 12, fontWeight: FontWeight.w600)),
      ],
    ),
  );

  Widget _buildSegmentRow() {
    return Container(
      height: 36,
      margin: const EdgeInsets.only(bottom: 4),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: ruleResults.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (_, i) {
          final r = ruleResults[i];
          final color = r.isCorrect ? AppTheme.successGreen : AppTheme.errorRed;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                Icon(r.isCorrect ? Icons.check : Icons.close, color: color, size: 11),
                const SizedBox(width: 4),
                Text(
                  '${r.segmentName} ${r.angle.round()}°',
                  style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFeedbackList() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 2, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(color: AppTheme.borderColor, height: 1),
          const SizedBox(height: 8),
          ...feedback.map((f) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline, color: AppTheme.errorRed, size: 13),
                const SizedBox(width: 6),
                Expanded(child: Text(f,
                  style: const TextStyle(color: AppTheme.textWhite, fontSize: 12, height: 1.4))),
              ],
            ),
          )),
        ],
      ),
    );
  }
}