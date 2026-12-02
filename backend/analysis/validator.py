from typing import List, Tuple, Dict, Any
from database.queries import get_angle_rules
from pose_estimation.estimator import calculate_angle, get_point


def validate_posture(landmarks: list, exercise_id: int) -> Tuple[bool, List[str], List[Dict]]:
    """
    For each angle_rule:
      - effective_min = min_angle - tolerance
      - effective_max = max_angle + tolerance
      - if angle < effective_min  → feedback_low
      - if angle > effective_max  → feedback_high
      - else                      → feedback_ok
    Returns (all_correct, feedback_messages, detailed_rule_results)
    """
    rules = get_angle_rules(exercise_id)
    if not rules:
        return True, ["No rules configured for this exercise."], []

    feedback: List[str] = []
    rule_results: List[Dict] = []
    all_correct = True

    for rule in rules:
        pt_a = get_point(landmarks, rule["joint_a"])
        pt_b = get_point(landmarks, rule["joint_b"])
        pt_c = get_point(landmarks, rule["joint_c"])

        if pt_a is None or pt_b is None or pt_c is None:
            continue

        angle = calculate_angle(pt_a, pt_b, pt_c)
        tol = rule["tolerance"]
        eff_min = rule["min_angle"] - tol
        eff_max = rule["max_angle"] + tol

        if angle < eff_min:
            is_correct = False
            msg = rule["feedback_low"]
        elif angle > eff_max:
            is_correct = False
            msg = rule["feedback_high"]
        else:
            is_correct = True
            msg = rule["feedback_ok"]

        if not is_correct:
            all_correct = False
            feedback.append(f"[{rule['segment_name']}] {msg}")

        rule_results.append({
            "rule_id":       rule["id"],
            "segment_name":  rule["segment_name"],
            "body_part":     rule["body_part"],
            "joint_a":       rule["joint_a"],
            "joint_b":       rule["joint_b"],
            "joint_c":       rule["joint_c"],
            "angle":         angle,
            "min_angle":     rule["min_angle"],
            "max_angle":     rule["max_angle"],
            "tolerance":     tol,
            "eff_min":       eff_min,
            "eff_max":       eff_max,
            "is_correct":    is_correct,
            "feedback":      msg,
            "reference_line": rule["reference_line"],
        })

    if not feedback:
        feedback = ["Great posture! Keep it up."]

    return all_correct, feedback, rule_results


def count_reps(angle_history: List[float], min_angle: float, max_angle: float) -> int:
    if len(angle_history) < 2:
        return 0
    mid = (min_angle + max_angle) / 2
    reps = 0
    below = angle_history[0] < mid
    for angle in angle_history[1:]:
        now_below = angle < mid
        if now_below != below:
            if not now_below:
                reps += 1
            below = now_below
    return reps
