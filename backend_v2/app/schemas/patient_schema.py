from pydantic import BaseModel
from typing import Optional

class PatientBase(BaseModel):
    name: str
    age: Optional[int] = None
    gender: Optional[str] = None
    medical_conditions: Optional[str] = None

class PatientCreate(PatientBase):
    caregiver_id: int

class PatientResponse(PatientBase):
    id: int
    caregiver_id: int

    class Config:
        from_attributes = True
