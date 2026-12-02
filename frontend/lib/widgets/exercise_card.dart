import 'package:flutter/material.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';

IconData _iconForPart(String part) {
  switch (part.toLowerCase()) {
    case 'legs':       return Icons.directions_walk;
    case 'arms':       return Icons.fitness_center;
    case 'core':       return Icons.self_improvement;
    case 'shoulders':  return Icons.sports_handball;
    case 'back':       return Icons.accessibility_new;
    case 'chest':      return Icons.sports_mma;
    case 'full body':  return Icons.sports_gymnastics;
    default:           return Icons.fitness_center;
  }
}

Color _colorForPart(String part) {
  switch (part.toLowerCase()) {
    case 'legs':       return AppTheme.legColor;
    case 'arms':       return AppTheme.armColor;
    case 'core':       return AppTheme.coreColor;
    case 'shoulders':  return AppTheme.shoulderColor;
    case 'back':       return AppTheme.backColor;
    case 'chest':      return const Color(0xFFFF4081);
    case 'full body':  return AppTheme.primaryBlue;
    default:           return AppTheme.primaryBlue;
  }
}

class ExerciseCard extends StatelessWidget {
  final Exercise exercise;
  final VoidCallback onTap;

  const ExerciseCard({super.key, required this.exercise, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = _colorForPart(exercise.bodyPart);
    final icon  = _iconForPart(exercise.bodyPart);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        decoration: BoxDecoration(
          color: AppTheme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 50, height: 50,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: 0.35)),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(exercise.exerciseName,
                      style: const TextStyle(color: AppTheme.textWhite, fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        _badge(exercise.exerciseCode, AppTheme.primaryBlue),
                        const SizedBox(width: 6),
                        _badge(exercise.bodyPart, color),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.play_arrow_rounded, color: color, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
  );
}