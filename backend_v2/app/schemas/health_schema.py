from pydantic import BaseModel
from typing import Optional
from datetime import datetime

class HealthDataBase(BaseModel):
    heart_rate: Optional[float] = None
    blood_oxygen: Optional[float] = None
    body_temperature: Optional[float] = None
    step_count: Optional[int] = 0
    fall_detected: Optional[bool] = False
    latitude: Optional[float] = None
    longitude: Optional[float] = None

class HealthDataCreate(HealthDataBase):
    patient_id: Optional[int] = None
    # ESP32 specific data structure might not include patient_id in payload if authenticated via device_id
    # but for schema validation we might need it or handle it in router

class HealthDataESP32In(HealthDataBase):
    # Data structure sent by ESP32
    pass

class HealthDataResponse(HealthDataBase):
    id: int
    patient_id: int
    created_at: datetime
    geofence_zone: Optional[str] = "N/A"
    is_inside_geofence: bool = True

    class Config:
        from_attributes = True
