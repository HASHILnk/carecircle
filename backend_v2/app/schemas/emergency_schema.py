from pydantic import BaseModel
from typing import Optional
from datetime import datetime

class EmergencyContactBase(BaseModel):
    name: str
    relationship: str
    phone: str
    email: Optional[str] = None
    priority: Optional[int] = 1
    notes: Optional[str] = None
    is_primary: bool = False

class EmergencyContactCreate(EmergencyContactBase):
    patient_id: int

class EmergencyContactResponse(EmergencyContactBase):
    id: int
    patient_id: int

    class Config:
        from_attributes = True

class EmergencyEventResponse(BaseModel):
    id: int
    patient_id: int
    alert_id: int
    emergency_status: str
    response_received: bool
    emergency_contact_id: Optional[int] = None
    countdown_seconds: int
    created_at: datetime
    expires_at: Optional[datetime] = None
    resolved_at: Optional[datetime] = None

    class Config:
        from_attributes = True
