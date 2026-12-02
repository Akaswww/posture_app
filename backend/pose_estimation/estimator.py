import math
import numpy as np
import mediapipe as mp

mp_pose = mp.solutions.pose
_pose = None


def get_pose_detector():
    global _pose
    if _pose is None:
        _pose = mp_pose.Pose(
            static_image_mode=False,
            model_complexity=1,
            smooth_landmarks=True,
            min_detection_confidence=0.5,
            min_tracking_confidence=0.5,
        )
    return _pose


def calculate_angle(a, b, c) -> float:
    """Angle at vertex b, formed by rays b→a and b→c. Returns degrees."""
    a = np.array(a[:2])
    b = np.array(b[:2])
    c = np.array(c[:2])
    ba = a - b
    bc = c - b
    cosine = np.dot(ba, bc) / (np.linalg.norm(ba) * np.linalg.norm(bc) + 1e-10)
    cosine = np.clip(cosine, -1.0, 1.0)
    return round(math.degrees(math.acos(cosine)), 2)


def extract_landmarks(image_rgb):
    detector = get_pose_detector()
    results = detector.process(image_rgb)
    if not results.pose_landmarks:
        return None, None
    lm = results.pose_landmarks.landmark
    landmarks = [(l.x, l.y, l.z, l.visibility) for l in lm]
    return landmarks, results.pose_landmarks


def get_point(landmarks, idx):
    if idx >= len(landmarks):
        return None
    l = landmarks[idx]
    return (l[0], l[1], l[2])
