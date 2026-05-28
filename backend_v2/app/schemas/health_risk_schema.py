from pydantic import BaseModel
from typing import Optional
from datetime import datetime

class HealthRiskBase(BaseModel):
    risk_type: str
    severity: str
    message: Optional[str] = None
    resolved: Optional[bool] = False

class HealthRiskCreate(HealthRiskBase):
    patient_id: int

class HealthRiskResponse(HealthRiskBase):
    id: int
    patient_id: int
    detected_at: datetime
    resolved_at: Optional[datetime] = None

    class Config:
        from_attributes = True
