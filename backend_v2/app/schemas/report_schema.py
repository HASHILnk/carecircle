from pydantic import BaseModel
from typing import Optional, List
from datetime import datetime

class ReportBase(BaseModel):
    report_title: str
    report_type: str
    healthcare_provider: Optional[str] = None
    category: Optional[str] = None
    summary: Optional[str] = None
    status: str = "PENDING"

class ReportCreate(ReportBase):
    patient_id: int

class ReportResponse(ReportBase):
    id: int
    patient_id: int
    file_path: Optional[str] = None
    created_at: datetime

    class Config:
        from_attributes = True

class ReportShareRequest(BaseModel):
    report_id: int
    recipient_email: str
