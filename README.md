# PostureAI v2 — Biomechanics-Based Exercise Posture Correction

## What's new in v2
- 15 exercises with research-aligned biomechanics angle rules
- Live skeleton with **angle arcs** drawn at each measured joint
- Green/red color coding per body segment (Leg, Arm, Core, Shoulder, Back)
- Angle value + valid range shown in bubble labels on the skeleton
- Tolerance-aware validation (±10-15° depending on exercise)
- Body part filter tabs on home screen
- Separate feedback_low / feedback_high / feedback_ok per rule

---

## BACKEND SETUP

```bash
cd posture_app/backend
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

Test: http://localhost:8000/exercises  
Docs: http://localhost:8000/docs

---

## FLUTTER SETUP

```bash
cd posture_app/frontend
flutter pub get
```

**Set server IP in** `lib/services/api_service.dart`:
| Device | URL |
|--------|-----|
| iOS Simulator | `http://127.0.0.1:8000` (default) |
| Android Emulator | `http://10.0.2.2:8000` |
| Real device | `http://YOUR_PC_LAN_IP:8000` |

```bash
flutter run
```

---

## DATABASE SCHEMA

### angle_rules columns
| Column | Description |
|--------|-------------|
| segment_name | Human label e.g. "Knee Flexion" |
| body_part | Zone: Leg / Arm / Core / Shoulder / Back |
| joint_a/b/c | MediaPipe indices; **joint_b = VERTEX** |
| min_angle / max_angle | Research-based ideal range |
| tolerance | ±° allowed (accounts for 2D projection error) |
| reference_line | Geometric description of how angle is measured |
| feedback_low | Message when angle < min - tolerance |
| feedback_high | Message when angle > max + tolerance |
| feedback_ok | Message when angle is within range |

### Add custom rules via SQL
```sql
INSERT INTO angle_rules
  (exercise_id, segment_name, body_part,
   joint_a, joint_b, joint_c,
   min_angle, max_angle, tolerance,
   reference_line, feedback_low, feedback_high, feedback_ok)
VALUES
  (1, 'Ankle Dorsiflexion', 'Leg',
   25, 27, 29,
   30.0, 110.0, 15.0,
   'Angle at ankle between shin (knee→ankle) and foot (ankle→heel)',
   'Ankle mobility too restricted — elevate heels if needed',
   'Excessive ankle dorsiflexion detected',
   'Ankle angle is correct');
```

---

## SKELETON OVERLAY EXPLAINED

When a person stands in front of the camera:

1. **White/Blue lines** — bone connections not being measured (neutral)
2. **Green lines** — bone segments where all angle rules pass
3. **Red lines** — bone segments with a rule violation
4. **Large glowing dots** — vertex joints where angles are being measured
5. **Angle arcs** — semi-transparent arcs drawn at each vertex joint showing:
   - The actual measured angle
   - Whether it's inside the valid range (green arc = OK, red arc = wrong)
6. **Bubble labels** — show `actual°` on top, `min-max°` range below

---

## EXERCISES & ANGLE RULES

| Code | Exercise | Rules |
|------|----------|-------|
| EX001 | Squat | Hip Flexion, Knee Flexion, Trunk Uprightness |
| EX002 | Deadlift | Hip Hinge, Knee Extension, Spine Neutral |
| EX003 | Bicep Curl | Elbow Flexion L/R, Trunk Stability |
| EX004 | Push Up | Elbow Flexion L/R, Body Alignment |
| EX005 | Shoulder Press | Elbow Flexion L/R, Trunk Vertical |
| EX006 | Lunge | Front Knee, Hip Flexion, Trunk |
| EX007 | Plank | Elbow Position, Hip-Spine Line L/R |
| EX008 | Bent Over Row | Hip Hinge, Elbow Pull L/R, Spine |
| EX009 | Hip Thrust | Hip Extension, Knee Angle |
| EX010 | Pull Up | Elbow Flexion L/R, Body Vertical |
| EX011 | Leg Raise | Hip Flexion, Knee Extension |
| EX012 | Jump Squat | Knee Flexion, Hip Flexion, Trunk |
| EX013 | Bench Press | Elbow Flexion L/R, Torso Arch |
| EX014 | Lateral Raise | Shoulder Abduction L/R, Elbow Lock L/R |
| EX015 | Romanian Deadlift | Hip Hinge, Knee Soft Bend, Spine |
