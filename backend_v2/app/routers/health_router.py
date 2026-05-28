from fastapi import APIRouter, Depends, HTTPException, BackgroundTasks
from sqlalchemy.orm import Session
from ..database import get_db, SessionLocal
from ..models.health_data import HealthData
from ..models.patient import Patient
from ..models.geofence import Geofence
from ..models.geofence_event import GeofenceEvent
from ..models.device import Device
from ..models.alert import Alert
from ..models.emergency_event import EmergencyEvent
from ..schemas.health_schema import HealthDataCreate, HealthDataResponse
from ..utils.geofence_utils import is_within_geofence
from ..utils.notifications import send_emergency_notification, trigger_emergency_call, start_escalation_timer
from ..utils.device_auth import validate_device_auth
from datetime import datetime, timedelta
from typing import List
import asyncio

router = APIRouter(prefix="/api/health", tags=["health"])

@router.post("/data", response_model=HealthDataResponse)
async def receive_health_data(
    data: HealthDataCreate, 
    background_tasks: BackgroundTasks, 
    db: Session = Depends(get_db),
    device: Device = Depends(validate_device_auth)
):
    # Update device sync time
    device.last_sync = datetime.utcnow()
    device.battery_level = getattr(data, 'battery_level', device.battery_level)
    
    # 1. Store health data
    patient_id = data.patient_id if data.patient_id is not None else device.patient_id
    
    if patient_id is None:
        raise HTTPException(status_code=400, detail="Patient context missing. Device not linked to a patient and no patient_id provided.")

    new_data = HealthData(
        patient_id=patient_id,
        heart_rate=data.heart_rate,
        blood_oxygen=data.blood_oxygen,
        body_temperature=data.body_temperature,
        step_count=data.step_count,
        fall_detected=data.fall_detected,
        latitude=data.latitude,
        longitude=data.longitude
    )
    db.add(new_data)
    db.commit()
    db.refresh(new_data)

    patient = db.query(Patient).filter(Patient.id == patient_id).first()
    patient_name = patient.name if patient else f"Patient {patient_id}"

    # 2. Vital Signs Monitoring
    alerts_to_create = []
    if data.fall_detected:
        alerts_to_create.append(("FALL_DETECTED", "Fall detected by wearable device"))
    if data.heart_rate:
        if data.heart_rate > 120: alerts_to_create.append(("HIGH_HEART_RATE", f"Abnormal heart rate: {data.heart_rate} bpm"))
        elif data.heart_rate < 45: alerts_to_create.append(("LOW_HEART_RATE", f"Abnormal heart rate: {data.heart_rate} bpm"))
    if data.body_temperature and data.body_temperature > 38.5:
        alerts_to_create.append(("HIGH_TEMPERATURE", f"High body temperature: {data.body_temperature}°C"))
    if data.blood_oxygen and data.blood_oxygen < 90:
        alerts_to_create.append(("LOW_OXYGEN", f"Low blood oxygen: {data.blood_oxygen}%"))

    for alert_type, message in alerts_to_create:
        new_alert = Alert(patient_id=patient_id, device_id=device.id, alert_type=alert_type, alert_message=message, status="ACTIVE")
        db.add(new_alert)
        db.commit()
        
        if patient: 
            patient.status = "EMERGENCY"
            db.commit()
            
        background_tasks.add_task(send_emergency_notification, patient_name, message)
        
        # Trigger Emergency Escalation for critical types
        if alert_type == "FALL_DETECTED":
            # Check for existing active emergency event for this patient
            existing_event = db.query(EmergencyEvent).filter(
                EmergencyEvent.patient_id == patient_id,
                EmergencyEvent.emergency_status.in_(["PENDING", "ESCALATED"])
            ).first()
            
            if not existing_event:
                delay = patient.emergency_delay if patient and patient.emergency_delay else 30
                expires_at = datetime.utcnow() + timedelta(seconds=delay)
                new_event = EmergencyEvent(
                    patient_id=patient_id, 
                    alert_id=new_alert.id, 
                    emergency_status="PENDING",
                    expires_at=expires_at,
                    countdown_seconds=delay
                )
                db.add(new_event)
                db.commit()
                background_tasks.add_task(start_escalation_timer, new_event.id, SessionLocal)
            else:
                print(f"ℹ️ Active emergency event {existing_event.id} already exists for patient {patient_id}. Skipping new timer.")

    # 3. Enhanced Geofencing with State Detection
    is_currently_inside = True
    current_zone = "N/A"
    
    if data.latitude and data.longitude:
        active_fences = db.query(Geofence).filter(Geofence.patient_id == patient_id, Geofence.active == True).all()
        
        if active_fences:
            is_currently_inside = False
            for fence in active_fences:
                if is_within_geofence(data.latitude, data.longitude, fence.latitude, fence.longitude, fence.radius):
                    is_currently_inside = True
                    current_zone = fence.zone_name
                    break
            
            # Detect changes in overall safety status
            if patient:
                was_inside = (patient.status != "OUT_OF_SAFE_ZONE")
                
                if was_inside and not is_currently_inside:
                    # EXIT detected (Left ALL zones)
                    new_geofence_event = GeofenceEvent(patient_id=patient_id, zone_id=active_fences[0].id, event_type="EXIT_ZONE", latitude=data.latitude, longitude=data.longitude)
                    db.add(new_geofence_event)
                    
                    new_alert = Alert(patient_id=patient_id, device_id=device.id, alert_type="GEOFENCE_EXIT", alert_message="Patient left all safe zones", status="ACTIVE")
                    db.add(new_alert)
                    patient.status = "OUT_OF_SAFE_ZONE"
                    db.commit()
                    
                    delay = patient.emergency_delay if patient and patient.emergency_delay else 30
                    expires_at = datetime.utcnow() + timedelta(seconds=delay)
                    new_emergency_event = EmergencyEvent(
                        patient_id=patient_id, 
                        alert_id=new_alert.id, 
                        emergency_status="PENDING",
                        expires_at=expires_at,
                        countdown_seconds=delay
                    )
                    db.add(new_emergency_event)
                    db.commit()
                    
                    background_tasks.add_task(send_emergency_notification, patient_name, "Geofence Exit: Patient outside all safe zones")
                    background_tasks.add_task(start_escalation_timer, new_emergency_event.id, SessionLocal)
                    
                elif not was_inside and is_currently_inside:
                    # ENTER detected (Entered ANY zone)
                    new_geofence_event = GeofenceEvent(patient_id=patient_id, zone_id=active_fences[0].id, event_type="ENTER_ZONE", latitude=data.latitude, longitude=data.longitude)
                    db.add(new_geofence_event)
                    patient.status = "SAFE"
                    db.commit()

    # 4. Prepare response status
    is_inside = is_currently_inside
    zone_name = current_zone

    # We need to return an object that matches HealthDataResponse
    # Since SQLAlchemy models don't have these extra fields, we can use a dict or a wrapper
    response_data = {
        "id": new_data.id,
        "patient_id": new_data.patient_id,
        "heart_rate": new_data.heart_rate,
        "blood_oxygen": new_data.blood_oxygen,
        "body_temperature": new_data.body_temperature,
        "step_count": new_data.step_count,
        "fall_detected": new_data.fall_detected,
        "latitude": new_data.latitude,
        "longitude": new_data.longitude,
        "created_at": new_data.created_at,
        "geofence_zone": zone_name,
        "is_inside_geofence": is_inside
    }
    return response_data

