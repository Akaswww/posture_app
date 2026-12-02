import base64, sys, os
import cv2
import numpy as np
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import List, Optional

sys.path.insert(0, os.path.dirname(__file__))

from database.init_db import init_db
from database.queries import get_all_exercises, search_exercises, get_body_parts, get_exercises_by_body_part
from pose_estimation.estimator import extract_landmarks
from analysis.validator import validate_posture

app = FastAPI(title="PostureAI API", version="2.0.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])


@app.on_event("startup")
def startup():
    init_db()


# ── Models ────────────────────────────────────────────────────────────────────

class FrameRequest(BaseModel):
    exercise_id: int
    frame_base64: str


class LandmarkPoint(BaseModel):
    x: float
    y: float
    z: float
    visibility: float


class RuleResult(BaseModel):
    rule_id: int
    segment_name: str
    body_part: str
    joint_a: int
    joint_b: int
    joint_c: int
    angle: float
    min_angle: float
    max_angle: float
    tolerance: float
    eff_min: float
    eff_max: float
    is_correct: bool
    feedback: str
    reference_line: str


class AnalysisResponse(BaseModel):
    posture_correct: bool
    feedback: List[str]
    landmarks: Optional[List[LandmarkPoint]]
    rule_results: Optional[List[RuleResult]]
    rep_angle: Optional[float]


# ── Endpoints ─────────────────────────────────────────────────────────────────

@app.get("/body-parts")
def list_body_parts():
    return get_body_parts()


@app.get("/exercises")
def list_exercises(q: Optional[str] = None, body_part: Optional[str] = None):
    if q:
        return search_exercises(q)
    if body_part:
        return get_exercises_by_body_part(body_part)
    return get_all_exercises()


@app.post("/analyze", response_model=AnalysisResponse)
def analyze_frame(req: FrameRequest):
    try:
        img_data = base64.b64decode(req.frame_base64)
        np_arr = np.frombuffer(img_data, np.uint8)
        frame_bgr = cv2.imdecode(np_arr, cv2.IMREAD_COLOR)
    except Exception as e:
        raise HTTPException(400, f"Invalid frame: {e}")

    if frame_bgr is None:
        raise HTTPException(400, "Could not decode image")

    frame_rgb = cv2.cvtColor(frame_bgr, cv2.COLOR_BGR2RGB)
    landmarks, _ = extract_landmarks(frame_rgb)

    if landmarks is None:
        return AnalysisResponse(
            posture_correct=False,
            feedback=["No person detected — stand in front of the camera."],
            landmarks=None, rule_results=None, rep_angle=None,
        )

    posture_correct, feedback, rule_results = validate_posture(landmarks, req.exercise_id)

    lm_out = [LandmarkPoint(x=l[0], y=l[1], z=l[2], visibility=l[3]) for l in landmarks]
    rr_out = [RuleResult(**r) for r in rule_results]
    rep_angle = rule_results[0]["angle"] if rule_results else None

    return AnalysisResponse(
        posture_correct=posture_correct,
        feedback=feedback,
        landmarks=lm_out,
        rule_results=rr_out,
        rep_angle=rep_angle,
    )


@app.get("/health")
def health():
    return {"status": "ok", "version": "2.0.0"}
