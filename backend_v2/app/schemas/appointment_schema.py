from pydantic import BaseModel
from typing import Optional, List
from datetime import date, time, datetime

class AppointmentBase(BaseModel):
    doctor_name: str
    doctor_specialty: Optional[str] = None
    appointment_date: date
    appointment_time: time
    location: Optional[str] = None
    consultation_type: str = "IN_PERSON"
    meeting_link: Optional[str] = None
    notes: Optional[str] = None
    status: str = "UPCOMING"

class AppointmentCreate(AppointmentBase):
    patient_id: int

class AppointmentResponse(AppointmentBase):
    id: int
    patient_id: int
    created_at: datetime

    class Config:
        from_attributes = True

class AppointmentReschedule(BaseModel):
    appointment_date: date
    appointment_time: time
