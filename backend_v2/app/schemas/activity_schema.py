from pydantic import BaseModel
from typing import List, Optional
from datetime import datetime

# --- Exercise ---
class ExerciseBase(BaseModel):
    name: str
    type: str
    duration: int
    calories: int
    intensity: str

class ExerciseCreate(ExerciseBase):
    patient_id: int
    timestamp: Optional[datetime] = None

class ExerciseResponse(ExerciseBase):
    id: int
    patient_id: int
    timestamp: datetime

    class Config:
        from_attributes = True

# --- Water ---
class WaterBase(BaseModel):
    type: str = "Water"
    quantity: int

class WaterCreate(WaterBase):
    patient_id: int
    timestamp: Optional[datetime] = None

class WaterResponse(WaterBase):
    id: int
    patient_id: int
    timestamp: datetime

    class Config:
        from_attributes = True

# --- Sleep ---
class SleepBase(BaseModel):
    bedtime: datetime
    wake_up: datetime
    quality: str

class SleepCreate(SleepBase):
    patient_id: int

class SleepResponse(SleepBase):
    id: int
    patient_id: int

    class Config:
        from_attributes = True

# --- Summary & History ---
class ActivitySummaryResponse(BaseModel):
    total_steps: int = 0
    total_water: int = 0
    total_exercise_minutes: int = 0
    last_sleep_duration: str = "0h 0m"

class ActivityHistoryResponse(BaseModel):
    exercises: List[ExerciseResponse]
    water_intake: List[WaterResponse]
    sleep_records: List[SleepResponse]
    summary: ActivitySummaryResponse
[
]
