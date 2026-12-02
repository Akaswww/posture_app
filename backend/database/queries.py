from .init_db import get_connection


def get_all_exercises():
    conn = get_connection()
    rows = conn.execute("""
        SELECT e.id, e.exercise_code, e.exercise_name, e.description,
               b.part_name AS body_part, b.icon_name
        FROM exercises e
        JOIN body_parts b ON e.body_part_id = b.id
        ORDER BY e.exercise_code
    """).fetchall()
    conn.close()
    return [dict(r) for r in rows]


def search_exercises(query: str):
    conn = get_connection()
    like = f"%{query}%"
    rows = conn.execute("""
        SELECT e.id, e.exercise_code, e.exercise_name, e.description,
               b.part_name AS body_part, b.icon_name
        FROM exercises e
        JOIN body_parts b ON e.body_part_id = b.id
        WHERE e.exercise_name LIKE ? OR e.exercise_code LIKE ? OR b.part_name LIKE ?
        ORDER BY e.exercise_code
    """, (like, like, like)).fetchall()
    conn.close()
    return [dict(r) for r in rows]


def get_exercises_by_body_part(part_name: str):
    conn = get_connection()
    rows = conn.execute("""
        SELECT e.id, e.exercise_code, e.exercise_name, e.description,
               b.part_name AS body_part, b.icon_name
        FROM exercises e
        JOIN body_parts b ON e.body_part_id = b.id
        WHERE b.part_name = ?
        ORDER BY e.exercise_code
    """, (part_name,)).fetchall()
    conn.close()
    return [dict(r) for r in rows]


def get_angle_rules(exercise_id: int):
    conn = get_connection()
    rows = conn.execute("""
        SELECT id, segment_name, body_part,
               joint_a, joint_b, joint_c,
               min_angle, max_angle, tolerance,
               reference_line, feedback_low, feedback_high, feedback_ok
        FROM angle_rules
        WHERE exercise_id = ?
        ORDER BY id
    """, (exercise_id,)).fetchall()
    conn.close()
    return [dict(r) for r in rows]


def get_body_parts():
    conn = get_connection()
    rows = conn.execute("SELECT part_name, icon_name FROM body_parts ORDER BY part_name").fetchall()
    conn.close()
    return [dict(r) for r in rows]