@router.get("/latest/{patient_id}", response_model=HealthDataResponse)
def get_latest_health_data(patient_id: int, db: Session = Depends(get_db)):
    latest = db.query(HealthData).filter(HealthData.patient_id == patient_id).order_by(HealthData.created_at.desc()).first()
    if not latest:
        raise HTTPException(status_code=404, detail="No health data found for this patient")
    
    # Calculate geofence status for the latest point
    is_inside = True
    zone_name = "N/A"
    
    if latest.latitude and latest.longitude:
        active_fences = db.query(Geofence).filter(Geofence.patient_id == patient_id, Geofence.active == True).all()
        if active_fences:
            is_inside = False
            for fence in active_fences:
                if is_within_geofence(latest.latitude, latest.longitude, fence.latitude, fence.longitude, fence.radius):
                    is_inside = True
                    zone_name = fence.zone_name
                    break

    response_data = {
        "id": latest.id,
        "patient_id": latest.patient_id,
        "heart_rate": latest.heart_rate,
        "blood_oxygen": latest.blood_oxygen,
        "body_temperature": latest.body_temperature,
        "step_count": latest.step_count,
        "fall_detected": latest.fall_detected,
        "latitude": latest.latitude,
        "longitude": latest.longitude,
        "created_at": latest.created_at,
        "geofence_zone": zone_name,
        "is_inside_geofence": is_inside
    }
    return response_data
