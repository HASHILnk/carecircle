from pydantic import BaseModel
from typing import Optional
from datetime import datetime

class AlertBase(BaseModel):
    alert_type: str
    alert_message: Optional[str] = None
    status: Optional[str] = "ACTIVE"

class AlertCreate(AlertBase):
    patient_id: int
    device_id: int

class AlertResponse(AlertBase):
    id: int
    patient_id: int
    device_id: int
    created_at: datetime
    resolved_at: Optional[datetime] = None

    class Config:
        from_attributes = True
