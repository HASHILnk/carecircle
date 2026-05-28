from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from ..database import get_db
from ..models.activity import ActivityExercise, ActivityWater, ActivitySleep
from ..models.health_data import HealthData
from ..schemas.activity_schema import ExerciseCreate, ExerciseResponse, WaterCreate, WaterResponse, SleepCreate, SleepResponse, ActivityHistoryResponse, ActivitySummaryResponse
from datetime import datetime, date, timedelta
import sqlalchemy as sa
from typing import List

router = APIRouter(prefix="/api/activity", tags=["activity"])

@router.get("/history/{patient_id}", response_model=ActivityHistoryResponse)
def get_activity_history(patient_id: int, db: Session = Depends(get_db)):
    today = date.today()
    start_of_day = datetime.combine(today, datetime.min.time())
    
    # 1. Fetch Today's Records
    exercises = db.query(ActivityExercise).filter(
        ActivityExercise.patient_id == patient_id,
        ActivityExercise.timestamp >= start_of_day
    ).all()
    
    water_intake = db.query(ActivityWater).filter(
        ActivityWater.patient_id == patient_id,
        ActivityWater.timestamp >= start_of_day
    ).all()
    
    sleep_records = db.query(ActivitySleep).filter(
        ActivitySleep.patient_id == patient_id,
        ActivitySleep.created_at >= start_of_day
    ).all()
    
    # 2. Calculate Summary
    total_steps = db.query(sa.func.max(HealthData.step_count)).filter(
        HealthData.patient_id == patient_id,
        HealthData.created_at >= start_of_day
    ).scalar() or 0
    
    total_water = sum(w.quantity for w in water_intake)
    total_exercise_minutes = sum(ex.duration for ex in exercises)
    
    last_sleep_duration = "0h 0m"
    if sleep_records:
        latest_sleep = max(sleep_records, key=lambda s: s.wake_up)
        diff = latest_sleep.wake_up - latest_sleep.bedtime
        hours, remainder = divmod(diff.total_seconds(), 3600)
        minutes, _ = divmod(remainder, 60)
        last_sleep_duration = f"{int(hours)}h {int(minutes)}m"

    summary = ActivitySummaryResponse(
        total_steps=total_steps,
        total_water=total_water,
        total_exercise_minutes=total_exercise_minutes,
        last_sleep_duration=last_sleep_duration
    )
    
    return ActivityHistoryResponse(
        exercises=exercises,
        water_intake=water_intake,
        sleep_records=sleep_records,
        summary=summary
    )

@router.post("/exercise", response_model=ExerciseResponse)
def add_exercise(data: ExerciseCreate, db: Session = Depends(get_db)):
    new_exercise = ActivityExercise(**data.dict())
    db.add(new_exercise)
    db.commit()
    db.refresh(new_exercise)
    return new_exercise

@router.post("/water", response_model=WaterResponse)
def add_water(data: WaterCreate, db: Session = Depends(get_db)):
    new_water = ActivityWater(**data.dict())
    db.add(new_water)
    db.commit()
    db.refresh(new_water)
    return new_water

@router.post("/sleep", response_model=SleepResponse)
def add_sleep(data: SleepCreate, db: Session = Depends(get_db)):
    new_sleep = ActivitySleep(**data.dict())
    db.add(new_sleep)
    db.commit()
    db.refresh(new_sleep)
    return new_sleep
