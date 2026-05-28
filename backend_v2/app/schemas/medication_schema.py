from pydantic import BaseModel
from typing import Optional, List
from datetime import datetime, date

class MedicationBase(BaseModel):
    medicine_name: str
    dosage: str
    frequency: str
    start_date: date
    end_date: Optional[date] = None
    preferred_times: Optional[str] = None  # Comma-separated times e.g. "08:00,20:00"
    reminder_enabled: bool = True
    notes: Optional[str] = None

class MedicationCreate(MedicationBase):
    patient_id: int

class MedicationScheduleResponse(BaseModel):
    id: int
    medication_id: int
    scheduled_time: datetime
    status: str
    taken_time: Optional[datetime] = None

    class Config:
        from_attributes = True

class MedicationResponse(MedicationBase):
    id: int
    patient_id: int
    created_at: datetime
    schedules: List[MedicationScheduleResponse] = []

    class Config:
        from_attributes = True

class MedicationAdherenceResponse(BaseModel):
    patient_id: int
    adherence_percentage: float
    total_doses: int
    taken_doses: int
