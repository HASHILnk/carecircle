import secrets
from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from ..database import get_db
from ..models.device import Device
from ..models.device_status import DeviceStatus
from ..models.data_sync_settings import DataSyncSettings
from ..models.health_data import HealthData
from ..models.geofence import Geofence
from ..schemas.device_schema import DeviceCreate, DeviceResponse, SyncSettingsCreate, SyncSettingsResponse, DeviceMetricsResponse, DeviceBatteryResponse
from ..utils.device_utils import calculate_battery_remaining
from typing import List

router = APIRouter(prefix="/api/device", tags=["Device"])

@router.get("/info/{patient_id}", response_model=DeviceResponse)
def get_device_info(patient_id: int, db: Session = Depends(get_db)):
    device = db.query(Device).filter(Device.patient_id == patient_id).first()
    if not device:
        raise HTTPException(status_code=404, detail="No device found for this patient")
    return device

@router.post("/sync-settings", response_model=SyncSettingsResponse)
def update_sync_settings(settings: SyncSettingsCreate, db: Session = Depends(get_db)):
    db_settings = db.query(DataSyncSettings).filter(DataSyncSettings.patient_id == settings.patient_id).first()
    if db_settings:
        for key, value in settings.dict().items():
            setattr(db_settings, key, value)
    else:
        db_settings = DataSyncSettings(**settings.dict())
        db.add(db_settings)
    
    db.commit()
    db.refresh(db_settings)
    return db_settings

@router.get("/metrics/{patient_id}", response_model=DeviceMetricsResponse)
def get_device_metrics(patient_id: int, db: Session = Depends(get_db)):
    # Fetch latest health data
    latest = db.query(HealthData).filter(HealthData.patient_id == patient_id).order_by(HealthData.created_at.desc()).first()
    if not latest:
        return DeviceMetricsResponse()
    
    return DeviceMetricsResponse(
        heart_rate=latest.heart_rate,
        # Other metrics would be aggregated from multiple tables in a real app
        step_count=0, # Placeholder
        calories_burned=0.0,
        active_minutes=0,
        sleep_duration=0.0
    )

@router.get("/battery/{device_id}", response_model=DeviceBatteryResponse)
def get_device_battery(device_id: str, db: Session = Depends(get_db)):
    device = db.query(Device).filter(Device.device_id == device_id).first()
    if not device:
        raise HTTPException(status_code=404, detail="Device not found")
    
    remaining_time = calculate_battery_remaining(device.battery_level)
    power_mode = "POWER_SAVING" if device.battery_level < 15 else "NORMAL"
    
    return DeviceBatteryResponse(
        battery_percentage=device.battery_level,
        estimated_remaining_time=remaining_time,
        power_mode=power_mode
    )

@router.get("/geofence/zones/{patient_id}")
def get_geofence_zones(patient_id: int, db: Session = Depends(get_db)):
    zones = db.query(Geofence).filter(Geofence.patient_id == patient_id).all()
    return [{
        "zone_name": z.zone_name,
        "radius": z.radius,
        "status": "ACTIVE" if z.active else "INACTIVE",
        "location": {"lat": z.latitude, "lng": z.longitude}
    } for z in zones]
