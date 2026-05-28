from pydantic import BaseModel
from typing import Optional
from datetime import datetime

class DeviceBase(BaseModel):
    device_id: str
    patient_id: Optional[int] = None
    battery_level: Optional[int] = 100
    status: Optional[str] = "offline"

class DeviceCreate(BaseModel):
    device_id: str
    patient_id: int

class DeviceResponse(DeviceBase):
    id: int
    api_key: str
    status: str
    battery_level: int
    firmware_version: Optional[str] = None
    last_sync: Optional[datetime] = None

    class Config:
        from_attributes = True

class SyncSettingsBase(BaseModel):
    sync_heart_rate: bool = True
    sync_activity: bool = True
    sync_sleep: bool = True
    sync_location: bool = True
    sync_workouts: bool = True
    auto_sync_enabled: bool = True

class SyncSettingsCreate(SyncSettingsBase):
    patient_id: int

class SyncSettingsResponse(SyncSettingsBase):
    id: int
    patient_id: int
    created_at: datetime
    
    class Config:
        from_attributes = True

class DeviceMetricsResponse(BaseModel):
    heart_rate: Optional[float] = None
    step_count: Optional[int] = None
    calories_burned: Optional[float] = None
    active_minutes: Optional[int] = None
    sleep_duration: Optional[float] = None

class DeviceBatteryResponse(BaseModel):
    battery_percentage: int
    estimated_remaining_time: str  # e.g. "12h 30m"
    power_mode: str  # NORMAL, POWER_SAVING
