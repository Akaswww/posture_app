import sqlite3
import os

DB_PATH = os.path.join(os.path.dirname(__file__), "posture.db")


def get_connection():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn


def init_db():
    conn = get_connection()
    c = conn.cursor()

    c.executescript("""
        PRAGMA foreign_keys = ON;

        CREATE TABLE IF NOT EXISTS joints (
            id          INTEGER PRIMARY KEY,
            joint_name  TEXT NOT NULL,
            body_region TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS body_parts (
            id        INTEGER PRIMARY KEY AUTOINCREMENT,
            part_name TEXT UNIQUE NOT NULL,
            icon_name TEXT
        );

        CREATE TABLE IF NOT EXISTS exercises (
            id              INTEGER PRIMARY KEY AUTOINCREMENT,
            exercise_code   TEXT UNIQUE NOT NULL,
            exercise_name   TEXT NOT NULL,
            body_part_id    INTEGER NOT NULL,
            description     TEXT,
            FOREIGN KEY (body_part_id) REFERENCES body_parts(id)
        );

        -- Each row = one angle rule for one exercise
        -- segment_name = human label e.g. "Knee Flexion"
        -- body_part    = which body zone e.g. "Leg", "Arm", "Core", "Shoulder", "Back"
        -- joint_b      = VERTEX — angle is measured AT this joint
        -- reference_line = geometric description of how angle is measured
        -- tolerance    = ± degrees allowed beyond min/max
        -- feedback_low / feedback_high / feedback_ok = specific messages
        CREATE TABLE IF NOT EXISTS angle_rules (
            id              INTEGER PRIMARY KEY AUTOINCREMENT,
            exercise_id     INTEGER NOT NULL,
            segment_name    TEXT NOT NULL,
            body_part       TEXT NOT NULL,
            joint_a         INTEGER NOT NULL,
            joint_b         INTEGER NOT NULL,
            joint_c         INTEGER NOT NULL,
            min_angle       REAL NOT NULL,
            max_angle       REAL NOT NULL,
            tolerance       REAL NOT NULL DEFAULT 10.0,
            reference_line  TEXT NOT NULL,
            feedback_low    TEXT NOT NULL,
            feedback_high   TEXT NOT NULL,
            feedback_ok     TEXT NOT NULL,
            FOREIGN KEY (exercise_id) REFERENCES exercises(id)
        );
    """)

    # ── JOINTS ────────────────────────────────────────────────────────────────
    joints = [
        (0,  "NOSE",             "UPPER"),
        (11, "LEFT_SHOULDER",    "UPPER"),
        (12, "RIGHT_SHOULDER",   "UPPER"),
        (13, "LEFT_ELBOW",       "UPPER"),
        (14, "RIGHT_ELBOW",      "UPPER"),
        (15, "LEFT_WRIST",       "UPPER"),
        (16, "RIGHT_WRIST",      "UPPER"),
        (23, "LEFT_HIP",         "CORE"),
        (24, "RIGHT_HIP",        "CORE"),
        (25, "LEFT_KNEE",        "LOWER"),
        (26, "RIGHT_KNEE",       "LOWER"),
        (27, "LEFT_ANKLE",       "LOWER"),
        (28, "RIGHT_ANKLE",      "LOWER"),
        (29, "LEFT_HEEL",        "LOWER"),
        (30, "RIGHT_HEEL",       "LOWER"),
        (31, "LEFT_FOOT_INDEX",  "LOWER"),
        (32, "RIGHT_FOOT_INDEX", "LOWER"),
    ]
    c.executemany("INSERT OR IGNORE INTO joints VALUES (?,?,?)", joints)

    # ── BODY PARTS ────────────────────────────────────────────────────────────
    body_parts = [
        ("Legs",       "directions_walk"),
        ("Arms",       "fitness_center"),
        ("Core",       "self_improvement"),
        ("Shoulders",  "sports_handball"),
        ("Back",       "accessibility_new"),
        ("Full Body",  "sports_gymnastics"),
        ("Chest",      "sports_mma"),
    ]
    c.executemany(
        "INSERT OR IGNORE INTO body_parts (part_name, icon_name) VALUES (?,?)", body_parts
    )
    conn.commit()

    bp = {r["part_name"]: r["id"] for r in c.execute("SELECT * FROM body_parts")}

    # ── EXERCISES ─────────────────────────────────────────────────────────────
    exercises = [
        ("EX001", "Squat",          bp["Legs"],      "Compound lower-body: quads, glutes, hamstrings"),
        ("EX002", "Deadlift",       bp["Back"],      "Posterior chain: hamstrings, glutes, erector spinae"),
        ("EX003", "Bicep Curl",     bp["Arms"],      "Isolation: biceps brachii"),
        ("EX004", "Push Up",        bp["Full Body"], "Bodyweight push: chest, triceps, anterior deltoid"),
        ("EX005", "Shoulder Press", bp["Shoulders"], "Vertical press: deltoids and triceps"),
        ("EX006", "Lunge",          bp["Legs"],      "Unilateral lower-body: quads, glutes, hip flexors"),
        ("EX007", "Plank",          bp["Core"],      "Isometric core stability: abs, glutes, shoulders"),
        ("EX008", "Bent Over Row",  bp["Back"],      "Horizontal pull: lats, rhomboids, biceps"),
        ("EX009", "Hip Thrust",     bp["Legs"],      "Glute isolation: gluteus maximus, hamstrings"),
        ("EX010", "Pull Up",        bp["Back"],      "Vertical pull: lats, biceps, rear deltoid"),
        ("EX011", "Leg Raise",      bp["Core"],      "Core isolation: lower abs, hip flexors"),
        ("EX012", "Jump Squat",     bp["Legs"],      "Plyometric: quads, glutes, calves, explosive power"),
        ("EX013", "Bench Press",    bp["Chest"],     "Horizontal push: pectorals, triceps, anterior deltoid"),
        ("EX014", "Lateral Raise",  bp["Shoulders"], "Isolation: medial deltoid"),
        ("EX015", "Romanian Deadlift", bp["Back"],   "Hip hinge: hamstrings, glutes, lower back"),
    ]
    c.executemany(
        "INSERT OR IGNORE INTO exercises (exercise_code, exercise_name, body_part_id, description) VALUES (?,?,?,?)",
        exercises,
    )
    conn.commit()

    ex = {r["exercise_code"]: r["id"] for r in c.execute("SELECT * FROM exercises")}

    count = c.execute("SELECT COUNT(*) FROM angle_rules").fetchone()[0]
    if count > 0:
        conn.close()
        print("DB already seeded.")
        return

    # ── ANGLE RULES (research-aligned biomechanics data) ──────────────────────
    # Format: (exercise_id, segment_name, body_part,
    #          joint_a, joint_b, joint_c,
    #          min_angle, max_angle, tolerance,
    #          reference_line,
    #          feedback_low, feedback_high, feedback_ok)

    rules = [

        # ══════════════════════════════════════════════════════════════════════
        # EX001 — SQUAT
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX001"], "Hip Flexion", "Leg",
         11, 23, 25,   100.0, 135.0, 15.0,
         "Angle at the hip between torso (shoulder→hip) and thigh (hip→knee). Measures hip flexion depth.",
         "Squat deeper — hip angle too open, not enough depth",
         "Hip angle too closed — you may be leaning too far forward",
         "Hip angle is good — great squat depth"),

        (ex["EX001"], "Knee Flexion", "Leg",
         23, 25, 27,   70.0, 130.0, 15.0,
         "Angle at the knee between thigh (hip→knee) and shin (knee→ankle). Measures knee bend depth.",
         "Squat deeper — knees not bending enough",
         "Excessive knee bend — risk of knee stress beyond 130°",
         "Knee flexion angle is correct"),

        (ex["EX001"], "Trunk Uprightness", "Back",
         13, 11, 23,   150.0, 190.0, 10.0,
         "Angle at shoulder between upper arm (elbow→shoulder) and torso (shoulder→hip). Measures trunk lean.",
         "Lean your torso more upright — forward lean too excessive",
         "Trunk angle too open — check body alignment",
         "Trunk is upright and well aligned"),

        # ══════════════════════════════════════════════════════════════════════
        # EX002 — DEADLIFT
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX002"], "Hip Hinge", "Back",
         11, 23, 25,   90.0, 135.0, 15.0,
         "Angle at hip between torso (shoulder→hip) and thigh (hip→knee). Measures hip hinge depth during pull.",
         "Hinge deeper at hips — not enough hip flexion",
         "Hip angle too closed — excessive forward lean, risk of lower back strain",
         "Hip hinge angle is correct"),

        (ex["EX002"], "Knee Extension", "Leg",
         23, 25, 27,   150.0, 180.0, 10.0,
         "Angle at knee between thigh (hip→knee) and shin (knee→ankle). Deadlift requires near-locked knees.",
         "Legs too bent — extend knees more, keep legs nearly straight",
         "Knee hyperextension detected — slight soft bend recommended",
         "Knee position is correct for deadlift"),

        (ex["EX002"], "Spine Neutral", "Back",
         13, 11, 23,   150.0, 190.0, 10.0,
         "Angle at shoulder between elbow line (elbow→shoulder) and torso (shoulder→hip). Detects spinal flexion.",
         "Back is rounding — maintain neutral spine, engage lats",
         "Overextending back — avoid hyperextension",
         "Spine is neutral — good back position"),

        # ══════════════════════════════════════════════════════════════════════
        # EX003 — BICEP CURL
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX003"], "Elbow Flexion (L)", "Arm",
         11, 13, 15,   30.0, 160.0, 10.0,
         "Angle at the left elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist). Full curl ROM.",
         "Curl higher — elbow not fully flexed at top of movement",
         "Over-extending at bottom — control the descent, do not hyperextend",
         "Left elbow angle is correct"),

        (ex["EX003"], "Elbow Flexion (R)", "Arm",
         12, 14, 16,   30.0, 160.0, 10.0,
         "Angle at the right elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist). Full curl ROM.",
         "Curl higher with right arm — incomplete range of motion",
         "Right arm over-extended — control the lowering phase",
         "Right elbow angle is correct"),

        (ex["EX003"], "Trunk Stability", "Core",
         13, 11, 23,   160.0, 190.0, 10.0,
         "Angle at shoulder between elbow (elbow→shoulder) and hip (shoulder→hip). Detects torso swinging.",
         "Stop swinging torso forward — keep trunk upright during curl",
         "Leaning back too much — avoid using momentum",
         "Trunk is stable — good curl posture"),

        # ══════════════════════════════════════════════════════════════════════
        # EX004 — PUSH UP
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX004"], "Elbow Flexion (L)", "Arm",
         11, 13, 15,   10.0, 100.0, 10.0,
         "Angle at left elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist). Push-up depth.",
         "Go lower — chest not reaching near-ground position",
         "Arms fully locked — lower chest toward ground for full rep",
         "Left elbow depth is correct"),

        (ex["EX004"], "Elbow Flexion (R)", "Arm",
         12, 14, 16,   10.0, 100.0, 10.0,
         "Angle at right elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist). Push-up depth.",
         "Lower your right side more — uneven push up detected",
         "Right arm locked out at top — complete the rep fully",
         "Right elbow depth is correct"),

        (ex["EX004"], "Body Alignment", "Core",
         13, 11, 23,   140.0, 190.0, 10.0,
         "Angle at shoulder between elbow line and hip (shoulder→hip). Detects hip sag or piking.",
         "Hips are sagging — engage your core and glutes to stay flat",
         "Hips are piking up — lower them to maintain plank position",
         "Body is in a straight line — great form"),

        # ══════════════════════════════════════════════════════════════════════
        # EX005 — SHOULDER PRESS (Overhead Press)
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX005"], "Elbow Flexion (L)", "Arm",
         11, 13, 15,   10.0, 160.0, 10.0,
         "Angle at left elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist). Full press ROM.",
         "Press higher — left arm not fully extended overhead",
         "Over-extended — maintain slight soft lock at the top",
         "Left arm extension is correct"),

        (ex["EX005"], "Elbow Flexion (R)", "Arm",
         12, 14, 16,   10.0, 160.0, 10.0,
         "Angle at right elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist). Full press ROM.",
         "Press higher — right arm not fully extended overhead",
         "Right arm over-extended at top",
         "Right arm extension is correct"),

        (ex["EX005"], "Trunk Vertical", "Core",
         13, 11, 23,   160.0, 190.0, 10.0,
         "Angle at shoulder measuring torso lean (elbow→shoulder→hip). Overhead press requires upright trunk.",
         "Leaning forward — keep torso vertical during press",
         "Arching lower back excessively — engage core and glutes",
         "Trunk is vertical — good pressing position"),

        # ══════════════════════════════════════════════════════════════════════
        # EX006 — LUNGE
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX006"], "Front Knee Flexion", "Leg",
         23, 25, 27,   70.0, 130.0, 15.0,
         "Angle at the front knee between thigh (hip→knee) and shin (knee→ankle). Front leg drive depth.",
         "Lunge deeper — front knee angle too open",
         "Front knee going too far forward — risk of knee stress",
         "Front knee angle is correct"),

        (ex["EX006"], "Hip Flexion", "Leg",
         11, 23, 25,   80.0, 120.0, 15.0,
         "Angle at front hip between torso (shoulder→hip) and thigh (hip→knee). Measures hip dip depth.",
         "Drop your hips lower — not enough hip flexion",
         "Hip angle too closed — keep torso upright",
         "Hip angle is correct for lunge"),

        (ex["EX006"], "Trunk Uprightness", "Core",
         13, 11, 23,   160.0, 190.0, 10.0,
         "Angle at shoulder measuring trunk lean during lunge (elbow→shoulder→hip).",
         "Lean torso upright — forward lean too much during lunge",
         "Leaning back — maintain neutral upright trunk",
         "Trunk is upright — good lunge posture"),

        # ══════════════════════════════════════════════════════════════════════
        # EX007 — PLANK
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX007"], "Elbow Position (L)", "Arm",
         11, 13, 15,   80.0, 100.0, 5.0,
         "Angle at left elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist). Forearm plank = 90°.",
         "Elbow angle too acute — reposition arms at 90°",
         "Elbow angle too wide — bring forearms directly under shoulders",
         "Left elbow is at correct 90° plank position"),

        (ex["EX007"], "Hip-Spine Line (L)", "Core",
         11, 23, 25,   160.0, 185.0, 5.0,
         "Angle at hip between torso (shoulder→hip) and thigh (hip→knee). Straight body line required.",
         "Hips are sagging — squeeze glutes and engage core",
         "Hips are raised too high — lower to a straight line",
         "Body line is straight — excellent plank"),

        (ex["EX007"], "Hip-Spine Line (R)", "Core",
         12, 24, 26,   160.0, 185.0, 5.0,
         "Angle at right hip between torso (shoulder→hip) and thigh (hip→knee). Checks right side alignment.",
         "Right side hips dropping — keep hips level",
         "Right hip too elevated — maintain flat body position",
         "Right side body line is correct"),

        # ══════════════════════════════════════════════════════════════════════
        # EX008 — BENT OVER ROW
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX008"], "Hip Hinge Angle", "Back",
         11, 23, 25,   90.0, 135.0, 15.0,
         "Angle at hip between torso (shoulder→hip) and thigh (hip→knee). Bent-over position requires ~45° trunk lean.",
         "Hinge further forward — not enough hip flexion for bent-over row",
         "Too upright — hip hinge needs more forward lean",
         "Hip hinge is correct for bent-over row"),

        (ex["EX008"], "Elbow Pull (L)", "Arm",
         11, 13, 15,   30.0, 110.0, 10.0,
         "Angle at left elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist). Elbow drive during row.",
         "Pull your left elbow further back — incomplete row",
         "Elbow over-pulled — control the range",
         "Left elbow pull is correct"),

        (ex["EX008"], "Elbow Pull (R)", "Arm",
         12, 14, 16,   30.0, 110.0, 10.0,
         "Angle at right elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist). Right side row.",
         "Pull your right elbow further back — incomplete row",
         "Right elbow over-pulled — maintain control",
         "Right elbow pull is correct"),

        (ex["EX008"], "Spine Neutral", "Back",
         13, 11, 23,   150.0, 185.0, 10.0,
         "Angle at shoulder measuring spine alignment during row (elbow→shoulder→hip).",
         "Back is rounding — maintain flat spine during row",
         "Back hyperextending — keep neutral spine",
         "Spine is neutral — good row posture"),

        # ══════════════════════════════════════════════════════════════════════
        # EX009 — HIP THRUST
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX009"], "Hip Extension", "Leg",
         11, 23, 25,   90.0, 180.0, 10.0,
         "Angle at hip between torso (shoulder→hip) and thigh (hip→knee). Measures glute lockout at top.",
         "Drive hips higher — not reaching full hip extension",
         "Hip overextended — risk of lower back compensation",
         "Hip extension is complete — good glute activation"),

        (ex["EX009"], "Knee Angle", "Leg",
         23, 25, 27,   70.0, 110.0, 10.0,
         "Angle at knee between thigh (hip→knee) and shin (knee→ankle). Knee stays at ~90° throughout.",
         "Knee angle too acute — foot placement too close",
         "Knee angle too wide — foot placement too far",
         "Knee angle is correct for hip thrust"),

        # ══════════════════════════════════════════════════════════════════════
        # EX010 — PULL UP
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX010"], "Elbow Flexion (L)", "Arm",
         11, 13, 15,   100.0, 180.0, 10.0,
         "Angle at left elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist). Dead hang to chin.",
         "Pull higher — chin not reaching bar level",
         "Arm fully extended — initiate the pull from dead hang",
         "Left arm pull is in correct range"),

        (ex["EX010"], "Elbow Flexion (R)", "Arm",
         12, 14, 16,   100.0, 180.0, 10.0,
         "Angle at right elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist). Dead hang to chin.",
         "Pull higher on right side — incomplete pull-up",
         "Right arm fully extended — begin pull",
         "Right arm pull is correct"),

        (ex["EX010"], "Body Vertical", "Core",
         13, 11, 23,   150.0, 190.0, 10.0,
         "Angle at shoulder measuring torso swing (elbow→shoulder→hip). Body should stay relatively vertical.",
         "Body swinging forward — control the kip, use lat strength",
         "Excessive back arch — engage core during pull",
         "Body alignment is correct during pull-up"),

        # ══════════════════════════════════════════════════════════════════════
        # EX011 — LEG RAISE
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX011"], "Hip Flexion", "Core",
         11, 23, 25,   45.0, 110.0, 10.0,
         "Angle at hip between torso (shoulder→hip) and thigh (hip→knee). Measures leg raise height.",
         "Raise legs higher — not reaching target range",
         "Hip flexion too high — control through full range",
         "Hip flexion is correct for leg raise"),

        (ex["EX011"], "Knee Extension", "Leg",
         23, 25, 27,   160.0, 180.0, 10.0,
         "Angle at knee between thigh (hip→knee) and shin (knee→ankle). Legs must stay straight during raise.",
         "Bend in knees detected — keep legs straight throughout",
         "Knee angle beyond straight — relax knee joint slightly",
         "Legs are straight — good leg raise form"),

        # ══════════════════════════════════════════════════════════════════════
        # EX012 — JUMP SQUAT
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX012"], "Knee Flexion", "Leg",
         23, 25, 27,   70.0, 130.0, 15.0,
         "Angle at knee between thigh (hip→knee) and shin (knee→ankle). Landing/loading phase knee bend.",
         "Bend knees more on landing — absorb impact properly",
         "Excessive knee bend on landing — risk of injury",
         "Knee bend is correct for jump squat"),

        (ex["EX012"], "Hip Flexion", "Leg",
         11, 23, 25,   100.0, 140.0, 15.0,
         "Angle at hip between torso (shoulder→hip) and thigh (hip→knee). Hip load during squat phase.",
         "Sit hips back more — not loading glutes sufficiently",
         "Hip angle too closed — excessive forward lean",
         "Hip flexion is correct for jump squat"),

        (ex["EX012"], "Trunk Alignment", "Core",
         13, 11, 23,   150.0, 190.0, 10.0,
         "Angle at shoulder measuring trunk lean (elbow→shoulder→hip). Trunk should stay controlled on landing.",
         "Trunk collapsing forward on landing — brace your core",
         "Leaning back excessively — maintain forward balance",
         "Trunk alignment is correct"),

        # ══════════════════════════════════════════════════════════════════════
        # EX013 — BENCH PRESS
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX013"], "Elbow Flexion (L)", "Arm",
         11, 13, 15,   10.0, 160.0, 10.0,
         "Angle at left elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist). Bar path from chest to lockout.",
         "Lower the bar further — not reaching full depth at chest",
         "Lock out further — extend arms fully at the top",
         "Left elbow range is correct for bench press"),

        (ex["EX013"], "Elbow Flexion (R)", "Arm",
         12, 14, 16,   10.0, 160.0, 10.0,
         "Angle at right elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist).",
         "Lower right side further — uneven bar path detected",
         "Right arm not fully extended at top",
         "Right elbow range is correct"),

        (ex["EX013"], "Torso Arch", "Core",
         13, 11, 23,   150.0, 190.0, 10.0,
         "Angle at shoulder measuring torso position (elbow→shoulder→hip). Slight arch is acceptable.",
         "Too flat on bench — slight natural arch is fine",
         "Excessive arch — risk of lower back stress",
         "Torso position is correct for bench press"),

        # ══════════════════════════════════════════════════════════════════════
        # EX014 — LATERAL RAISE
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX014"], "Shoulder Abduction (L)", "Shoulder",
         23, 11, 13,   70.0, 100.0, 10.0,
         "Angle at left shoulder between hip (hip→shoulder) and upper arm (shoulder→elbow). Measures arm raise height.",
         "Raise arms higher — not reaching shoulder height",
         "Arms raised above shoulder — reduce range for safety",
         "Left shoulder abduction is at correct height"),

        (ex["EX014"], "Shoulder Abduction (R)", "Shoulder",
         24, 12, 14,   70.0, 100.0, 10.0,
         "Angle at right shoulder between hip (hip→shoulder) and upper arm (shoulder→elbow).",
         "Raise right arm higher — not reaching shoulder level",
         "Right arm raised too high — lower to shoulder height",
         "Right shoulder abduction is correct"),

        (ex["EX014"], "Elbow Soft Lock (L)", "Arm",
         11, 13, 15,   150.0, 180.0, 10.0,
         "Angle at left elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist). Arms near-straight.",
         "Left elbow too bent — keep arm nearly straight during raise",
         "Left elbow hyperextended — slight soft bend recommended",
         "Left arm is correctly extended for lateral raise"),

        (ex["EX014"], "Elbow Soft Lock (R)", "Arm",
         12, 14, 16,   150.0, 180.0, 10.0,
         "Angle at right elbow between upper arm (shoulder→elbow) and forearm (elbow→wrist).",
         "Right elbow too bent — extend arm more during raise",
         "Right elbow hyperextended — add slight soft bend",
         "Right arm is correctly extended"),

        # ══════════════════════════════════════════════════════════════════════
        # EX015 — ROMANIAN DEADLIFT
        # ══════════════════════════════════════════════════════════════════════
        (ex["EX015"], "Hip Hinge", "Back",
         11, 23, 25,   80.0, 130.0, 15.0,
         "Angle at hip between torso (shoulder→hip) and thigh (hip→knee). RDL hip hinge is deeper than conventional.",
         "Hinge further — not loading hamstrings sufficiently",
         "Hip angle too closed — risk of lower back rounding",
         "Hip hinge is correct for Romanian deadlift"),

        (ex["EX015"], "Knee Soft Bend", "Leg",
         23, 25, 27,   155.0, 175.0, 10.0,
         "Angle at knee between thigh (hip→knee) and shin (knee→ankle). RDL requires slight knee bend, not full bend.",
         "Bend knees slightly — keep soft bend throughout RDL",
         "Knees too bent — this becomes a conventional deadlift",
         "Knee bend is correct for Romanian deadlift"),

        (ex["EX015"], "Spine Neutral", "Back",
         13, 11, 23,   150.0, 185.0, 10.0,
         "Angle at shoulder measuring spine position (elbow→shoulder→hip). Flat back essential in RDL.",
         "Back rounding — maintain neutral spine, push chest forward",
         "Overextending back — risk of lumbar hyperextension",
         "Spine is neutral — excellent RDL form"),
    ]

    c.executemany("""
        INSERT INTO angle_rules
            (exercise_id, segment_name, body_part,
             joint_a, joint_b, joint_c,
             min_angle, max_angle, tolerance,
             reference_line, feedback_low, feedback_high, feedback_ok)
        VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)
    """, rules)

    conn.commit()
    conn.close()
    print(f"Database initialized: {len(exercises)} exercises, {len(rules)} angle rules.")


if __name__ == "__main__":
    init_db()
