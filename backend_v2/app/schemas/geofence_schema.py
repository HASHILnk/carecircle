from pydantic import BaseModel
from typing import Optional
from datetime import datetime

class GeofenceBase(BaseModel):
    zone_name: str
    latitude: float
    longitude: float
    radius: float
    active: Optional[bool] = True

class GeofenceCreate(GeofenceBase):
    patient_id: int

class GeofenceUpdate(BaseModel):
    zone_name: Optional[str] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    radius: Optional[float] = None
    active: Optional[bool] = None

class GeofenceResponse(GeofenceBase):
    id: int
    patient_id: int
    created_at: datetime

    class Config:
        from_attributes = True

class GeofenceEventResponse(BaseModel):
    id: int
    patient_id: int
    zone_id: int
    event_type: str
    latitude: float
    longitude: float
    created_at: datetime

    class Config:
        from_attributes = True
